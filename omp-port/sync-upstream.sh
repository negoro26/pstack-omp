#!/usr/bin/env bash
# Build the omp port of pstack from an upstream cursor/plugins commit. Port-only file, never upstream.
#
# The port is a build, not a maintained tree. plugins/pstack/{skills,agents} is upstream text at
# the pinned sha with omp-port/rules.sed applied, omp-port/patches/*.patch applied on top, and the
# paths in omp-port/owned.txt carried across. Upstream prose can therefore never conflict with
# port prose, because the port never edits upstream files in place.
#
# Usage
#   bash omp-port/sync-upstream.sh check
#       Lists upstream commits touching pstack/ since the pin, newest first, one per line as
#       "<short-sha>\t<date>\t<subject>". Empty stdout and exit 0 mean no drift. The resolved
#       target head sha is written to stderr as "target <full-sha>", and also to the file named
#       by SYNC_TARGET_OUT when that variable is set, which is how CI captures it.
#       stderr also carries one "shadowed <path>: ..." line per path in omp-port/owned.txt, which
#       the build restores from HEAD and therefore never applies upstream edits to.
#   bash omp-port/sync-upstream.sh [<target-sha>]
#       Rebuilds plugins/pstack at <target-sha> and moves the pin to it. <target-sha> must be a
#       full 40-hex sha that touched pstack/. Default is the newest such commit. Refuses to run
#       when the built tree carries uncommitted changes, owned paths excepted, and lists every
#       such path. Rerunning a sync that stopped partway, with the same target, finishes it even
#       though the tree it left looks dirty. omp-port/RELEASE resets to 0 when upstream's
#       version changes and goes up by one when it does not.
#   bash omp-port/sync-upstream.sh rebuild
#       Rebuilds at the current pin without moving it, which is what a maintainer runs after
#       editing rules.sed, patches/, owned.txt, or RELEASE. Uncommitted build output is what it
#       replaces, so unlike a sync it does not refuse a dirty tree.
#
# Exit 0 clean, 1 failure, including a patch that no longer applies.
# Override the canonical checkout location with CANON=/path.
set -euo pipefail
. "$(dirname "$0")/lib.sh"
cd "$(dirname "$0")/.."

PIN_FILE=omp-port/UPSTREAM
SYNC_MARKER=$(git rev-parse --git-path pstack-sync)

die() { printf 'sync-upstream: %s\n' "$*" >&2; exit 1; }

read_pin() {
	[ -f "$PIN_FILE" ] ||
		die "no pin at $PIN_FILE, create it holding the full 40-hex upstream sha this port was built from"
	local p
	p=$(tr -d '[:space:]' <"$PIN_FILE")
	[[ $p =~ ^[0-9a-f]{40}$ ]] || die "$PIN_FILE must hold one full 40-hex sha, got '$p'"
	printf '%s\n' "$p"
}

pstack_log() {
	gh api "repos/cursor/plugins/commits?path=pstack&sha=main&per_page=100" \
		--jq '.[] | [.sha, .sha[0:7], (.commit.author.date|split("T")[0]), (.commit.message|split("\n")[0])] | @tsv'
}

commits_since() {
	local pin="$1" log="$2" out st=0
	out=$(printf '%s\n' "$log" |
		awk -F'\t' -v pin="$pin" '$1==pin { seen=1; exit } { print $2"\t"$3"\t"$4 } END { if (!seen) exit 3 }') || st=$?
	[ "$st" -eq 0 ] ||
		die "pin $pin is not among the last 100 upstream pstack commits, widen the query in pstack_log"
	[ -z "$out" ] || printf '%s\n' "$out"
}

# temp file in the git dir: a killed run must not leave it where `git add -A plugins/pstack` stages it
write_json() {
	local path="$1" tmp
	shift
	tmp=$(mktemp "$SYNC_MARKER.XXXXXX")
	jq --indent 2 "$@" "$path" >"$tmp" && chmod --reference="$path" "$tmp" && mv "$tmp" "$path" || {
		rm -f "$tmp"
		return 1
	}
}

