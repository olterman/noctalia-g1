#!/bin/sh
# SPDX-License-Identifier: MIT
set -eu

if command -v noctalia >/dev/null 2>&1; then
  noctalia msg plugins disable olterman/g1 || true
  noctalia msg plugins source remove g1-local || true
  noctalia msg config-reload >/dev/null 2>&1 || true
fi

rm -f "$HOME/.local/bin/g1ec-bar"
echo "removed the G1 plugin source and g1ec-bar"
echo "remove the bar widget in Settings > Bar if it is still placed."
