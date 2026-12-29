#!/usr/bin/env bash
# Usage: bash omp-port/check-port.sh [canonical-clone] [sha]
set -uo pipefail
. "$(dirname "$0")/lib.sh"
PLUGIN_ROOT=${CHECK_PORT_ROOT:-"$(dirname "$0")/../plugins/pstack"}
cd "$PLUGIN_ROOT"
CANON="${1:-$CANON}"
PORT_PIN=$(tr -d '[:space:]' <"$PORT_DIR/UPSTREAM")
TARGET_SHA="${2:-$PORT_PIN}"
fail=0
report() { printf '%-28s %s\n' "$1" "$2"; }
violate() { fail=1; printf '  %s\n' "$1"; }

SCOPE=(skills agents)
ALLOW="$PORT_DIR/slug-allowlist.txt"

allowed() {
	[ -f "$ALLOW" ] || return 1
	awk -F'\t' -v k="$1" -v p="$2" '$1 == k && $2 == p { hit = 1 } END { exit !hit }' "$ALLOW"
}
allow_count() { awk -F'\t' -v p="$2" '$0 !~ /^#/ && $2 == p' "$1" | wc -l; }

STALE_ALLOW="${STALE_EXEMPT:-$PORT_DIR/stale-exempt.tsv}"
SHADOW_ALLOW="${SHADOW_EXEMPT:-$PORT_DIR/shadow-exempt.tsv}"
SWALLOW_LEDGER="${SWALLOW:-$PORT_DIR/swallow.tsv}"
ledger_resolve() {
	[ -f "$1" ] || return 0
	awk -F'\t' -v name="$(basename "$1")" '
		FILENAME == ARGV[1] {
			n++; at[n] = substr($0, 1, index($0, "\t") - 1); rule[n] = substr($0, index($0, "\t") + 1)
			next
		}
		$0 !~ /^#/ && $0 != "" {
			f = $1
			gsub(/^[[:space:]]+|[[:space:]]+$/, "", f)
			if (f !~ /[^[:space:]]/ || length(f) < 20) {
				printf "bad\t%s:%d fragment is blank or under 20 chars: [%s]\n", name, FNR, f
				next
			}
			c = 0; hits = ""
			for (i = 1; i <= n; i++) if (index(rule[i], f)) hits = hits (c++ ? ", " : "") at[i]
			if (c == 1) printf "ok\t%s\t%s:%d\t%s\n", hits, name, FNR, substr($0, length($1) + 2)
			else if (c == 0) printf "bad\t%s:%d fragment matches no rule: [%s]\n", name, FNR, f
			else printf "bad\t%s:%d fragment matches %d rules, rules.sed lines %s: [%s]\n", name, FNR, c, hits, f
		}
	' <(rule_records) "$1"
}
pattern_for() {
	case "$1" in
	slug) printf '%s\n' "$PAT_SLUG" ;;
	caps) printf '%s\n' "$PAT_CAPS" ;;
	residue) printf '%s\n' "$PAT_RESIDUE" ;;
	esac
}

scan() {
	local pat="$1" label="$2" name="$3" bad=""
	while IFS= read -r line; do
		allowed "$line" "$name" || bad="$bad$line"$'\n'
	done < <(grep -rIn -E "$pat" --include='*.md' --include='*.mjs' --include='*.ts' --include='*.sh' "${SCOPE[@]}" 2>/dev/null | cut -d: -f1,2)
	if [ -n "$bad" ]; then
		report "$label" "FAIL"
		while read -r b; do [ -n "$b" ] && violate "$b"; done <<<"$bad"
	else
		local n=0
		[ -f "$ALLOW" ] && n=$(allow_count "$ALLOW" "$name")
		report "$label" "PASS  clean, $n audited $name exception(s)"
	fi
}

scan "$PAT_SLUG" "model-agnostic" slug

if grep -Fq 'task.agentModelOverrides' skills/poteto-mode/SKILL.md; then
	report "omp model levers" "PASS  poteto-mode names task.agentModelOverrides"
else
	report "omp model levers" "FAIL"
	violate "skills/poteto-mode/SKILL.md must name task.agentModelOverrides"
fi


ver=$(grep -rIni -oE '(^|[^0-9])(omp|since)[[:space:]]+v?[0-9]+\.[0-9]+(\.[0-9]+)?' --include='*.md' "${SCOPE[@]}" 2>/dev/null || true)
if [ -n "$ver" ]; then
	report "version-agnostic" "FAIL"
	while read -r v; do violate "version-pinned: $v"; done <<<"$ver"
else
	report "version-agnostic" "PASS  no version-pinned capability claim"
fi

scan "$PAT_CAPS" "capability claims" caps

scan "$PAT_RESIDUE" "cursor residue" residue

ro=$(grep -riIn -E '\breadonly\b' --include='*.md' "${SCOPE[@]}" 2>/dev/null || true)
bad_ro=$(printf '%s\n' "$ro" | awk '{ s = tolower($0); if (s !~ /readonly/) next; if (s ~ /readonly __brand|readonly string|readonly \[|readonly</) next; if (s ~ /(^|[^a-z])(no|not|never|without)[^a-z][^.;]{0,80}readonly/) next; print }')
if [ -n "$bad_ro" ]; then
	report "readonly posture" "FAIL"
	while read -r r; do [ -n "$r" ] && violate "unsupported readonly directive: $r"; done <<<"$bad_ro"
else
	report "readonly posture" "PASS  no readonly task field or prose directive"
fi

