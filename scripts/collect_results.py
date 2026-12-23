#!/usr/bin/env python3
# I collect the metrics from the reports saved for each UART run.

import csv
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SWEEP = ROOT / "results" / "sweep"

MAIN_RUNS = [
    (f"p{p}_u{u}", "main", p, u,
     SWEEP / f"p{p}_u{u}" / "attempt_2")
    for p in (100, 10, 4, 3)
    for u in (30, 45, 60)
]

EXTRA_RUNS = [
    ("heldout_p2p5_u50", "held-out", 2.5, 50,
     SWEEP / "heldout_p2p5_u50"),
    ("p2.5_u45", "supplemental", 2.5, 45,
     SWEEP / "p2.5_u45" / "attempt_2"),
    ("p2_u45", "supplemental", 2, 45,
     SWEEP / "p2_u45" / "attempt_1"),
]

FIELDS = [
    "run_id", "role", "period_ns", "target_util_pct",
    "synth_cells", "synth_area_um2",
    "final_area_um2", "final_util_pct",
    "setup_slack_ns", "setup_tns_ns", "hold_slack_ns",
    "power_mW", "wirelength_um", "via_count", "drc_count",
    "runtime_s", "timing_stage", "critical_startpoint",
    "critical_endpoint", "result",
]


def read_text(path):
    return path.read_text(errors="replace") if path.exists() else ""


def number(pattern, text, cast=float):
    matches = re.findall(pattern, text, flags=re.I)
    return cast(matches[-1]) if matches else None


def collect_status():
    records = {}
    path = SWEEP / "run_status.csv"

    if path.exists():
        with path.open(newline="") as f:
            for row in csv.DictReader(f):
                records.setdefault(row["run_id"], []).append(row)

    return records


def get_runtime(run_id, status_records):
    rows = status_records.get(run_id, [])

    # I prefer the successful GDS attempt when a run has multiple attempts.
    successful = [
        row for row in rows if row.get("gds_exit_code") == "0"
    ]
    chosen = successful[-1] if successful else (rows[-1] if rows else None)

    if chosen and chosen.get("wall_seconds", "").isdigit():
        return int(chosen["wall_seconds"])

    # I also read the separate held-out run log when available.
    log = read_text(ROOT / "logs" / "sweep" / f"{run_id}.log")
    return number(r"Runtime:\s*(\d+)s", log, int)


def collect_run(run_id, role, period, util, run_dir, status_records):
    reports = run_dir / "orfs_reports"
    logs = run_dir / "orfs_logs"

    final_report = reports / "6_finish.rpt"
    grt_report = reports / "5_global_route.rpt"

    if final_report.exists():
        timing_file = final_report
        timing_stage = "6_finish"
    elif grt_report.exists():
        timing_file = grt_report
        timing_stage = "5_global_route"
    else:
        timing_file = None
        timing_stage = "unavailable"

    timing = read_text(timing_file) if timing_file else ""
    final_log = read_text(logs / "6_report.log")
    route_log = read_text(logs / "5_2_route.log")
    synth_json = logs / "1_synth.json"

    synth_cells = None
    synth_area = None
    if synth_json.exists():
        data = json.loads(synth_json.read_text())
        synth_cells = data.get("synth__design__instance__count")
        synth_area = data.get("synth__design__instance__area")

    setup = number(r"worst slack max\s+([-+]?\d+(?:\.\d+)?)", timing)
    setup_tns = number(r"tns max\s+([-+]?\d+(?:\.\d+)?)", timing)

    # I read the minimum register-to-register path for hold slack.
    hold = None
    hold_start = timing.find("report_checks -path_delay min reg to reg")
    if hold_start >= 0:
        hold_section = timing[hold_start:hold_start + 6000]
        hold = number(
            r"([-+]?\d+(?:\.\d+)?)\s+slack\s+\((?:MET|VIOLATED)\)",
            hold_section
        )

    # I record the first worst setup path shown by the timing report.
    startpoint = None
    endpoint = None
    max_start = timing.find("report_checks -path_delay max\n")
    if max_start >= 0:
        max_section = timing[max_start:max_start + 5000]
        m = re.search(
            r"Startpoint:\s*(.+?)\n.*?Endpoint:\s*(.+?)\n",
            max_section,
            flags=re.S
        )
        if m:
            startpoint = m.group(1).strip()
            endpoint = m.group(2).strip()

    # I use the final area and power report, not intermediate-stage values.
    areas = re.findall(
        r"Design area\s+([\d.]+)\s+um\^2\s+([\d.]+)% utilization",
        final_log
    )
    final_area = float(areas[-1][0]) if areas else None
    final_util = float(areas[-1][1]) if areas else None

    power_values = re.findall(
        r"Total power\s*:\s*([\d.eE+-]+)\s*W",
        final_log
    )
    power_mw = float(power_values[0]) * 1000 if power_values else None

    # I only call DRC a final result when the finish report exists.
    drc = None
    wirelength = None
    vias = None
    if final_report.exists():
        drc = number(r"Number of violations =\s*(\d+)", route_log, int)
        wirelength = number(r"Total wire length =\s*([\d.]+)\s*um", route_log)
        vias = number(r"Total number of vias =\s*(\d+)", route_log, int)

    if setup is not None and setup < 0:
        result = "SETUP_FAIL"
    elif final_report.exists() and setup is not None and hold is not None and drc == 0:
        result = "PASS"
    else:
        result = "PARTIAL_OR_INCOMPLETE"

    return {
        "run_id": run_id,
        "role": role,
        "period_ns": period,
        "target_util_pct": util,
        "synth_cells": synth_cells,
        "synth_area_um2": synth_area,
        "final_area_um2": final_area,
        "final_util_pct": final_util,
        "setup_slack_ns": setup,
        "setup_tns_ns": setup_tns,
        "hold_slack_ns": hold,
        "power_mW": power_mw,
        "wirelength_um": wirelength,
        "via_count": vias,
        "drc_count": drc,
        "runtime_s": get_runtime(run_id, status_records),
        "timing_stage": timing_stage,
        "critical_startpoint": startpoint,
        "critical_endpoint": endpoint,
        "result": result,
    }


