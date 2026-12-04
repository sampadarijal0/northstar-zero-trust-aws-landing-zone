#!/usr/bin/env bash
# Northstar landing zone - local validation pipeline.
# Runs every gate, saves raw logs to evidence/logs/<run-id>/ and writes a
# machine-readable summary. No AWS API calls are made (providers are mocked).
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TF="$ROOT/terraform"
RUN_ID="$(date -u +%Y%m%dT%H%M%SZ)"
LOGS="$ROOT/evidence/logs/$RUN_ID"
mkdir -p "$LOGS"
TOFU="${TOFU:-tofu}"
SUMMARY="$LOGS/summary.tsv"
printf "gate\texit_code\tlog\n" > "$SUMMARY"

gate() { # name, command...
  local name="$1"; shift
  local log="$LOGS/$name.log"
  {
    echo "# gate: $name"
    echo "# started: $(date -u +%FT%TZ)"
    echo "# cmd: $*"
    echo
  } > "$log"
  bash -c "$*" >> "$log" 2>&1
  local rc=$?
  echo -e "\n# exit_code: $rc\n# finished: $(date -u +%FT%TZ)" >> "$log"
  printf "%s\t%s\t%s\n" "$name" "$rc" "$name.log" >> "$SUMMARY"
  printf "%-28s %s\n" "$name" "$([ $rc -eq 0 ] && echo PASS || echo "FAIL ($rc)")"
}

{
  echo "run_id: $RUN_ID"
  echo "host: $(uname -srm)"
  echo "tofu: $($TOFU version | head -1)"
  echo "tflint: $(tflint --version | head -1)"
  echo "checkov: $(checkov --version 2>/dev/null)"
  echo "aws_provider: $(cd "$TF/envs/prod" && $TOFU version | grep -i aws || true)"
  echo "git_commit: $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo uncommitted)"
} > "$LOGS/environment.txt"

gate 01-fmt-check        "cd '$TF' && $TOFU fmt -check -recursive -diff"
gate 02-init             "cd '$TF/envs/prod' && $TOFU init -backend=false -input=false -no-color"
gate 03-validate         "cd '$TF/envs/prod' && $TOFU validate -no-color"
gate 04-tflint-root      "cd '$TF' && tflint --chdir=envs/prod --config='$TF/.tflint.hcl' -f compact"
gate 05-tflint-modules   "cd '$TF' && rc=0; for m in modules/*; do echo \"## \$m\"; tflint --chdir=\$m --config='$TF/.tflint.hcl' -f compact || rc=1; done; exit \$rc"
gate 06-test-landing-zone "cd '$TF/envs/prod' && $TOFU test -no-color -verbose"
gate 07-test-log-archive "cd '$TF/modules/log-archive' && $TOFU init -backend=false -no-color >/dev/null && $TOFU test -no-color"
gate 08-test-org-gov     "cd '$TF/modules/org-governance' && $TOFU init -backend=false -no-color >/dev/null && $TOFU test -no-color"
gate 09-checkov          "cd '$TF' && checkov -d . --framework terraform --compact --skip-download -o cli -o json --output-file-path '$LOGS/checkov' "
gate 10-actionlint       "cd '$ROOT' && actionlint -color=false .github/workflows/*.yml"

# Keep checkov machine output next to the logs
FAILS=$(awk -F'\t' 'NR>1 && $2!=0' "$SUMMARY" | wc -l)
echo
echo "run_id=$RUN_ID  failed_gates=$FAILS  logs=$LOGS"
ln -sfn "$RUN_ID" "$ROOT/evidence/logs/latest"
exit "$FAILS"