runtime_contract() {
	local bad label pattern
	for label in per-call-model pstack-rule-file task-environment unscoped-cleanup history-layout; do
		case "$label" in
		per-call-model) pattern='subagent_type|run_in_background|generalPurpose|`model`:\s*[^f]|Set `model`|set `model` to|with `model` from|omit `model` so' ;;
		pstack-rule-file) pattern='pstack-models\.mdc' ;;
		task-environment) pattern='environment:[[:space:]]*"?((local)|(cloud))\b|cloud_base_branch' ;;
		unscoped-cleanup) pattern='omp[[:space:]]+cleanse[[:space:]]+(--all|-a)([[:space:]]|`|$)' ;;
		history-layout) pattern='agent-transcripts|/subagents/|read the first JSONL line|legacy flat|message\.content\[0\]' ;;
		esac
		bad=$(grep -rInE "$pattern" --include='*.md' --include='*.mjs' --include='*.ts' --include='*.sh' "${SCOPE[@]}" 2>/dev/null || true)
		if [ -n "$bad" ]; then
			report "runtime $label" "FAIL"
			while read -r line; do violate "$line"; done <<<"$bad"
		else
			report "runtime $label" "PASS"
		fi
	done

	retired='swarm workers|architect runners|arena runners|arena cross-judge pool|interrogate reviewers|reflect judgment, divergent, synthesizer|reflect tooling|why investigators|why synthesizer|how explorer|how explainer|feature, refactoring|<swarm workers model>|`drive` inside a phase agent'
	bad=$(grep -rInE "$retired" --include='*.md' --include='*.mjs' --include='*.ts' --include='*.sh' "${SCOPE[@]}" 2>/dev/null || true)
	if [ -n "$bad" ]; then
		report "retired runtime labels" "FAIL"
		while read -r line; do violate "$line"; done <<<"$bad"
	else
		report "retired runtime labels" "PASS  no abstract role labels, placeholders, or stale process wording"
	fi

	hub_claim='`hub`|\bhub[` ]+(tool|tools|op|ops|operation|operations)\b'
	bad=$(grep -rInE "$hub_claim" --include='*.md' --include='*.mjs' --include='*.ts' --include='*.sh' "${SCOPE[@]}" 2>/dev/null || true)
	if [ -n "$bad" ]; then
		report "agent hub api" "FAIL"
		while read -r line; do violate "claims a hub tool omp does not ship: $line"; done <<<"$bad"
	else
		report "agent hub api" "PASS  no hub tool claimed; coordination names wait, proc://, and agent://"
	fi

	install=$(grep -rInE '~/\.(agents|claude|cursor)/' --include='*.md' --include='*.mjs' --include='*.ts' --include='*.sh' --include='*.js' \
		"${SCOPE[@]}" "$REPO_ROOT/PORTING.md" "$REPO_ROOT/README.md" README.md extensions 2>/dev/null |
		grep -vE 'claude-plugins|~/.claude/plugins' || true)
	if [ -n "$install" ]; then
		report "install root" "FAIL"
		while read -r line; do violate "$line"; done <<<"$install"
	else
		report "install root" "PASS  every install path resolves under ~/.omp"
	fi

	porting="$PORT_DIR/../PORTING.md"
	readme="README.md"
	unbacked=$(grep -nE 'veto is the +enforced backstop' "$porting" 2>/dev/null || true)
	[ -z "$unbacked" ] ||
		unbacked="$unbacked"$'\n'
	grep -q 'neither ships nor requires' "$porting" 2>/dev/null || unbacked="$unbacked"$'PORTING.md must name the external veto extension as unshipped'$'\n'
	grep -q 'ships no `session_stop` veto' "$readme" 2>/dev/null || unbacked="$unbacked"$'plugins/pstack/README.md must disclose that no session_stop veto ships'$'\n'
	grep -q 'OMP_PROOF_FILE' "$porting" 2>/dev/null || unbacked="$unbacked"$'PORTING.md must record that the external veto is dormant unless $OMP_PROOF_FILE is set'$'\n'
	if grep -q 'session_stop' skills/poteto-mode/SKILL.md 2>/dev/null; then
		unbacked="$unbacked"$'poteto-mode must not claim a session_stop veto it does not ship'$'\n'
	fi
	if [ -n "$unbacked" ]; then
		report "external capability provenance" "FAIL"
		while read -r c; do [ -n "$c" ] && violate "$c"; done <<<"$unbacked"
	else
		report "external capability provenance" "PASS  the external veto is named and marked unshipped"
	fi

	bad=$(grep -rInE '`(Read|Grep|Glob|Shell)` (tool calls|prompts|response body|of)|`Task`|\bTask (tool|subagent|spawn|call|schema)s?\b|[Tt]ool calls? \(Shell,|Use Glob to find|Use Read, Grep|Subagents inherit it' --include='*.md' "${SCOPE[@]}" 2>/dev/null || true)
	if [ -n "$bad" ]; then
		report "cursor tool names" "FAIL"
		while read -r line; do violate "$line"; done <<<"$bad"
	else
		report "cursor tool names" "PASS  no Cursor tool name, capitalised Task included"
	fi

	bare=""
	if names=$(skill_names_alt .); then
		bare=$(grep -rInP "(?<![^ (\\x60\"])/($names)(?![A-Za-z0-9_/-])" --include='*.md' "${SCOPE[@]}" 2>/dev/null || true)
		if [ -n "$bare" ]; then
			report "skill command form" "FAIL"
			while read -r line; do [ -n "$line" ] && violate "$line"; done <<<"$bare"
		else
			report "skill command form" "PASS  every skill command uses the registered /skill:<name> form"
		fi
	else
		report "skill command form" "FAIL"
		violate "no skill names to check under skills/"
	fi

	bad=""
	contract=skills/pstack-omp/SKILL.md
	CONTRACT_MAX_BYTES=9500
	for required in \
		'solutionSpace' \
		'A subagent cannot spawn by default' \
		'final message is its result' \
		'`task.structured` = ' \
		'`task.perCallModel` = ' \
		'`task.isolation.enabled` = ' \
		'`task.enableEffort` = ' \
		'`task.batch` = ' \
		'`task.maxRecursionDepth` = ' \
		'`task.softRequestBudget` = ' \
		'`task.maxConcurrency` = '; do
		grep -qF "$required" "$contract" || bad="$bad"'pstack-omp runtime contract lacks '"$required"$'\n'
	done
	if [ -n "$bad" ]; then
		report "runtime contract fields" "FAIL"
		while read -r line; do [ -n "$line" ] && violate "$line"; done <<<"$bad"
	else
		report "runtime contract fields" "PASS  required item fields, the result channel, and the gating defaults are named"
	fi

	size=$(cat "$contract" skills/omp-mechanics/SKILL.md | wc -c)
	if [ "$size" -gt "$CONTRACT_MAX_BYTES" ]; then
		report "contract size" "FAIL"
		violate "pstack-omp and omp-mechanics are $size bytes, over the $CONTRACT_MAX_BYTES cap; cut text"
	else
		report "contract size" "PASS  $size of $CONTRACT_MAX_BYTES bytes"
	fi

	bad=$(grep -riEn '(start|spawn|launch|run|use|gets?) (one|a single) [^.]*(subagent|worker|judge|synthesizer|explainer|investigator|reviewer|owner|watcher|comment review)|(^|[.!?] )one [^.]{0,40}subagent per |gets? (a|an) (owner|watcher) subagent|one item in `tasks\[\]`' --include='*.md' "${SCOPE[@]}" 2>/dev/null | grep -vE '^skills/(pstack-omp|omp-mechanics)/' | awk '{ s = tolower($0); if (s ~ /all items in `tasks\[\]`/ || s ~ /one item per [^.]* in `tasks\[\]`/) next; if (s !~ /one `task` call with one item in `tasks\[\]`,? (and |)(one|the) required shared `context`/) print }' || true)
	if [ -n "$bad" ]; then
		report "one-item role routing" "FAIL"
		while read -r line; do [ -n "$line" ] && violate "$line"; done <<<"$bad"
	else
		report "one-item role routing" "PASS  every explicit single-spawn line has one-item context"
	fi
}
runtime_contract

