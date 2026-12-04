#!/usr/bin/env bash
# PROOF OF CONCEPT - "shift-left guardrails"
# Injects 5 realistic misconfigurations (one at a time) into a throw-away copy
# of the Terraform and shows which pipeline gate blocks each one.
# Expected result: EVERY injected misconfiguration is blocked (exit != 0).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TS="$(date -u +%Y%m%dT%H%M%SZ)"; OUT="$ROOT/evidence/poc/$TS"; mkdir -p "$OUT"
TOFU=${TOFU:-tofu}

declare -A DESC FILE FIND REPL GATE
DESC[1]="Engineer shortens WORM log retention to 30 days";            FILE[1]="envs/prod/variables.tf";                  FIND[1]='default     = 365';                         REPL[1]='default     = 30';                          GATE[1]="test"
DESC[2]="Network team turns on TGW auto-accept (any attachment joins)"; FILE[2]="modules/network-inspection/main.tf";     FIND[2]='auto_accept_shared_attachments = "disable"'; REPL[2]='auto_accept_shared_attachments = "enable"'; GATE[2]="checkov"
DESC[3]="Someone disables log-bucket public access block";             FILE[3]="modules/log-archive/main.tf";              FIND[3]='  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_ownership_controls" "logs"'; REPL[3]='  block_public_policy     = false
  ignore_public_acls      = true
  restrict_public_buckets = false
}

resource "aws_s3_bucket_ownership_controls" "logs"'; GATE[3]="checkov"
DESC[4]="Region guardrail widened to us-east-1 (data residency breach)"; FILE[4]="envs/prod/variables.tf";               FIND[4]='default     = ["eu-central-1", "eu-central-2"]'; REPL[4]='default     = ["eu-central-1", "us-east-1"]'; GATE[4]="validate"
DESC[5]="Firewall default changed from DROP to PASS";                  FILE[5]="modules/network-inspection/main.tf";     FIND[5]='["aws:drop_established", "aws:alert_established"]'; REPL[5]='["aws:pass"]'; GATE[5]="test"

printf "| # | Injected misconfiguration | Blocked? | Blocking gate | Evidence |\n|---|---|---|---|---|\n" > "$OUT/RESULTS.md"
BLOCKED=0
for i in 1 2 3 4 5; do
  W=$(mktemp -d); cp -r "$ROOT/terraform" "$W/"; T="$W/terraform"
  python3 - "$T/${FILE[$i]}" "${FIND[$i]}" "${REPL[$i]}" <<'PY' || { echo "patch $i did not apply"; exit 2; }
import sys; p,f,r=sys.argv[1:]; s=open(p).read()
assert f in s, "pattern not found"; open(p,"w").write(s.replace(f,r,1))
PY
  LOG="$OUT/case-$i.log"; WHO="none"
  ( cd "$T/envs/prod" && rm -rf .terraform && $TOFU init -backend=false -input=false -no-color >/dev/null 2>&1 ) 
  if ! (cd "$T/envs/prod" && $TOFU validate -no-color) >> "$LOG" 2>&1; then WHO="tofu validate"
  elif ! (cd "$T/envs/prod" && $TOFU test -no-color) >> "$LOG" 2>&1; then WHO="tofu test (security-control assertions)"
  elif ! (cd "$T" && checkov -d . --framework terraform --compact --quiet --skip-download) >> "$LOG" 2>&1; then WHO="checkov"
  fi
  # Variable-default changes are caught at plan time by validation blocks; tofu test runs a plan.
  if [ "$WHO" = "none" ]; then R="**NO - GAP**"; else R="yes"; BLOCKED=$((BLOCKED+1)); fi
  printf "| %s | %s | %s | %s | case-%s.log |\n" "$i" "${DESC[$i]}" "$R" "$WHO" "$i" >> "$OUT/RESULTS.md"
  echo "case $i: ${DESC[$i]} -> blocked by: $WHO"
  rm -rf "$W"
done
echo "blocked=$BLOCKED/5" | tee -a "$OUT/RESULTS.md"
ln -sfn "$TS" "$ROOT/evidence/poc/latest"
[ $BLOCKED -eq 5 ]
