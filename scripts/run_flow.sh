#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
nix develop ./librelane --command librelane --pdk gf180mcuD --pdk-root "${PDK_ROOT:-$HOME/.ciel}" src/config.json
python3 scripts/export_artifacts.py
