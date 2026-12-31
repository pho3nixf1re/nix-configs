#!/usr/bin/env bash
# Puts a rules file into a marked block of an instructions file, and leaves the
# rest of that file alone. Running it again replaces the block.
#
# Usage: merge-rules.sh <rules file> <instructions file>
set -euo pipefail

rules=$1
target=$2
begin='<!-- nix-configs agent-rules: begin -->'
end='<!-- nix-configs agent-rules: end -->'

rest=
if [[ -e $target ]]; then
    if [[ $(grep -cxF -- "$begin" "$target") != $(grep -cxF -- "$end" "$target") ]]; then
        echo "agent-rules: unbalanced markers in $target, leaving it unchanged" >&2
        exit 0
    fi
    rest=$(sed "/^$begin\$/,/^$end\$/d" "$target")
fi

merged=$(printf '%s\n%s\n%s' "$begin" "$(< "$rules")" "$end")
if [[ -n $rest ]]; then
    merged=$(printf '%s\n\n%s' "$rest" "$merged")
fi

if [[ ! -e $target || $merged != "$(< "$target")" ]]; then
    mkdir -p "$(dirname "$target")"
    printf '%s\n' "$merged" > "$target"
fi
