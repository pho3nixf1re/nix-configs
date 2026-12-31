# Temporary tooling

When `nix` is available, use it to set up temporary tooling. This applies to all work, code and non-code, in any directory.

Temporary tooling means any CLI, interpreter, or library needed for the task at hand that isn't already installed and isn't a dependency of the project.

- One command: `nix run nixpkgs#<pkg> -- <args>`
- Several tools, or a binary named differently from its package: `nix shell nixpkgs#<a> nixpkgs#<b> -c <command>`
- Python with libraries: `nix shell --impure --expr '(builtins.getFlake "nixpkgs").legacyPackages.${builtins.currentSystem}.python3.withPackages (p: [ p.<lib> ])' -c python3 <script>`

Prefer this over `brew install`, `pip install`, `npm install -g`, and similar. Don't use `nix profile install` for temporary tools, since it persists.

If `nix` isn't available, or the package isn't in nixpkgs, use another method and say so.