do_build() {
	local sha="$1" pin="$2" move="$3" up base rev version work n p k
	ensure_canon "$sha" "$pin" || die "no canonical checkout at $CANON and cloning $UPSTREAM_URL failed"
	# before the worktree changes: a failed lazy blob fetch must not strand a rebuilt tree
	up=$(upstream_version "$sha")
	base=$(read_release) || die "fix $RELEASE_FILE before building"
	rev=$base
	if [ "$move" = yes ]; then
		if [ "$(upstream_version "$pin")" = "$up" ]; then rev=$((rev + 1)); else rev=0; fi
	fi
	version=$(port_version "$up" "$rev") || die "no publishable version for upstream $up at revision $rev"
	work=$(mktemp -d)
	build_tree "$sha" "$work" || {
		rm -rf "$work"
		die "build at ${sha:0:7} failed, see the output above"
	}
	[ "$move" != yes ] || printf '%s %s %s %s\n' "$sha" "$pin" "$base" "$(git rev-parse HEAD)" >"$SYNC_MARKER"
	install_tree "$work" || die "installing the built tree failed"
	rm -rf "$work"

	read -r n p k < <(port_counts plugins/pstack)
	write_json plugins/pstack/package.json --arg v "$version" '.version = $v'
	write_json .omp-plugin/marketplace.json --arg v "$version" \
		--arg d "$n skills, $p playbooks, $k principles, the poteto-mode pin, and two agents. Upstream cursor/plugins pstack $up at ${sha:0:7}." \
		'.metadata.version = $v
		 | (.plugins[] | select(.name == "pstack")) |= (.version = $v | .description = $d)'
	printf '%s\n' "$rev" >"$RELEASE_FILE"
	[ "$move" != yes ] || printf '%s\n' "$sha" >"$PIN_FILE"
	git add -A plugins/pstack "$PIN_FILE" "$RELEASE_FILE" plugins/pstack/package.json .omp-plugin/marketplace.json
	rm -f "$SYNC_MARKER"

	printf '\npin      %s -> %s\nversion  %s, upstream %s at port revision %s\ncounts   %s skills, %s playbooks, %s principles\nchanged  %s files under plugins/pstack\n' \
		"${pin:0:7}" "$(cut -c1-7 "$PIN_FILE")" "$version" "$up" "$rev" "$n" "$p" "$k" \
		"$(git status --porcelain -- plugins/pstack | wc -l)"
	untiered_slugs "$sha" | sed 's/^/untiered /'
}

cmd_sync() {
	local target="${1:-}" pin touched p rel bad marked='' from base head=''
	pin=$(read_pin)
	touched=$(pstack_log | cut -f1)
	[ -n "$target" ] || target=${touched%%$'\n'*}
	[[ $target =~ ^[0-9a-f]{40}$ ]] || die "target must be a full 40-hex sha, got '$target'"
	grep -qxF "$target" <<<"$touched" ||
		die "target $target does not touch pstack/, the pin must be a commit that touched pstack/"
	[ ! -f "$SYNC_MARKER" ] || read -r marked from base head <"$SYNC_MARKER" || true
	[ "$head" = "$(git rev-parse HEAD)" ] || marked=''
	if [ "$marked" = "$target" ]; then
		printf 'sync-upstream: finishing the interrupted sync to %s\n' "$target" >&2
		printf '%s\n' "$base" >"$RELEASE_FILE"
		do_build "$target" "$from" yes
		return 0
	fi
	if [ "$pin" = "$target" ]; then
		printf 'sync-upstream: already at %s, nothing to do\n' "$target"
		return 0
	fi
	bad=$(git status --porcelain -z --no-renames --untracked-files=all -- plugins/pstack/skills plugins/pstack/agents |
		while IFS= read -r -d '' p; do
			p=${p:3}
			while IFS= read -r rel; do
				if [[ "$p" == "plugins/pstack/$rel" || "$p" == "plugins/pstack/$rel/"* ]]; then
					continue 2
				fi
			done < <(owned_paths)
			printf '%q\n' "$p"
		done) || exit
	if [ -n "$bad" ]; then
		printf '%s\n' "$bad" >&2
		die "uncommitted changes the build would destroy, commit or stash them first"
	fi
	do_build "$target" "$pin" yes
}

cmd_rebuild() {
	local pin
	pin=$(read_pin)
	do_build "$pin" "$pin" no
}

# stderr, because check's stdout is the drift list and empty means no drift
shadowed_report() {
	local pin="$1" rel n prog pindate
	pindate=$(gh api "repos/cursor/plugins/commits/$pin" --jq '.commit.committer.date' 2>/dev/null || true)
	if [ -z "$pindate" ]; then
		printf 'shadowed: pin %s unreadable, no count computed\n' "${pin:0:7}" >&2
		return 0
	fi
	prog=$(printf 'length as $n | if $n == 0 then "no-upstream-path" else (map(select(.commit.committer.date > "%s")) | length) end' "$pindate")
	owned_paths | while read -r rel; do
		[ -n "$rel" ] || continue
		if ! n=$(gh api "repos/cursor/plugins/commits?path=pstack/$rel&sha=main&per_page=100" --jq "$prog" 2>/dev/null </dev/null); then
			printf 'shadowed %s: unreadable, widen the query\n' "$rel" >&2
		else
			case "$n" in
			no-upstream-path) printf 'shadowed %s: no upstream path, port-only\n' "$rel" >&2 ;;
			0) printf 'shadowed %s: at the pin\n' "$rel" >&2 ;;
			*) printf 'shadowed %s: %s upstream commit(s) ahead of the pin, none applied\n' "$rel" "$n" >&2 ;;
			esac
		fi
	done
}

case "${1:-}" in
check)
	pin=$(read_pin)
	log=$(pstack_log)
	target=${log%%$'\t'*}
	printf 'target %s\n' "$target" >&2
	[ -z "${SYNC_TARGET_OUT:-}" ] || printf '%s\n' "$target" >"$SYNC_TARGET_OUT"
	commits_since "$pin" "$log"
	shadowed_report "$pin"
	;;
rebuild) cmd_rebuild ;;
-h | --help) sed -n '2,27p' "$0" ;;
*) cmd_sync "${1:-}" ;;
esac
