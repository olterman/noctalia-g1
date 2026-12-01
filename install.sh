#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu

repo=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

install -Dm755 "$repo/bin/g1ec-bar" "$HOME/.local/bin/g1ec-bar"
echo "installed $HOME/.local/bin/g1ec-bar"

if ! command -v noctalia >/dev/null 2>&1; then
  echo "noctalia was not found in PATH; install the plugin files manually." >&2
  exit 0
fi

if ! noctalia msg plugins source list 2>/dev/null | awk '{print $1}' | grep -qx 'g1-local'; then
  noctalia msg plugins source add g1-local "$repo" .
fi

noctalia msg plugins source update g1-local || true
noctalia msg plugins enable olterman/g1 || true
noctalia msg config-reload >/dev/null 2>&1 || true

echo
echo "Plugin source installed. Restart Noctalia if the widget is not listed yet,"
echo "then open Settings > Bar and add 'G1 Fan Control'."
