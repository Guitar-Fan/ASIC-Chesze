#!/usr/bin/env python3
"""Export completed LibreLane results without committing temporary run directories."""
import json
import shutil
from pathlib import Path

root = Path(__file__).resolve().parents[1]
runs = sorted((root / "src/runs").glob("*/final/metrics.json"))
if not runs:
    raise SystemExit("No completed physical run found")
final = runs[-1].parent
out = root / "artifacts"
out.mkdir(exist_ok=True)
name = "tt_um_guitarfan_robot_monitor"
for folder, suffix in [("gds", "gds"), ("lef", "lef"), ("def", "def"), ("nl", "nl.v"), ("pnl", "pnl.v"), ("sdc", "sdc")]:
    shutil.copy2(final / folder / f"{name}.{suffix}", out / f"{name}.{suffix}")
shutil.copy2(final / "render" / f"{name}.png", out / "layout.png")
shutil.copy2(final / "metrics.json", out / "metrics.json")
shutil.copy2(final / "metrics.csv", out / "metrics.csv")
shutil.copy2(final.parent / "resolved.json", out / "resolved.json")
shutil.copy2(root / "src/config.json", out / "config.json")
for report in final.parent.glob("*-misc-reportmanufacturability/manufacturability.rpt"):
    shutil.copy2(report, out / "manufacturability.rpt")
metrics = json.loads((final / "metrics.json").read_text())
keys = ["design__die__area", "design__instance__area__stdcell", "design__instance__count__stdcell", "magic__drc_error__count", "route__drc_errors", "design__lvs_error__count", "route__antenna_violation__count", "design__max_cap_violation__count", "design__max_fanout_violation__count", "design__max_slew_violation__count", "timing__setup_vio__count", "timing__hold_vio__count", "timing__setup__ws", "timing__hold__ws"]
summary = {"run": str(final.parent.relative_to(root)), "clock_hz": 10000000, "pdk": "gf180mcuD", "metrics": {k: metrics.get(k) for k in keys}, "limitations": ["KLayout DRC skipped: GF180 runset unavailable; Magic DRC ran", "Not Tiny Tapeout precheck/signoff", "FPGA hardware demonstration and logic-analyzer capture still required"]}
for k in ("design__max_cap_violation__count", "design__max_fanout_violation__count", "design__max_slew_violation__count"):
    if metrics.get(k, 0):
        summary["limitations"].append(f"Unresolved {k}: {metrics[k]}")
(out / "summary.json").write_text(json.dumps(summary, indent=2, allow_nan=False) + chr(10))
print(json.dumps(summary, indent=2))
