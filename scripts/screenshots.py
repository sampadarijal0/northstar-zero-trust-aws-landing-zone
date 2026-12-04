"""Render real evidence logs into terminal-style PNG screenshots (Playwright).
These are screenshots of LOCAL tool output, not of the AWS console."""
import html, pathlib, re, sys
from playwright.sync_api import sync_playwright

ROOT = pathlib.Path(__file__).resolve().parents[1]
latest = (ROOT / "evidence/logs/latest").resolve()
poc = (ROOT / "evidence/poc/latest").resolve()

def strip(s): return re.sub(r"\x1b\[[0-9;]*m", "", s)

def tail(p, n):
    return "\n".join(strip(p.read_text()).splitlines()[-n:])

shots = {
  "01-validation-gates": ("scripts/validate.sh: gate summary (" + latest.name + ")",
      "\n".join(f"{l.split(chr(9))[0]:<26} {'PASS' if l.split(chr(9))[1]=='0' else 'FAIL'}" for l in (latest/"summary.tsv").read_text().splitlines()[1:])),
  "02-tofu-test": ("tofu test: security-control suite", "\n".join(l for l in strip((latest/"06-test-landing-zone.log").read_text()).splitlines() if re.search(r'run "|Success|Failure', l))),
  "03-checkov": ("checkov: terraform scan", "\n".join(l for l in strip((latest/"09-checkov.log").read_text()).splitlines() if "checks:" in l)),
  "04-guardrail-poc": ("poc/guardrail-poc.sh: 5 injected misconfigurations (" + poc.name + ")", strip((poc/"RESULTS.md").read_text())),
}
CSS = "body{margin:0;background:#0f1419}.t{font:16px/1.5 'DejaVu Sans Mono',monospace;color:#d6deeb;padding:24px 28px;white-space:pre}.h{color:#7fdbca;font-weight:bold;margin-bottom:10px}.bar{background:#1d2430;padding:8px 14px;color:#8a94a6;font:13px sans-serif}"
with sync_playwright() as p:
    b = p.chromium.launch(); pg = b.new_page(viewport={"width": 1200, "height": 400}, device_scale_factor=2)
    for name, (title, body) in shots.items():
        body = html.escape(body).replace("PASS", "<span style='color:#addb67'>PASS</span>").replace("FAIL", "<span style='color:#ef5350'>FAIL</span>").replace("pass", "<span style='color:#addb67'>pass</span>")
        pg.set_content(f"<html><style>{CSS}</style><body><div class='bar'>northstar-landing-zone - local evidence (not AWS console)</div><div class='t'><div class='h'>$ {html.escape(title)}</div>{body}</div></body></html>")
        pg.screenshot(path=str(ROOT / "screenshots" / f"{name}.png"), full_page=True)
    b.close()
print("ok")
