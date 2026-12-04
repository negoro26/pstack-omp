#!/usr/bin/env bash

PORT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
REPO_ROOT=$(cd "$PORT_DIR/.." && pwd -P)
CANON="${CANON:-/tmp/cursor-plugins}"
RULES="${RULES:-$PORT_DIR/rules.sed}"
UPSTREAM_URL=https://github.com/cursor/plugins
# GitHub answers anonymous git traffic from shared CI runners with HTTP 429; GH_TOKEN is sent to the upstream URL only.
if [ -n "${GH_TOKEN:-}" ] && [ -z "${PORT_UPSTREAM_AUTH:-}" ]; then
	export PORT_UPSTREAM_AUTH=1
	_n=${GIT_CONFIG_COUNT:-0}
	export "GIT_CONFIG_KEY_$_n=http.$UPSTREAM_URL.extraheader"
	export "GIT_CONFIG_VALUE_$_n=AUTHORIZATION: basic $(printf 'x-access-token:%s' "$GH_TOKEN" | base64 -w0)"
	export GIT_CONFIG_COUNT=$((_n + 1))
	unset _n
fi

PAT_SLUG='\b(claude-[a-z0-9.-]+|gpt-[0-9][a-z0-9.-]*|grok-[a-z0-9.-]+|gemini-[a-z0-9.-]+|opus-[a-z0-9.-]+)\b'
PAT_CAPS='omp (has no|does not support|cannot|lacks) [A-Za-z`_.:-]+'
PAT_RESIDUE='cursor-team-kit|/deslop|run_in_background|<agent-transcripts>|(^|[^A-Za-z0-9_-])\.cursor/|AskQuestion|cloud_base_branch|~/\.omp/skills/|~/\.omp/pstack/|environment: "cloud"|\bcloud VM\b|Project (tracker|store)|Cursor dashboard|\bCloud agents?\b|\bcloud (spawns|work|default)\b|via create-skill|git show origin/main:'
PAT_MARKER='^(<{7} |\|{7}( |$)|>{7} )'
CATCHALL_REPL='your configured model for this role'
catchall_pat() {
	grep -F "$CATCHALL_REPL" "$RULES" 2>/dev/null | head -n1 |
		sed -E "s@^s(.)(.*)\1${CATCHALL_REPL}\1g?\$@\2@"
}

port_counts() {
	local root="$1" n p k
	n=$(find "$root/skills" -mindepth 1 -maxdepth 1 -type d | wc -l)
	p=$(find "$root/skills/poteto-mode/playbooks" -mindepth 1 -maxdepth 1 -type f -name '*.md' | wc -l)
	k=$(find "$root/skills" -mindepth 1 -maxdepth 1 -type d -name 'principle-*' | wc -l)
	printf '%s %s %s\n' "$n" "$p" "$k"
}

# Published version: upstream X.Y.Z with RELEASE r folded into the patch as Z*100+r (0.15.36 r1 -> 0.15.3601).
# omp upgrades only when Bun.semver.order ranks the catalog version higher; +build ranks equal and -prerelease lower.
RELEASE_FILE="${RELEASE:-$PORT_DIR/RELEASE}"
read_release() {
	local r
	r=$(tr -d '[:space:]' <"$RELEASE_FILE") || return 1
	[[ $r =~ ^(0|[1-9][0-9]?)$ ]] || {
		printf '%s must hold one port revision from 0 to 99, got %s\n' "$RELEASE_FILE" "'$r'" >&2
		return 1
	}
	printf '%s\n' "$r"
}

upstream_version() {
	git -C "$CANON" show "$1:pstack/.cursor-plugin/plugin.json" | jq -r .version
}