def main():
    status_records = collect_status()
    runs = MAIN_RUNS + EXTRA_RUNS

    rows = [
        collect_run(*run, status_records)
        for run in runs
    ]

    csv_path = SWEEP / "summary.csv"
    md_path = SWEEP / "summary.md"

    with csv_path.open("w", newline="") as f:
        writer = csv.DictWriter(f, fieldnames=FIELDS)
        writer.writeheader()
        writer.writerows(rows)

    headers = [
        "Run", "Role", "Period", "Target util.", "Synth cells",
        "Synth area", "Final area", "Final util.", "Setup WNS",
        "Setup TNS", "Hold slack", "Power", "Wirelength",
        "Vias", "DRC", "Runtime", "Result"
    ]
    keys = [
        "run_id", "role", "period_ns", "target_util_pct",
        "synth_cells", "synth_area_um2", "final_area_um2",
        "final_util_pct", "setup_slack_ns", "setup_tns_ns",
        "hold_slack_ns", "power_mW", "wirelength_um",
        "via_count", "drc_count", "runtime_s", "result"
    ]

    def show(value):
        if value is None:
            return "—"
        if isinstance(value, float):
            return f"{value:.3f}".rstrip("0").rstrip(".")
        return str(value)

    with md_path.open("w") as f:
        f.write("# UART Physical Design Sweep Results\n\n")
        f.write("| " + " | ".join(headers) + " |\n")
        f.write("|" + "|".join(["---"] * len(headers)) + "|\n")
        for row in rows:
            f.write(
                "| " + " | ".join(show(row[k]) for k in keys) + " |\n"
            )

    paths_path = SWEEP / "critical_paths.md"
    with paths_path.open("w") as f:
        f.write("# UART Critical Paths\n\n")
        f.write("| Run | Timing stage | Startpoint | Endpoint | Result |\n")
        f.write("|---|---|---|---|---|\n")
        for row in rows:
            f.write(
                "| " + " | ".join(show(row[k]) for k in [
                    "run_id", "timing_stage", "critical_startpoint",
                    "critical_endpoint", "result"
                ]) + " |\n"
            )

    print(f"Created: {csv_path.relative_to(ROOT)}")
    print(f"Created: {md_path.relative_to(ROOT)}")
    print(f"Created: {paths_path.relative_to(ROOT)}")
    print(f"Collected {len(rows)} runs.")


if __name__ == "__main__":
    main()