unclaimed=""
guide_skills=(create-verification-skill maintain-verification-skill swarm poteto-mode teach how why recall technical-writing unslop architect)
guide_files=(skills/poteto-mode/playbooks/prototype.md skills/poteto-mode/playbooks/multi-phase-plan.md)
for s in "${guide_skills[@]}"; do
	[ -f "skills/$s/SKILL.md" ] || unclaimed="$unclaimed""guide names /$s, not installed"$'\n'
done
for f in "${guide_files[@]}"; do
	[ -f "$f" ] || unclaimed="$unclaimed""guide names $f, not shipped"$'\n'
done
grep -qi 'feature map' skills/create-verification-skill/SKILL.md 2>/dev/null ||
	unclaimed="$unclaimed""create-verification-skill must seed the feature map"$'\n'
grep -q 'registerCommand("poteto-mode"' extensions/potetomode/index.js 2>/dev/null ||
	unclaimed="$unclaimed""the potetomode extension must register /poteto-mode"$'\n'
if [ -n "$unclaimed" ]; then
	report "guide claims" "FAIL"
	while read -r c; do [ -n "$c" ] && violate "$c"; done <<<"$unclaimed"
else
	report "guide claims" "PASS  ${#guide_skills[@]} skills, prototype and multi-phase-plan playbooks, feature map, /poteto-mode command"
fi

excl=""
while IFS= read -r p; do
	[ ! -e "$p" ] || excl="$excl$p is in the tree"$'\n'
	hits=$(grep -rInF -- "$(basename "$p")" "${SCOPE[@]}" 2>/dev/null |
		awk -v p="$p" 'index($0, p "/") != 1 && index($0, p ":") != 1' || true)
	[ -z "$hits" ] || excl="$excl$hits"$'\n'
done < <(excluded_paths)
if [ -n "$excl" ]; then
	report "excluded paths" "FAIL"
	while read -r e; do [ -n "$e" ] && violate "$e"; done <<<"$excl"
	violate "omp-port/excluded.txt keeps these out of the build; delete the path, or add a rules.sed rule for the line that names it"
else
	report "excluded paths" "PASS  $(excluded_paths | grep -c .) path(s) absent from the tree and named nowhere in it"
fi

rules_table=$(rule_table)

amp=$(awk -F'\t' '$4 == 1 { print "rules.sed:" $1 ": " $7 }' <<<"$rules_table")
if [ -n "$amp" ]; then
	report "rule replacement &" "FAIL"
	while read -r l; do violate "$l"; done <<<"$amp"
	violate "a bare & in a replacement inserts the whole match; write \\& for a literal ampersand, or capture the text and use \\1"
else
	report "rule replacement &" "PASS  no replacement splices its match back in"
fi

paren=$(awk -F'\t' '$5 == 1 { print "rules.sed:" $1 ": " $7 }' <<<"$rules_table")
if [ -n "$paren" ]; then
	report "rule paren groups" "FAIL"
	while read -r l; do violate "$l"; done <<<"$paren"
	violate "the left side groups text it never references and the replacement adds a literal (; escape upstream's parentheses as \\( and \\), or reference the group"
else
	report "rule paren groups" "PASS  no left side wraps literal parentheses in a group the replacement doubles"
fi