port_version() {
	local up="$1" r="$2" x y z
	[[ $up =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || {
		printf 'upstream version %s is not a plain X.Y.Z\n' "'$up'" >&2
		return 1
	}
	x=${BASH_REMATCH[1]} y=${BASH_REMATCH[2]} z=${BASH_REMATCH[3]}
	[[ $r =~ ^(0|[1-9][0-9]?)$ ]] || {
		printf 'port revision %s is outside 0 to 99\n' "'$r'" >&2
		return 1
	}
	printf '%s.%s.%s\n' "$x" "$y" "$((z * 100 + r))"
}


ensure_canon() {
	if [ ! -d "$CANON/.git" ]; then
		git clone --depth 1 --filter=blob:none --sparse "$UPSTREAM_URL" "$CANON" || return 1
		git -C "$CANON" sparse-checkout set pstack || return 1
	fi
	local s
	for s in "$@"; do
		git -C "$CANON" cat-file -e "$s^{commit}" 2>/dev/null ||
			git -C "$CANON" fetch --depth 1 --filter=blob:none origin "$s" || return 1
	done
}

EXCLUDED_FILE="${EXCLUDED:-$PORT_DIR/excluded.txt}"
excluded_paths() {
	[ -f "$EXCLUDED_FILE" ] || return 0
	awk '{ sub(/#.*/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, "") } $0 != ""' "$EXCLUDED_FILE"
}

extract_upstream() {
	local sha="$1" work="$2" p
	git -C "$CANON" archive "$sha" pstack/skills pstack/agents |
		tar -x --strip-components=1 -C "$work" || return 1
	while IFS= read -r p; do
		rm -rf "${work:?}/$p" || return 1
	done < <(excluded_paths)
	[ -d "$work/skills" ] && [ -d "$work/agents" ]
}

extension_commands() {
	grep -rhoE 'registerCommand\("[a-z0-9-]+"' "$REPO_ROOT/plugins/pstack/extensions" --include=index.js |
		sed -E 's/^registerCommand\("(.*)"$/\1/'
}

skill_command_names() {
	{
		find "$1/skills" -mindepth 1 -maxdepth 1 -type d -printf '%f\n'
		owned_paths | sed -n 's#^skills/\([^/]*\)$#\1#p'
	} | grep -E '^[a-z0-9][a-z0-9-]*$' | grep -vxF -f <(extension_commands) | LC_ALL=C sort -u
}

skill_names_alt() {
	local list
	list=$(skill_command_names "$1") && [ -n "$list" ] || {
		printf 'no skill directories under %s/skills\n' "$1" >&2
		return 1
	}
	paste -sd'|' - <<<"$list"
}

expand_rules() {
	local alt
	alt=$(skill_names_alt "$1") || return 1
	sed "s#@skill-names@#$alt#g" "$2"
}

# grep -I with an empty pattern skips binary files; sed -i implies -s, so a range ends with its file.
apply_rules() {
	local work="$1" rules="$2" expanded st=0
	expanded=$(mktemp) || return 1
	if expand_rules "$work" "$rules" >"$expanded"; then
		grep -rIlZ '' "$work" |
			xargs -0 -r -n 64 -P "$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)" sed -E -i -f "$expanded" || st=$?
	else
		st=1
	fi
	rm -f "$expanded"
	return "$st"
}

# patch --force never prompts (missing file, `Assume -R?`); --batch would answer yes and apply a reversed hunk.
apply_patches() {
	local work="$1" p
	for p in "${PATCH_DIR:-$PORT_DIR/patches}"/*.patch; do
		[ -e "$p" ] || continue
		patch -p1 -d "$work" --force --fuzz=0 --no-backup-if-mismatch --reject-file=- -i "$p" || return 1
	done
}

build_tree() {
	local sha="$1" work="$2"
	extract_upstream "$sha" "$work" &&
		apply_rules "$work" "$RULES" &&
		apply_patches "$work"
}

OWNED_FILE="${OWNED:-$PORT_DIR/owned.txt}"
owned_reviewed() {
	[ -f "$OWNED_FILE" ] || return 0
	awk -F'\t' '{ sub(/#.*/, ""); gsub(/^[[:space:]]+|[[:space:]]+$/, "", $1); gsub(/[[:space:]]/, "", $2) }
		$1 != "" { print $1 "\t" ($2 == "" ? "?" : $2) }' "$OWNED_FILE"
}
owned_paths() { owned_reviewed | cut -f1; }

