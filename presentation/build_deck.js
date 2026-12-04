const pptxgen = require("pptxgenjs");
const React = require("react"); const RDS = require("react-dom/server"); const sharp = require("sharp");
const { FaUserShield, FaLock, FaRadar, FaNetworkWired, FaCheckCircle, FaExclamationTriangle } = require("react-icons/fa");
const { MdRadar } = require("react-icons/md");
const { applyTheme } = require(process.env.SKILL + "/scripts/apply_theme.js");

const THEME = { name: "Northstar", headFontFace: "Cambria", bodyFontFace: "Calibri",
  colors: { dk1: "0B1F33", lt1: "FFFFFF", dk2: "123A5A", lt2: "EEF3F7", accent1: "0E7C86", accent2: "F2A541",
            accent3: "5B8DB8", accent4: "C8553D", accent5: "7A9E7E", accent6: "8C99A6", hlink: "0E7C86", folHlink: "5B8DB8" } };
async function icon(Comp, color) {
  const svg = RDS.renderToStaticMarkup(React.createElement(Comp, { color: "#" + color, size: 256 }));
  const buf = await sharp(Buffer.from(svg)).png().toBuffer(); return "image/png;base64," + buf.toString("base64");
}
(async () => {
  const pres = new pptxgen(); pres.layout = "LAYOUT_WIDE"; pres.title = "Northstar DFS - Zero-Trust AWS Landing Zone";
  pres.theme = { headFontFace: THEME.headFontFace, bodyFontFace: THEME.bodyFontFace };
  const C = pres.SchemeColor;
  const foot = { text: { text: "Northstar Digital Financial Services is a fictional company - portfolio project", options: { x: 0.6, y: 7.05, w: 9, h: 0.3, fontSize: 10, color: C.text2 } } };
  pres.defineSlideMaster({ title: "TITLE_DARK", background: { color: THEME.colors.dk1 }, objects: [],
    slideNumber: { x: 12.4, y: 7.0, fontSize: 10, color: "8C99A6" } });
  pres.defineSlideMaster({ title: "CONTENT", background: { color: "FFFFFF" },
    objects: [foot, { placeholder: { options: { name: "title", type: "title", x: 0.6, y: 0.4, w: 12.1, h: 0.9, fontSize: 32, bold: true, color: C.text1, fontFace: THEME.headFontFace, valign: "top", align: "left", margin: 0 }, text: "" } }],
    slideNumber: { x: 12.4, y: 7.0, fontSize: 10, color: "8C99A6" } });

  const card = (s, x, y, w, h, name) => s.addShape(pres.shapes.ROUNDED_RECTANGLE, { x, y, w, h, rectRadius: 0.12, fill: { color: C.background2 }, line: { color: C.background2 }, objectName: name });
  const T = (s, text, o) => s.addText(text, Object.assign({ isTextBox: true, margin: 0, color: C.text1, fontSize: 15, valign: "top" }, o));

  // 1 Title
  pres.addSection({ title: "Opening" });
  let s = pres.addSlide({ masterName: "TITLE_DARK", sectionTitle: "Opening" });
  T(s, "Zero-Trust AWS Landing Zone", { x: 0.8, y: 2.1, w: 11.5, h: 1.1, fontSize: 44, bold: true, color: C.background1, fontFace: THEME.headFontFace });
  T(s, "Executive briefing for Northstar Digital Financial Services · Frankfurt (eu-central-1)", { x: 0.8, y: 3.3, w: 11.5, h: 0.5, fontSize: 20, color: C.accent2 });
  T(s, "Controls you can prove to BaFin and DORA auditors, enforced before a change reaches AWS", { x: 0.8, y: 4.1, w: 11, h: 0.5, fontSize: 16, color: "CADCEB" });
  T(s, "Fictional company · portfolio project · Terraform/OpenTofu, tested with mocked providers, not yet deployed", { x: 0.8, y: 6.6, w: 11.5, h: 0.4, fontSize: 11, color: "8C99A6" });
  s.addNotes("Open with the customer's own words from discovery: the lost tender came down to evidence, not features.");

  // 2 Situation stats
  pres.addSection({ title: "Situation" });
  s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Situation" });
  s.addText("Three pressures make this a now-decision", { placeholder: "title" });
  const stats = [["14", "months until the colocation exit"], ["Jan 2025", "DORA applies directly; ZAIT repealed"], ["≈ €250k", "cost of the last audit finding (customer estimate)"]];
  stats.forEach(([n, l], i) => { const x = 0.6 + i * 4.1; card(s, x, 1.8, 3.8, 3.2, "stat" + i);
    T(s, n, { x: x + 0.35, y: 2.2, w: 3.2, h: 1.2, fontSize: 48, bold: true, color: C.accent1, fontFace: THEME.headFontFace });
    T(s, l, { x: x + 0.35, y: 3.6, w: 3.1, h: 1.1, fontSize: 16, color: C.text2 }); });
  T(s, "Board mandate: cloud-first on AWS after an enterprise customer asked for evidence of a modern zero-trust control set.", { x: 0.6, y: 5.5, w: 12, h: 0.8, fontSize: 16, italic: true, color: C.text2 });
  s.addNotes("Stats come from the fictional discovery in docs/customer-scenario.md. The DORA date is verified (Bundesbank).");

  // 3 Pillars
  pres.addSection({ title: "Solution" });
  s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Solution" });
  s.addText("Four controls even an admin cannot switch off", { placeholder: "title" });
  const pillars = [[FaUserShield, "Identity", "Entra ID → Identity Center. Sessions 1–8 h, no IAM users in workloads, alerted break-glass"],
    [FaLock, "Evidence", "Org CloudTrail into a WORM vault: Object Lock COMPLIANCE 365 days, KMS, TLS-only"],
    [MdRadar, "Detection", "GuardDuty + Security Hub (FSBP, CIS 3.0) auto-enabled for every account; High/Critical alerts"],
    [FaNetworkWired, "Inspection", "All egress and east-west traffic through Network Firewall: domain allowlist, default drop"]];
  for (let i = 0; i < 4; i++) { const [I, h, d] = pillars[i]; const x = 0.6 + i * 3.1; card(s, x, 1.7, 2.85, 3.9, "pillar" + i);
    s.addShape(pres.shapes.OVAL, { x: x + 0.3, y: 2.0, w: 0.9, h: 0.9, fill: { color: C.accent1 }, line: { color: C.accent1 }, objectName: "icobg" + i });
    s.addImage({ data: await icon(I, "FFFFFF"), x: x + 0.5, y: 2.2, w: 0.5, h: 0.5, altText: h + " icon" });
    T(s, h, { x: x + 0.3, y: 3.15, w: 2.3, h: 0.5, fontSize: 20, bold: true });
    T(s, d, { x: x + 0.3, y: 3.75, w: 2.35, h: 2.4, fontSize: 14, color: C.text2 }); }
  s.addNotes("Each pillar maps to a module and a test. Service control policies set the ceiling that even account admins cannot exceed.");

  // 4 Proof
  pres.addSection({ title: "Proof" });
  s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Proof" });
  s.addText("We tried to break it: 5 of 5 mistakes blocked in CI", { placeholder: "title" });
  const rows = [["Injected misconfiguration", "Blocked by"], ["Log retention shortened to 30 days", "Control test"], ["Network auto-accepts any attachment", "Control test"],
    ["Log bucket public access re-enabled", "Control test"], ["US region added to residency guardrail", "Input validation"], ["Firewall default switched to allow", "Control test"]];
  s.addTable(rows.map((r, i) => r.map(t => ({ text: t, options: { bold: i === 0, color: i === 0 ? "FFFFFF" : THEME.colors.dk1, fill: { color: i === 0 ? THEME.colors.dk2 : (i % 2 ? "FFFFFF" : THEME.colors.lt2) }, fontSize: 14 } }))),
    { x: 0.6, y: 1.7, w: 7.6, colW: [5.2, 2.4], rowH: 0.55, border: { type: "solid", color: "D5DEE6", pt: 0.75 } });
  card(s, 8.7, 1.7, 4.0, 1.9, "pocstat"); T(s, "5 / 5", { x: 9.0, y: 1.9, w: 3.5, h: 0.9, fontSize: 48, bold: true, color: C.accent1, fontFace: THEME.headFontFace });
  T(s, "misconfigurations stopped before reaching AWS", { x: 9.0, y: 2.85, w: 3.5, h: 0.6, fontSize: 14, color: C.text2 });
  card(s, 8.7, 3.9, 4.0, 1.9, "ckstat"); T(s, "0 failed", { x: 9.0, y: 4.1, w: 3.5, h: 0.9, fontSize: 40, bold: true, color: C.accent1, fontFace: THEME.headFontFace });
  T(s, "Checkov checks; 25 documented exceptions; 10/10 pipeline gates pass", { x: 9.0, y: 5.0, w: 3.5, h: 0.7, fontSize: 14, color: C.text2 });
  s.addNotes("Run poc/guardrail-poc.sh live here. Evidence: evidence/poc/latest/RESULTS.md.");

  // 5 Cost
  pres.addSection({ title: "Commercials" });
  s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Commercials" });
  s.addText("About $1.1k a month: half of it is the firewall", { placeholder: "title" });
  s.addChart(pres.charts.BAR, [{ name: "USD / month", labels: ["Firewall endpoints (2 AZ)", "Detection (GuardDuty, Security Hub, Config)", "Logging & keys", "Transit Gateway", "Firewall data + IPs"], values: [576.7, 248.0, 141.9, 107.6, 39.8] }],
    { x: 0.6, y: 1.6, w: 7.8, h: 4.9, barDir: "bar", chartColors: [THEME.colors.accent1], showValue: true, dataLabelPosition: "outEnd", dataLabelFormatCode: "$#,##0",
      dataLabelColor: THEME.colors.dk1, dataLabelFontSize: 12, dataLabelFontFace: "+mn-lt", catAxisLabelFontFace: "+mn-lt", valAxisLabelFontFace: "+mn-lt",
      catAxisLabelColor: THEME.colors.dk2, catAxisLabelFontSize: 12, valAxisHidden: true, valGridLine: { style: "none" }, catGridLine: { style: "none" }, showLegend: false, catAxisOrientation: "maxMin",
      showTitle: true, title: "Baseline monthly run cost, USD (estimate)", titleFontSize: 14, titleColor: THEME.colors.dk1, titleFontFace: "+mn-lt" });
  card(s, 8.8, 1.7, 3.9, 2.0, "c1"); T(s, "$1,114", { x: 9.1, y: 1.9, w: 3.4, h: 0.9, fontSize: 40, bold: true, color: C.accent1, fontFace: THEME.headFontFace });
  T(s, "per month, 2 AZ baseline; 3 AZ adds $292", { x: 9.1, y: 2.8, w: 3.4, h: 0.7, fontSize: 14, color: C.text2 });
  card(s, 8.8, 4.0, 3.9, 1.6, "c2"); T(s, "One avoided finding (≈ €250k) covers ~19 years of the entire $1.1k/month baseline", { x: 9.1, y: 4.25, w: 3.4, h: 1.2, fontSize: 16, color: C.text1 });
  T(s, "Estimate: some rates assumed, see docs/cost-analysis.md. Confirm in the AWS Pricing Calculator before quoting.", { x: 0.6, y: 6.55, w: 8, h: 0.4, fontSize: 10, color: C.text2 });
  s.addNotes("NAT charges are waived when chained behind Network Firewall. Detection cost grows with accounts and events, not traffic.");

  // 6 Status & risks
  pres.addSection({ title: "Status" });
  s = pres.addSlide({ masterName: "CONTENT", sectionTitle: "Status" });
  s.addText("What is proven, and what is not yet", { placeholder: "title" });
  const ok = ["7 Terraform modules; 15 control tests pass", "Static analysis clean; independent review: 9 of 9 findings fixed", "Guardrail PoC 5/5; cost model; threat model; DORA mapping"];
  const gap = ["Not deployed to AWS: tests use mocked providers", "CI workflow linted, never run on GitHub", "Open risks: exfiltration via allowed AWS domains; unpinned CI actions"];
  card(s, 0.6, 1.7, 5.9, 3.6, "okcard"); card(s, 6.8, 1.7, 5.9, 3.6, "gapcard");
  s.addImage({ data: await icon(FaCheckCircle, THEME.colors.accent5), x: 0.9, y: 2.0, w: 0.5, h: 0.5, altText: "proven" });
  s.addImage({ data: await icon(FaExclamationTriangle, THEME.colors.accent4), x: 7.1, y: 2.0, w: 0.5, h: 0.5, altText: "not yet proven" });
  T(s, "Tested", { x: 1.55, y: 2.03, w: 4, h: 0.5, fontSize: 20, bold: true }); T(s, "Not yet proven", { x: 7.75, y: 2.03, w: 4, h: 0.5, fontSize: 20, bold: true });
  T(s, ok.map((t, i) => ({ text: t, options: { bullet: true, breakLine: i < ok.length - 1, paraSpaceAfter: 10 } })), { x: 0.9, y: 2.8, w: 5.3, h: 3.3, fontSize: 16 });
  T(s, gap.map((t, i) => ({ text: t, options: { bullet: true, breakLine: i < gap.length - 1, paraSpaceAfter: 10 } })), { x: 7.1, y: 2.8, w: 5.3, h: 3.3, fontSize: 16 });
  s.addNotes("Being explicit about verification status builds trust with a CISO. See EVIDENCE.md.");

  // 7 Next step
  pres.addSection({ title: "Next step" });
  s = pres.addSlide({ masterName: "TITLE_DARK", sectionTitle: "Next step" });
  T(s, "Proposed next step: a 2-week proof of value", { x: 0.8, y: 1.2, w: 11.5, h: 0.9, fontSize: 36, bold: true, color: C.background1, fontFace: THEME.headFontFace });
  const steps = [["Week 1", "Deploy guardrails, log vault and detection into a Northstar sandbox organization"], ["Week 2", "Live tests: attempt StopLogging, delete logs, egress to an unapproved domain. Capture AWS evidence"], ["Decision", "Go/no-go for the production landing zone, with a validated cost baseline"]];
  steps.forEach(([h, d], i) => { const y = 2.5 + i * 1.3;
    s.addShape(pres.shapes.OVAL, { x: 0.8, y, w: 0.8, h: 0.8, fill: { color: THEME.colors.accent2 }, line: { color: THEME.colors.accent2 }, objectName: "step" + i });
    T(s, String(i + 1), { x: 0.8, y: y + 0.12, w: 0.8, h: 0.55, fontSize: 22, bold: true, align: "center", color: C.text1 });
    T(s, h, { x: 1.9, y: y + 0.02, w: 2, h: 0.5, fontSize: 20, bold: true, color: C.accent2 });
    T(s, d, { x: 3.9, y: y + 0.02, w: 8.6, h: 0.9, fontSize: 16, color: "E6EDF3" }); });
  T(s, "Ask: who on your side owns the sandbox account and the success criteria?", { x: 0.8, y: 6.4, w: 11.5, h: 0.5, fontSize: 16, italic: true, color: "CADCEB" });

  await pres.writeFile({ fileName: "northstar-executive-briefing.pptx" });
  await applyTheme("northstar-executive-briefing.pptx", THEME);
  console.log("written");
})();
