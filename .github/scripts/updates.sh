#!/usr/bin/env bash
# Checks every pinned package that has an update.sh. See "Package updates" in the README.
#
# Usage: updates.sh dry-run|open-issues

set -euo pipefail

mode="${1:-}"
case "$mode" in
dry-run | open-issues) ;;
*)
    echo "Usage: $0 dry-run|open-issues" >&2
    exit 2
    ;;
esac

cd "$(dirname "${BASH_SOURCE[0]}")/../.."

issues=$(gh api --paginate "repos/$GITHUB_REPOSITORY/issues?state=all&per_page=100" \
    --jq '.[] | select(has("pull_request") | not) | {number, state, title}')

open_issue() {
    local name="$1" dir="$2" current="$3" latest="$4"
    local prefix="Update $name to " title body open
    title="$prefix$latest"

    if jq -es --arg title "$title" 'any(.[]; .title == $title)' <<< "$issues" > /dev/null; then
        echo "  already has an issue"
        return
    fi

    body="$name is pinned to $current in \`$dir/package.nix\`. To update it, run this, check that it builds and commit the result:

\`\`\`bash
$dir/update.sh apply
\`\`\`"

    # Reuse an open issue for an older version.
    open=$(jq -rs --arg prefix "$prefix" \
        'map(select(.state == "open" and (.title | startswith($prefix)))) | first.number // empty' <<< "$issues") || return 1

    if [ "$mode" = dry-run ]; then
        printf '  would %s "%s":\n%s\n' "${open:+rename issue #}${open:-open}" "$title" "$body"
    elif [ -n "$open" ]; then
        gh api "repos/$GITHUB_REPOSITORY/issues/$open" --method PATCH \
            --raw-field "title=$title" --raw-field "body=$body" --jq '"  updated \(.html_url)"'
    else
        gh api "repos/$GITHUB_REPOSITORY/issues" --method POST \
            --raw-field "title=$title" --raw-field "body=$body" --jq '"  opened \(.html_url)"'
    fi
}

check() {
    local dir="$1" name current latest newest
    name=$(basename "$dir")

    current=$(sed -n 's/^  version = "\(.*\)";/\1/p' "$dir/package.nix") || return 1
    latest=$("$dir/update.sh" latest) || return 1
    echo "$name: pinned $current, latest $latest"
    [ -n "$current" ] && [ -n "$latest" ] || return 1

    newest=$(printf '%s\n' "$current" "$latest" | sort -V | tail -n 1)
    [ "$newest" = "$current" ] || open_issue "$name" "$dir" "$current" "$latest"
}

failed=0
while read -r script; do
    dir=$(dirname "$script")
    if ! check "$dir" < /dev/null; then
        echo "$dir: the check failed" >&2
        failed=1
    fi
done < <(git ls-files 'modules/**/update.sh')

exit "$failed"