owned_drift() {
	local target="$1" rel reviewed now
	while IFS=$'\t' read -r rel reviewed; do
		now=$(git -C "$CANON" rev-parse --verify -q "$target:pstack/$rel" 2>/dev/null) || now=-
		[ "$now" = "$reviewed" ] || printf '%s\t%s\t%s\n' "$rel" "$reviewed" "$now"
	done < <(owned_reviewed)
}

install_tree() {
	local work="$1" keep p src
	keep=$(mktemp -d)
	while IFS= read -r p; do
		src="$REPO_ROOT/plugins/pstack/$p"
		[ -e "$src" ] || continue
		mkdir -p "$keep/$(dirname "$p")"
		cp -a "$src" "$keep/$p" || return 1
	done < <(owned_paths)
	rm -rf "$REPO_ROOT/plugins/pstack/skills" "$REPO_ROOT/plugins/pstack/agents" || return 1
	mv "$work/skills" "$work/agents" "$REPO_ROOT/plugins/pstack/" || return 1
	while IFS= read -r p; do
		src="$REPO_ROOT/plugins/pstack/$p"
		if [ -e "$keep/$p" ]; then
			rm -rf "$src"
			mkdir -p "$(dirname "$src")"
			cp -a "$keep/$p" "$src" || return 1
		else
			git -C "$REPO_ROOT" checkout HEAD -- "plugins/pstack/$p" || return 1
		fi
	done < <(owned_paths)
	rm -rf "$keep"
}

untiered_slugs() {
	local sha="$1" rules work pat st=0
	pat=$(catchall_pat)
	[ -n "$pat" ] || return 0
	rules=$(mktemp)
	work=$(mktemp -d)
	grep -vF "$CATCHALL_REPL" "$RULES" >"$rules" || true
	if extract_upstream "$sha" "$work" && apply_rules "$work" "$rules"; then
		{ grep -rohIE "$pat" "$work" || true; } | sort -u
	else
		st=1
	fi
	rm -rf "$work" "$rules"
	return "$st"
}