ledger_bad() { awk -F'\t' '$1 == "bad" { print $2 }' <<<"$1"; }
ledger_rules() { awk -F'\t' '$1 == "ok" { print $2 }' <<<"$1"; }
row_rule="a row must name exactly one rules.sed rule by a fragment of 20 or more characters, and any other fragment counts for nothing; starting it with the rule's s# opener keeps it off other rules' replacement text"
lint_ledger() {
	local bad
	bad=$(ledger_bad "$2")
	if [ -n "$bad" ]; then
		report "$1" "FAIL"
		while read -r l; do [ -n "$l" ] && violate "$l"; done <<<"$bad"
		violate "$row_rule"
	else
		report "$1" "PASS  $(ledger_rules "$2" | grep -c .) row(s), each naming exactly one rule"
	fi
}
stale_rows=$(ledger_resolve "$STALE_ALLOW")
shadow_rows=$(ledger_resolve "$SHADOW_ALLOW")
lint_ledger "stale exemptions" "$stale_rows"
lint_ledger "shadow exemptions" "$shadow_rows"

swallow_rows=$(ledger_resolve "$SWALLOW_LEDGER")
wild_bad=$(ledger_bad "$swallow_rows")
wild_bad="$wild_bad"$'\n'$(awk -F'\t' 'FILENAME == ARGV[1] { if ($1 == "ok") row[$2] = $3; next }
	$3 == "mid" && !($1 in row) { print "rules.sed:" $1 " ends a `.*` mid-line with no `$` anchor and has no swallow.tsv row: " $7 }
	$3 == "-" { plain[$1] = 1 }
	END { for (n in row) if (n in plain) print row[n] " names rules.sed:" n ", which has no `.*` or `.+`" }' \
	<(printf '%s\n' "$swallow_rows") <(printf '%s\n' "$rules_table"))
if [ -n "$(tr -d '[:space:]' <<<"$wild_bad")" ]; then
	report "rule wildcards" "FAIL"
	while read -r l; do [ -n "$l" ] && violate "$l"; done <<<"$wild_bad"
	violate "$row_rule; a row records the sha256 of the spans the wildcard swallows and why dropping them is right"
else
	report "rule wildcards" "PASS  every mid-line wildcard has a swallow.tsv row, and every row names a wildcard rule"
fi

# omp upgrades a plugin only when Bun.semver.order ranks the catalog version above the installed one.
VERSION_REPO="${CHECK_PORT_REPO:-$REPO_ROOT}"
SHIPPED=(plugins/pstack .omp-plugin)
version_base() {
	local head fork parent
	head=$(git -C "$VERSION_REPO" rev-parse HEAD) || return 1
	fork=$(git -C "$VERSION_REPO" merge-base HEAD refs/remotes/origin/main 2>/dev/null) || fork=""
	if [ -n "$fork" ] && [ "$fork" != "$head" ]; then
		printf '%s\n' "$fork"
		return 0
	fi
	if [ -n "$fork" ] && ! git -C "$VERSION_REPO" diff --quiet HEAD -- "${SHIPPED[@]}"; then
		printf '%s\n' "$head"
		return 0
	fi
	parent=$(git -C "$VERSION_REPO" cat-file -p HEAD | awk '/^$/ { exit } $1 == "parent" { print $2; exit }')
	[ -n "$parent" ] || return 1
	git -C "$VERSION_REPO" cat-file -e "$parent^{commit}" 2>/dev/null ||
		git -C "$VERSION_REPO" fetch -q --depth=1 origin "$parent" >/dev/null 2>&1 || return 1
	printf '%s\n' "$parent"
}
catalog_version() { jq -r '.plugins[] | select(.name == "pstack") | .version'; }
release_skip() {
	if [ -n "${CI:-}" ]; then
		report "release version" "FAIL"
		violate "$1, CI cannot skip this"
	else
		report "release version" "SKIP  $1"
	fi
}
if ! base=$(version_base); then
	release_skip "no base commit to compare the catalog version against"
elif git -C "$VERSION_REPO" diff --quiet "$base" -- "${SHIPPED[@]}"; then
	report "release version" "PASS  nothing under ${SHIPPED[*]} differs from ${base:0:7}"
elif ! command -v bun >/dev/null; then
	release_skip "no bun to run Bun.semver.order"
else
	now_v=$(catalog_version <"$VERSION_REPO/.omp-plugin/marketplace.json")
	base_v=$(git -C "$VERSION_REPO" show "$base:.omp-plugin/marketplace.json" | catalog_version)
	order=$(bun -e 'console.log(Bun.semver.order(process.argv[1], process.argv[2]))' "$now_v" "$base_v" 2>&1)
	if [ "$order" = 1 ]; then
		report "release version" "PASS  $base_v at ${base:0:7} -> $now_v"
	else
		report "release version" "FAIL"
		violate "shipped files differ from ${base:0:7} and catalog version $now_v is not above $base_v there, so omp offers no upgrade"
		violate "raise omp-port/RELEASE by one and run CANON=<clone> bash omp-port/sync-upstream.sh rebuild"
	fi
fi

if [ "${CHECK_PORT_CONTRACTS_ONLY:-}" = 1 ]; then
	echo
	if [ "$fail" -eq 0 ]; then echo "check-port contracts: PASS"; else echo "check-port contracts: FAIL"; fi
	exit "$fail"
fi

if [ "${CHECK_PORT_NESTED:-}" = 1 ]; then
	report "gate mutations" "SKIP  nested run inside the mutation harness"
	report "worktree audit" "SKIP  nested run inside the mutation harness"
else
	mutation_log=$(mktemp)
	if CANON="$CANON" bash "$PORT_DIR/test-gate-mutations.sh" >"$mutation_log" 2>&1; then
		report "gate mutations" "PASS  $(grep -c 'rejected$' "$mutation_log") mutations rejected, each by its own check"
	else
		report "gate mutations" "FAIL"
		while read -r line; do [ -n "$line" ] && violate "$line"; done <"$mutation_log"
	fi
	rm -f "$mutation_log"
	if [ -f "$PORT_DIR/test-worktree-audit.sh" ]; then
		audit_log=$(mktemp)
		if bash "$PORT_DIR/test-worktree-audit.sh" >"$audit_log" 2>&1; then
			report "worktree audit" "PASS  omp-port/test-worktree-audit.sh"
		else
			report "worktree audit" "FAIL"
			while read -r line; do [ -n "$line" ] && violate "$line"; done <"$audit_log"
		fi
		rm -f "$audit_log"
	else
		report "worktree audit" "SKIP  omp-port/test-worktree-audit.sh not present"
	fi
fi

missing=""
while read -r p; do
	[ -e "skills/poteto-mode/$p" ] || missing="$missing $p"
done < <(grep -rohE 'playbooks/[a-z-]+\.md|references/[a-z-]+\.md' skills/poteto-mode --include='*.md' | sort -u)
if [ -n "$missing" ]; then
	report "internal links" "FAIL"
	for m in $missing; do violate "dangling: $m"; done
else
	report "internal links" "PASS  every playbook and reference resolves"
fi

parity() {
	local label="$1" a="$2" b="$3" pre_a="$4" suf_a="$5" pre_b="$6" suf_b="$7" only_a only_b
	only_a=$(comm -23 <(printf '%s\n' "$a" | grep .) <(printf '%s\n' "$b" | grep .))
	only_b=$(comm -13 <(printf '%s\n' "$a" | grep .) <(printf '%s\n' "$b" | grep .))
	if [ -n "$only_a$only_b" ]; then
		report "$label" "FAIL"
		while read -r x; do [ -n "$x" ] && violate "$pre_a$x$suf_a"; done <<<"$only_a"
		while read -r x; do [ -n "$x" ] && violate "$pre_b$x$suf_b"; done <<<"$only_b"
	else
		report "$label" "PASS  $(printf '%s\n' "$a" | grep -c .) names, index and tree agree"
	fi
}

index_names() {
	awk -v section="$1" '
		function kebab(title) {
			gsub(/[^A-Za-z0-9 -]/, "", title)
			title = tolower(title)
			gsub(/ /, "-", title)
			return title
		}
		$0 == "## " section { inside = 1; next }
		/^## / { inside = 0 }
		!inside { next }
		/^- \*\*/ {
			name = ""
			if (match($0, "[*][*][a-z-]+[*][*]")) {
				name = substr($0, RSTART + 2, RLENGTH - 4)
				gsub(/[()]/, "", name)
			} else if (match($0, "[`]playbooks/[a-z-]+[.]md[`]")) {
				name = substr($0, RSTART + 11, RLENGTH - 15)
			}
			if (name == "") {
				title = $0
				sub(/^- \*\*/, "", title)
				sub(/\*\*.*/, "", title)
				name = kebab(title)
			}
			sub(/^principle-/, "", name)
			print name
			next
		}
		!/[`*]/ && /, / && /\.$/ {
			n = split(substr($0, 1, length($0) - 1), titles, /, /)
			for (i = 1; i <= n; i++) print kebab(titles[i])
		}
	' "$ROUTER" | grep .
}

ROUTER=skills/poteto-mode/SKILL.md
parity "principle parity" \
	"$(index_names Principles | sed 's/^/principle-/' | sort -u)" \
	"$(for d in skills/principle-*/; do basename "$d"; done | sort -u)" \
	'index names ' ', no leaf' \
	'leaf ' ' not in the Principles index'

parity "playbook parity" \
	"$(index_names Playbooks | sort -u)" \
	"$(for f in skills/poteto-mode/playbooks/*.md; do basename "$f" .md; done | sort -u)" \
	'index names playbook ' ', no file' \
	'playbook ' ' not named in the Playbooks index'

if [ -f "$ALLOW" ]; then
	stale_allow=""
	bad_allow=""
	while IFS=$'\t' read -r entry name _ || [ -n "$entry" ]; do
		case "$entry" in '' | '#'*) continue ;; esac
		pat=$(pattern_for "$name")
		lineno=${entry##*:}
		if [ -z "$pat" ] || ! [[ $lineno =~ ^[0-9]+$ ]]; then
			bad_allow="$bad_allow $entry"
			continue
		fi
		printf '%s\n' "$(sed -n "${lineno}p" "${entry%:*}")" | grep -qE "$pat" ||
			stale_allow="$stale_allow $entry"
	done <"$ALLOW"
	if [ -n "$stale_allow$bad_allow" ]; then
		report "allowlist" "FAIL"
		for s in $bad_allow; do violate "malformed allowlist entry $s"; done
		for s in $stale_allow; do violate "stale allowlist entry $s"; done
	else
		report "allowlist" "PASS  $(grep -cv '^#' "$ALLOW") entries still match their own pattern"
	fi
fi

bad=""
nfm=0
for d in skills/*/; do
	n=$(basename "$d")
	nfm=$((nfm + 1))
	fm=$(sed -n 's/^name: *//p' "$d/SKILL.md" 2>/dev/null | head -1 | tr -d '"' | tr -d "'")
	[ -n "$fm" ] || bad="$bad $n"
done
if [ -n "$bad" ]; then
	report "frontmatter name" "FAIL"
	for n in $bad; do violate "skills/$n/SKILL.md has no frontmatter name"; done
else
	report "frontmatter name" "PASS  $nfm skills, each SKILL.md names itself"
fi
markers=$(grep -rIl -E "$PAT_MARKER" "${SCOPE[@]}" 2>/dev/null || true)
if [ -n "$markers" ]; then
	report "conflict markers" "FAIL"
	while read -r m; do [ -n "$m" ] && violate "unresolved merge: $m"; done <<<"$markers"
else
	report "conflict markers" "PASS  no unresolved merge left"
fi

read -r nskills nplays nprinc < <(port_counts .)
MARKET=../../.omp-plugin/marketplace.json
pin7=$(cut -c1-7 ../../omp-port/UPSTREAM)
stale=""
grep -qF "$nskills skills" "$MARKET" 2>/dev/null || stale="$stale$MARKET wants \"$nskills skills\""$'\n'
grep -qF "$nplays playbooks" "$MARKET" 2>/dev/null || stale="$stale$MARKET wants \"$nplays playbooks\""$'\n'
grep -qF "$nprinc principles" "$MARKET" 2>/dev/null || stale="$stale$MARKET wants \"$nprinc principles\""$'\n'
grep -qF " at $pin7." "$MARKET" 2>/dev/null ||
	stale="$stale$MARKET wants the pinned sha \" at $pin7.\""$'\n'
if [ -n "$stale" ]; then
	report "counts" "FAIL"
	while read -r s; do [ -n "$s" ] && violate "$s"; done <<<"$stale"
else
	report "counts" "PASS  $nskills skills, $nplays playbooks, $nprinc principles, pin $pin7"
fi

ownmissing=""
ownn=0
while IFS= read -r p; do
	ownn=$((ownn + 1))
	[ -e "$p" ] || ownmissing="$ownmissing$p missing"$'\n'
done < <(owned_paths)
[ "$ownn" -gt 0 ] || ownmissing="no omp-port/owned.txt entries, the build has nothing to carry"$'\n'
if [ -n "$ownmissing" ]; then
	report "owned" "FAIL"
	while read -r o; do [ -n "$o" ] && violate "$o"; done <<<"$ownmissing"
else
	report "owned" "PASS  $ownn owned path(s) present"
fi

# omp's agent-plugins provider needs plugin.json at the package root, accepts a closed set of skill
# frontmatter fields, and skips skills carrying disable-model-invocation, icon, color, or globs.
if [ -e plugin.json ]; then
	report "plugin manifest" "FAIL"
	violate "plugins/pstack/plugin.json present; omp's agent-plugins provider skips every skill with an omp-only frontmatter field"
else
	report "plugin manifest" "PASS  no Agent Plugins manifest, so omp-plugins loads every skill"
fi

nomech=""
[ -f skills/omp-mechanics/SKILL.md ] || nomech="${nomech}skills/omp-mechanics/SKILL.md missing"$'\n'
grep -qF 'skill://omp-mechanics' extensions/potetomode/index.js 2>/dev/null ||
	nomech="${nomech}extensions/potetomode/index.js must point the reminder at skill://omp-mechanics"$'\n'
if [ -n "$nomech" ]; then
	report "mechanics" "FAIL"
	while read -r m; do [ -n "$m" ] && violate "$m"; done <<<"$nomech"
else
	report "mechanics" "PASS  omp-mechanics installed and named in the reminder"
fi

unreg=""
for ext in potetomode pstackpolicy; do
	grep -qF "./extensions/$ext/index.js" package.json 2>/dev/null ||
		unreg="${unreg}package.json does not register extensions/$ext/index.js"$'\n'
	[ -f "extensions/$ext/index.js" ] ||
		unreg="${unreg}extensions/$ext/index.js is missing"$'\n'
done
grep -qF 'Stop here and return this step to the operator' extensions/pstackpolicy/index.js 2>/dev/null ||
	unreg="${unreg}extensions/pstackpolicy refusal no longer returns the step to the operator"$'\n'
if [ -n "$unreg" ]; then
	report "extensions" "FAIL"
	while read -r u; do [ -n "$u" ] && violate "$u"; done <<<"$unreg"
else
	report "extensions" "PASS  both extensions present and registered"
fi

pin="$PORT_PIN"
scratch=$(mktemp -d)
buildlog=$(mktemp)
canon_ok=no
if ! ensure_canon "$TARGET_SHA" >"$buildlog" 2>&1 || ! ensure_canon "$pin" >>"$buildlog" 2>&1; then
	if [ -n "${CI:-}" ]; then
		report "reproducible" "FAIL"
		violate "no clone at $CANON and cloning $UPSTREAM_URL failed, CI cannot skip this"
	else
		if ! git -C "$CANON" cat-file -e "${TARGET_SHA}^{commit}" 2>/dev/null; then
			report "reproducible" "FAIL"
			violate "target sha $TARGET_SHA does not resolve in the clone at $CANON, so nothing about it was checked"
		else
			report "reproducible" "SKIP  no clone at $CANON and cloning $UPSTREAM_URL failed"
		fi
	fi
elif ! build_tree "$pin" "$scratch" >>"$buildlog" 2>&1; then
	report "reproducible" "FAIL"
	violate "build at ${pin:0:7} failed, rules or a patch no longer applies"
	while read -r l; do [ -n "$l" ] && violate "$l"; done < <(tail -n 5 "$buildlog")
else
	canon_ok=yes
	while IFS= read -r p; do
		[ -e "$p" ] || continue
		rm -rf "$scratch/$p"
		mkdir -p "$(dirname "$scratch/$p")"
		cp -a "$p" "$scratch/$p"
	done < <(owned_paths)
	delta=""
	for d in "${SCOPE[@]}"; do
		if comparison=$(diff -rq "$scratch/$d" "$d" -x node_modules 2>&1); then
			continue
		else
			status=$?
		fi
		delta="${delta}${d}: diff exited with status $status"$'\n'"$comparison"$'\n'
	done
	up=$(upstream_version "$pin" 2>/dev/null) || up=""
	if ! rev=$(read_release 2>&1); then
		vdelta=$rev
	elif ! want=$(port_version "$up" "$rev" 2>&1); then
		vdelta=$want
	else
		vdelta=$(jq -rs --arg w "$want" --arg p "pstack $up at ${pin:0:7}." '
			.[0].version as $pkg | .[1] as $m | ($m.plugins[] | select(.name == "pstack")) as $e
			| (if $pkg != $w then "package.json version \($pkg), the build writes \($w)" else empty end),
			  (if $m.metadata.version != $w then "marketplace.json metadata.version \($m.metadata.version), the build writes \($w)" else empty end),
			  (if $e.version != $w then "marketplace.json pstack version \($e.version), the build writes \($w)" else empty end),
			  (if ($e.description | contains($p)) then empty else "marketplace.json pstack description lacks \"\($p)\"" end)' \
			package.json "$MARKET")
	fi
	delta="$delta${vdelta:+$'\n'$vdelta}"
	if [ -n "$delta" ]; then
		report "reproducible" "FAIL"
		while read -r l; do [ -n "$l" ] && violate "$l"; done <<<"$delta"
	else
		report "reproducible" "PASS  tree and version $want equal the build at ${pin:0:7}"
	fi
fi

if [ "$canon_ok" = yes ] && [ "$TARGET_SHA" != "$pin" ]; then
	tscratch=$(mktemp -d)
	if build_tree "$TARGET_SHA" "$tscratch" >"$buildlog" 2>&1; then
		report "target builds" "PASS  rules and patches apply at ${TARGET_SHA:0:7}"
	else
		report "target builds" "FAIL"
		violate "the build fails at ${TARGET_SHA:0:7}: a rule or a patch no longer applies, so this upstream commit cannot be synced yet"
		while read -r l; do [ -n "$l" ] && violate "$l"; done < <(tail -n 5 "$buildlog")
	fi
	rm -rf "$tscratch"
elif [ "$TARGET_SHA" = "$pin" ]; then
	report "target builds" "SKIP  target is the pin, reproducible already built it"
else
	report "target builds" "SKIP  needs the clone at $CANON"
fi

if [ "$canon_ok" = yes ]; then
	if untiered=$(untiered_slugs "$TARGET_SHA" 2>/dev/null); then
		if [ -n "$untiered" ]; then
			report "untiered slugs" "REPORT  $(printf '%s\n' "$untiered" | wc -l) slug(s) only the catch-all rewrote at ${TARGET_SHA:0:7}"
			printf '%s\n' "$untiered" | sed 's/^/  /'
		else
			report "untiered slugs" "REPORT  none, every slug has a tiered rule at ${TARGET_SHA:0:7}"
		fi
	else
		report "untiered slugs" "FAIL"
		violate "the catch-all probe failed, so coverage is unknown; an empty list here is not a clean one"
	fi
else
	report "untiered slugs" "SKIP  needs the clone at $CANON"
fi

if git -C "$CANON" cat-file -e "${TARGET_SHA}^{commit}" 2>/dev/null; then
	drift=$(owned_drift "$TARGET_SHA")
	if [ -n "$drift" ]; then
		report "owned drift" "FAIL"
		while IFS=$'\t' read -r p reviewed now; do
			if [ "$reviewed" = - ]; then
				violate "$p: upstream now carries pstack/$p at ${TARGET_SHA:0:7} as $now, and owned.txt says it has none"
			elif [ "$now" = - ]; then
				violate "$p: upstream no longer carries pstack/$p at ${TARGET_SHA:0:7}; owned.txt reviewed $reviewed"
			else
				violate "$p: upstream moved at ${TARGET_SHA:0:7}, reviewed $reviewed, now $now; read git -C $CANON diff $reviewed $now"
			fi
		done <<<"$drift"
		violate "carry what the owned copy needs, then record the object you read in omp-port/owned.txt"
	else
		report "owned drift" "PASS  $(owned_paths | grep -c .) owned path(s) match the upstream object last reviewed, at ${TARGET_SHA:0:7}"
	fi
else
	report "owned drift" "SKIP  needs the clone at $CANON"
fi

probes=skip
dead=""
causes=""
if [ "$canon_ok" = yes ]; then
	probes=failed
	if ! dead=$(dead_rules "$TARGET_SHA" 2>/dev/null); then
		report "rule liveness" "FAIL"
		violate "the marked build failed, so liveness is unknown; an empty result here is not a clean one"
	elif ! causes=$(dead_rule_causes "$TARGET_SHA" "$dead"); then
		report "rule liveness" "FAIL"
		violate "a rule failed to run on its own against upstream, so why rules fire nothing is unknown"
	elif [ -z "$dead" ]; then
		probes=ok
		report "rule liveness" "PASS  every rule fired at ${TARGET_SHA:0:7}"
	else
		probes=ok
		report "rule liveness" "REPORT  $(grep -c . <<<"$dead") rule(s) fired nothing at ${TARGET_SHA:0:7}: $(cut -f2 <<<"$causes" | sort | uniq -c | awk '{ printf "%s%s %s", (NR > 1 ? ", " : ""), $1, $2 }')"
	fi
else
	report "rule liveness" "SKIP  needs the clone at $CANON"
fi
probe_unknown() {
	if [ "$probes" = skip ]; then
		report "$1" "SKIP  needs the clone at $CANON"
	else
		report "$1" "FAIL"
		violate "rule liveness could not run, so this is unknown"
	fi
}

if [ "$probes" = ok ]; then
	bad=""
	stale_set=$(awk -F'\t' '$2 == "stale" { print $1 }' <<<"$causes")
	exempted=$(ledger_rules "$stale_rows")
	while IFS=$'\t' read -r n rule; do
		[ -n "$n" ] || continue
		grep -qxF "$n" <<<"$stale_set" || continue
		grep -qxF "$n" <<<"$exempted" || bad="${bad}rules.sed:${n}: ${rule}"$'\n'
	done <<<"$dead"
	while IFS=$'\t' read -r _ n at _; do
		[ -n "$n" ] || continue
		grep -qxF "$n" <<<"$stale_set" && continue
		cause=$(awk -F'\t' -v n="$n" '$1 == n { print "it fires nothing, cause " $2 }' <<<"$causes")
		bad="${bad}${at} exempts rules.sed:${n}, which matches upstream text at ${TARGET_SHA:0:7}; ${cause:-it fires in the build}"$'\n'
	done < <(awk -F'\t' '$1 == "ok"' <<<"$stale_rows")
	if [ -n "$bad" ]; then
		report "rule staleness" "FAIL"
		while read -r l; do [ -n "$l" ] && violate "$l"; done <<<"$bad"
		violate "a rule matching no upstream text can never fire again; fix its left side or exempt it in omp-port/stale-exempt.tsv, and delete an exemption whose rule matches upstream"
	else
		report "rule staleness" "PASS  $(grep -c . <<<"$stale_set") stale rule(s) at ${TARGET_SHA:0:7}, each exempted, and no exemption on a live rule"
	fi
else
	probe_unknown "rule staleness"
fi

if [ "$probes" = ok ]; then
	bad=""
	shadow_set=$(awk -F'\t' '$2 == "shadowed" { print $1 }' <<<"$causes")
	recorded=$(ledger_rules "$shadow_rows")
	while IFS=$'\t' read -r n _ by span; do
		grep -qxF "$n" <<<"$recorded" ||
			bad="${bad}rules.sed:${n} never fires: ${by} rewrite its own match first, e.g. ${span}"$'\n'
	done < <(awk -F'\t' '$2 == "shadowed"' <<<"$causes")
	while IFS=$'\t' read -r _ n at _; do
		[ -n "$n" ] || continue
		grep -qxF "$n" <<<"$shadow_set" ||
			bad="${bad}${at} records rules.sed:${n} as shadowed, and at ${TARGET_SHA:0:7} it is not"$'\n'
	done < <(awk -F'\t' '$1 == "ok"' <<<"$shadow_rows")
	if [ -n "$bad" ]; then
		report "rule shadowing" "FAIL"
		while read -r l; do [ -n "$l" ] && violate "$l"; done <<<"$bad"
		violate "move the rule above the one that starves it, delete it if it duplicates that rule, or record why it stays in omp-port/shadow-exempt.tsv"
	else
		report "rule shadowing" "PASS  $(grep -c . <<<"$shadow_set") shadowed rule(s) at ${TARGET_SHA:0:7}, each recorded"
	fi
else
	probe_unknown "rule shadowing"
fi

if [ "$canon_ok" = yes ]; then
	if spans=$(wildcard_spans "$TARGET_SHA"); then
		bad=""
		pin_spans=""
		nwild=0
		while IFS=$'\t' read -r n _ wild _ _ _ rule; do
			[ "$wild" != - ] || continue
			nwild=$((nwild + 1))
			mine=$(awk -F'\t' -v n="$n" '$1 == n { print substr($0, index($0, "\t") + 1) }' <<<"$spans")
			hash=$(if [ -n "$mine" ]; then printf '%s\n' "$mine"; fi | sha256sum | cut -d' ' -f1)
			at=$(awk -F'\t' -v n="$n" '$1 == "ok" && $2 == n { print $3 }' <<<"$swallow_rows")
			reviewed=$(awk -F'\t' -v n="$n" '$1 == "ok" && $2 == n { print $4 }' <<<"$swallow_rows")
			if [ -z "$at" ]; then
				bad="${bad}rules.sed:${n} has no swallow.tsv row; its spans hash to ${hash}: ${rule}"$'\n'
				continue
			fi
			[ "$reviewed" != "$hash" ] || continue
			bad="${bad}${at} rules.sed:${n} swallows different text at ${TARGET_SHA:0:7}: reviewed ${reviewed:0:12}, now ${hash}"$'\n'
			changed=""
			if [ "$TARGET_SHA" != "$pin" ]; then
				[ -n "$pin_spans" ] || pin_spans=$(wildcard_spans "$pin") || pin_spans=""
				was=$(awk -F'\t' -v n="$n" '$1 == n { print substr($0, index($0, "\t") + 1) }' <<<"$pin_spans")
				changed=$(diff <(printf '%s\n' "$was") <(printf '%s\n' "$mine") | sed -n 's/^< /  - at the pin: /p; s/^> /  + at the target: /p')
			fi
			[ -n "$changed" ] || changed=$(printf '%s\n' "$mine" | sed 's/^/  now: /')
			bad="${bad}${changed}"$'\n'
		done <<<"$rules_table"
		if [ -n "$bad" ]; then
			report "swallow ledger" "FAIL"
			while IFS= read -r l; do [ -n "$l" ] && violate "$l"; done <<<"$bad"
			violate "read what the wildcard now swallows; then narrow the rule, or record the new hash in omp-port/swallow.tsv with why dropping that text is right"
		else
			report "swallow ledger" "PASS  $nwild wildcard rule(s) swallow exactly the spans last reviewed, at ${TARGET_SHA:0:7}"
		fi
	else
		report "swallow ledger" "FAIL"
		violate "the upstream extract failed, so what the wildcards swallow is unknown"
	fi
else
	report "swallow ledger" "SKIP  needs the clone at $CANON"
fi

rm -rf "$scratch" "$buildlog"

echo
if [ "$fail" -eq 0 ]; then echo "check-port: PASS"; else echo "check-port: FAIL"; fi
exit "$fail"
