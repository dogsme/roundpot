#!/usr/bin/env bash
# RoundPot checks: format, lint, unit tests + filetest.
# Run from this directory. Requires the gno toolchain (v1.8.1) and GNOROOT
# pointing at a matching gno source tree (for the stdlib).
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.gno/bin:$PATH"
export GNOROOT="${GNOROOT:-$HOME/tools/gno}"
echo "== gno fmt =="
gno fmt -diff .
echo "== gno test =="
gno test -v .
echo "== OK =="
