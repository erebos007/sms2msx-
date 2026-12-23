#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export DEVENV="${DEVENV:-$(realpath ../DevEnv-v1.1)}"
unset PROFILE SAFE_HINTS VARIANTS
bash run.sh > validation.txt
PROFILE=holdout VARIANTS="direct cache adaptive jitter hyst_jitter hinted" bash holdout/run.sh > holdout/validation.txt
PROFILE=holdout SAFE_HINTS=1 VARIANTS="direct cache adaptive hinted" bash holdout-safe/run.sh > holdout-safe/validation.txt
bash scheduler/run.sh > scheduler/validation.txt