RULE_NL=$'\036'
rule_records() {
	awk '
		function flush() { if (buf != "") { printf "%d\t%s\n", start, buf; buf = "" } }
		{
			if (buf != "") {
				buf = buf "\036" $0
				if ($0 !~ /\\[[:space:]]*$/) flush()
				next
			}
			if ($0 ~ /^[[:space:]]*#/ || $0 ~ /^[[:space:]]*$/) next
			start = NR; buf = $0
			if ($0 !~ /\\[[:space:]]*$/) flush()
		}
		END { flush() }
	' "$RULES"
}

RULE_AWK='
function upto(s, i, d,   c) {
	while (i <= length(s)) {
		c = substr(s, i, 1)
		if (c == "\\") { i += 2; continue }
		if (c == d) return i
		i++
	}
	return 0
}
function parse(r,   i, j, k, d, c) {
	P_addr = P_cmd = P_delim = P_lhs = P_rhs = P_flags = ""
	i = 1
	while (1) {
		c = substr(r, i, 1)
		if (c == "/") { d = "/"; j = upto(r, i + 1, d) }
		else if (c == "\\") { d = substr(r, i + 1, 1); j = upto(r, i + 2, d) }
		else break
		if (!j) return 0
		i = j + 1
		if (substr(r, i, 1) != ",") break
		i++
	}
	P_addr = substr(r, 1, i - 1)
	P_cmd = substr(r, i, 1)
	if (P_cmd != "s") return P_cmd != ""
	d = substr(r, i + 1, 1)
	j = upto(r, i + 2, d); if (!j) return 0
	k = upto(r, j + 1, d); if (!k) return 0
	P_delim = d
	P_lhs = substr(r, i + 2, j - i - 2)
	P_rhs = substr(r, j + 1, k - j - 1)
	P_flags = substr(r, k + 1)
	return 1
}
function bracket_end(s, i,   j, k) {
	j = i + 1
	if (substr(s, j, 1) == "^") j++
	if (substr(s, j, 1) == "]") j++
	while (j <= length(s)) {
		if (substr(s, j, 1) == "[" && index(":.=", substr(s, j + 1, 1))) {
			k = index(substr(s, j + 2), substr(s, j + 1, 1) "]")
			if (k) { j += k + 3; continue }
		}
		if (substr(s, j, 1) == "]") return j
		j++
	}
	return length(s)
}
function lhs_shape(s,   i, n, c, depth, alt, after) {
	L_wild = ""; L_bare = 0; depth = 0
	n = length(s); i = 1
	while (i <= n) {
		c = substr(s, i, 1)
		if (c == "\\") { i += 2; continue }
		if (c == "[") { i = bracket_end(s, i) + 1; continue }
		if (c == "(") { alt[++depth] = 0; i++; continue }
		if (c == "|") { if (depth) alt[depth] = 1; i++; continue }
		if (c == ")") {
			if (depth && !alt[depth] && substr(s, i + 1, 1) !~ /^[*+?{]$/) L_bare = 1
			if (depth) depth--
			i++; continue
		}
		if (c == "." && substr(s, i + 1, 1) ~ /^[*+]$/) {
			after = substr(s, i + 2)
			sub(/^[)?*+]+/, "", after)
			if (after == "" || after == "$" || substr(s, n, 1) == "$" && substr(s, n - 1, 1) != "\\") {
				if (L_wild == "") L_wild = "eol"
			} else L_wild = "mid"
			i += 2; continue
		}
		i++
	}
}
function rhs_shape(s,   i, c) {
	R_amp = R_backref = R_paren = 0
	i = 1
	while (i <= length(s)) {
		c = substr(s, i, 1)
		if (c == "\\") { if (substr(s, i + 1, 1) ~ /^[0-9]$/) R_backref = 1; i += 2; continue }
		if (c == "&") R_amp = 1
		if (c == "(") R_paren = 1
		i++
	}
}
'

rule_table() {
	rule_records | awk "$RULE_AWK"'
		{
			n = substr($0, 1, index($0, "\t") - 1)
			r = substr($0, index($0, "\t") + 1)
			wild = "-"; amp = paren = 0; prog = "-"
			if (parse(r) && P_cmd == "s") {
				lhs_shape(P_lhs); rhs_shape(P_rhs)
				if (L_wild != "") wild = L_wild
				amp = R_amp
				paren = L_bare && R_paren && !R_backref
				prog = P_addr "s" P_delim P_lhs P_delim "\\x01&\\x02" P_delim P_flags "p"
			} else if (P_addr != "") prog = P_addr "s/^.*$/\\x01&\\x02/p"
			printf "%s\t%s\t%s\t%d\t%d\t%s\t%s\n", n, P_cmd, wild, amp, paren, prog, r
		}'
}

mark_rules() {
	awk "$RULE_AWK"'
		cont { if (pending != "") { $0 = pending $0; pending = "" } cont = ($0 ~ /\\[[:space:]]*$/); print; next }
		/^[[:space:]]*(#|$)/ { print; next }
		{
			cont = ($0 ~ /\\[[:space:]]*$/)
			if (!parse($0)) { print; next }
			m = "@" NR "@"
			rest = substr($0, length(P_addr) + 2)
			if (P_cmd == "s") print P_addr "s" P_delim P_lhs P_delim m P_rhs P_delim P_flags
			else if (P_cmd == "d") print P_addr "c " m
			else if (P_cmd ~ /^[aic]$/ && rest ~ /^\\[[:space:]]*$/) { pending = m; print }
			else if (P_cmd ~ /^[aic]$/) { sub(/^[[:space:]]*/, "", rest); print P_addr P_cmd " " m rest }
			else print
		}' "$RULES"
}

text_blob() {
	grep -rIlZ '' "$1" | xargs -0 -r awk 1
}

spans_of() {
	awk 'BEGIN { FS = "\001" } { for (i = 2; i <= NF; i++) { j = index($i, "\002"); print (j ? substr($i, 1, j - 1) : $i) } }'
}

dead_rules() {
	local sha="$1" work marked fired st=0
	work=$(mktemp -d)
	marked=$(mktemp)
	mark_rules >"$marked"
	if extract_upstream "$sha" "$work" && apply_rules "$work" "$marked"; then
		fired=$(grep -rhoE '@[0-9]+@' "$work" | sort -u)
		while IFS=$'\t' read -r n rule; do
			grep -qxF "@$n@" <<<"$fired" || printf '%s\t%s\n' "$n" "$rule"
		done < <(rule_records)
	else
		st=1
	fi
	rm -rf "$work" "$marked"
	return "$st"
}

dead_rule_causes() {
	local sha="$1" dead="$2" work catchall n rule prog by span alt st=0
	[ -n "$dead" ] || return 0
	work=$(mktemp -d)
	if ! mkdir "$work/up" || ! extract_upstream "$sha" "$work/up"; then
		rm -rf "$work"
		return 1
	fi
	text_blob "$work/up" >"$work/blob"
	if ! alt=$(skill_names_alt "$work/up"); then
		rm -rf "$work"
		return 1
	fi
	mark_rules | sed "s#@skill-names@#$alt#g" >"$work/marked"
	catchall=$(grep -nF "$CATCHALL_REPL" "$RULES" | head -n1 | cut -d: -f1)
	declare -A progs
	while IFS=$'\t' read -r n _ _ _ _ prog _; do progs[$n]=${prog//@skill-names@/$alt}; done < <(rule_table)
	while IFS=$'\t' read -r n rule; do
		[ -n "$n" ] || continue
		rule=${rule//@skill-names@/$alt}
		printf '%s\n' "${rule//$RULE_NL/$'\n'}" >"$work/rule.sed"
		if ! sed -E -f "$work/rule.sed" "$work/blob" >"$work/out" 2>/dev/null; then
			st=1
			break
		fi
		if cmp -s "$work/out" "$work/blob"; then
			printf '%s\tstale\t-\t-\n' "$n" >>"$work/causes"
			continue
		fi
		if [ "$n" = "$catchall" ]; then
			printf '%s\tcatch-all\t-\t-\n' "$n" >>"$work/causes"
			continue
		fi
		prog=${progs[$n]:--}
		if [ "$prog" != - ]; then
			sed -nE "$prog" "$work/blob" | spans_of | LC_ALL=C sort -u >"$work/spans"
			head -n "$((n - 1))" "$RULES" | sed "s#@skill-names@#$alt#g" >"$work/prefix.sed"
			sed -E -f "$work/prefix.sed" "$work/spans" >"$work/after"
			if ! cmp -s "$work/spans" "$work/after"; then
				head -n "$((n - 1))" "$work/marked" >"$work/prefix.sed"
				by=$(sed -E -f "$work/prefix.sed" "$work/spans" | grep -oE '@[0-9]+@' | tr -d @ |
					sort -nu | sed 's/^/rules.sed:/' | paste -sd ' ' -)
				span=$(paste "$work/spans" "$work/after" | awk -F'\t' '$1 != $2 { print $1; exit }')
				printf '%s\tshadowed\t%s\t%s\n' "$n" "$by" "$span" >>"$work/causes"
				continue
			fi
		fi
		printf '%s\tconsumed\t-\t-\n' "$n" >>"$work/causes"
	done <<<"$dead"
	[ "$st" -ne 0 ] || cat "$work/causes" 2>/dev/null
	rm -rf "$work"
	return "$st"
}

wildcard_spans() {
	local sha="$1" work n prog
	work=$(mktemp -d)
	if ! mkdir "$work/up" || ! extract_upstream "$sha" "$work/up"; then
		rm -rf "$work"
		return 1
	fi
	text_blob "$work/up" >"$work/blob"
	while IFS=$'\t' read -r n _ wild _ _ prog _; do
		[ "$wild" != - ] || continue
		sed -nE "$prog" "$work/blob" | spans_of | LC_ALL=C sort | sed "s/^/$n\t/"
	done < <(rule_table)
	rm -rf "$work"
}
