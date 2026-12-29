#!/usr/bin/env bash
# Checks FOLLOWUP comments. See "Temporary workarounds" in the README.
#
# Usage: followups.sh lint|dry-run|open-issues

set -euo pipefail

mode="${1:-}"
case "$mode" in
lint | dry-run | open-issues) ;;
*)
    echo "Usage: $0 lint|dry-run|open-issues" >&2
    exit 2
    ;;
esac

pr_pattern='^pr ([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)#([0-9]+) in ([A-Za-z0-9_-]+)$'
cached_pattern='^cached ([A-Za-z0-9_.-]+) for ([a-z0-9_]+-[a-z]+) in ([A-Za-z0-9_-]+)$'

# Prints "owner/repo ref" for a GitHub flake input.
upstream_of() {
    jq -er --arg input "$1" '
        .nodes[.nodes.root.inputs[$input] | strings].original
        | select(.type == "github")
        | "\(.owner)/\(.repo) \(.ref // "HEAD")"
    ' flake.lock
}

# Each check sets `outcome` to waiting, ready or closed, and `reason` to match.
check_pr() {
    local pr_repo="$1" number="$2" input="$3" repo="$4" ref="$5"
    local pr state sha status
    local link="[$pr_repo#$number](https://github.com/$pr_repo/pull/$number)"

    pr=$(gh api "repos/$pr_repo/pulls/$number" \
        --jq '"\(if .merged then "merged" else .state end) \(.merge_commit_sha)"') || return 1
    read -r state sha <<< "$pr"
    case "$state" in
    merged) ;;
    closed)
        outcome=closed
        reason="$link was closed without being merged, so this needs another fix to wait for."
        return
        ;;
    *)
        outcome=waiting
        reason="$pr_repo#$number is not merged"
        return
        ;;
    esac

    status=$(gh api "repos/$repo/compare/$sha...$ref?per_page=1" --jq .status) || return 1
    case "$status" in
    ahead | identical)
        outcome=ready
        reason="$link has reached \`$input\` ($repo, $ref)."
        ;;
    behind | diverged)
        outcome=waiting
        reason="$pr_repo#$number is merged but not in $input yet"
        ;;
    *) return 1 ;;
    esac
}

check_cached() {
    local package="$1" system="$2" input="$3" repo="$4" ref="$5"
    local path hash code

    path=$(nix eval --raw "github:$repo/$ref#legacyPackages.$system.$package.outPath") || return 1
    hash=$(basename "$path")
    hash="${hash%%-*}"
    code=$(curl --silent --show-error --retry 3 --output /dev/null \
        --write-out '%{http_code}' "https://cache.nixos.org/$hash.narinfo") || return 1
    case "$code" in
    200)
        outcome=ready
        reason="The unmodified \`$package\` in \`$input\` ($repo, $ref) now builds for $system: it is in cache.nixos.org."
        ;;
    404)
        outcome=waiting
        reason="$package for $system is not in cache.nixos.org"
        ;;
    *) return 1 ;;
    esac
}

open_issue() {
    local file="$1" line="$2" condition="$3" text="$4" input="$5"
    local key="<!-- followup: $outcome | $condition | $text -->"
    local title="Follow up: $text"
    local update="" body

    if grep -qxF -- "$key" <<< "$known"; then
        echo "  already has an issue"
        return
    fi
    if [ "$outcome" = closed ]; then
        title="Upstream fix closed: $text"
    else
        update="If \`flake.lock\` is older than that, run \`nix flake update $input\` first."
    fi
    body="$reason $update

> $text

Flagged in [\`$file:$line\`](https://github.com/$GITHUB_REPOSITORY/blob/$GITHUB_SHA/$file#L$line). Closing this issue without changing the comment silences it.

$key"

    if [ "$mode" = dry-run ]; then
        printf '  would open "%s":\n%s\n' "$title" "$body"
        return
    fi
    gh api "repos/$GITHUB_REPOSITORY/issues" --method POST \
        --raw-field "title=$title" --raw-field "body=$body" \
        --raw-field "assignees[]=$GITHUB_REPOSITORY_OWNER" \
        --jq '"  opened \(.html_url)"' || return 1
    known+=$'\n'"$key"
}

known=""
if [ "$mode" != lint ]; then
    known=$(gh api --paginate \
        "repos/$GITHUB_REPOSITORY/issues?state=all&creator=github-actions%5Bbot%5D&per_page=100" \
        --jq '.[].body // "" | split("\n")[] | rtrimstr("\r") | select(startswith("<!-- followup: "))')
fi

comments=$(grep -rnIw --exclude-dir=.git --exclude='*.md' --exclude=followups.sh FOLLOWUP . || [ $? -eq 1 ])
failed=0

while IFS=: read -r file line content; do
    [ -n "$file" ] || continue
    file="${file#./}"
    outcome="" reason=""

    if ! [[ $content =~ FOLLOWUP\(([^\)]+)\):\ (.*[^[:space:]]) ]]; then
        echo "$file:$line: expected FOLLOWUP(<condition>): <what to do>" >&2
        failed=1
        continue
    fi
    condition="${BASH_REMATCH[1]}" text="${BASH_REMATCH[2]}"

    if [[ $condition =~ $pr_pattern ]]; then
        check=check_pr
    elif [[ $condition =~ $cached_pattern ]]; then
        check=check_cached
    else
        echo "$file:$line: unknown condition: $condition" >&2
        failed=1
        continue
    fi
    subject="${BASH_REMATCH[1]}" detail="${BASH_REMATCH[2]}" input="${BASH_REMATCH[3]}"

    if ! upstream=$(upstream_of "$input"); then
        echo "$file:$line: $input is not a GitHub input in flake.lock" >&2
        failed=1
        continue
    fi
    [ "$mode" != lint ] || continue
    read -r repo ref <<< "$upstream"

    echo "$file:$line: $condition"
    if ! "$check" "$subject" "$detail" "$input" "$repo" "$ref"; then
        echo "$file:$line: could not check: $condition" >&2
        failed=1
    elif [ "$outcome" = waiting ]; then
        echo "  waiting: $reason"
    elif ! open_issue "$file" "$line" "$condition" "$text" "$input"; then
        echo "$file:$line: could not open an issue" >&2
        failed=1
    fi
done <<< "$comments"

exit "$failed"
