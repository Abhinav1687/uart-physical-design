#!/usr/bin/env bash

set -uo pipefail

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ORFS_ROOT="${ORFS_ROOT:-$HOME/projects/OpenROAD-flow-scripts}"
FLOW_DIR="$ORFS_ROOT/flow"

# I use the same Python and EDA tools that worked for my Week 1 run.
if [[ -f "$ORFS_ROOT/.venv/bin/activate" ]]; then
    source "$ORFS_ROOT/.venv/bin/activate"
fi

YOSYS_EXE="$HOME/Crucible/tools/yosys/0.63.0/tool_bin/yosys"
OPENROAD_EXE="$HOME/Crucible/tools/openroad/26Q3-771-g7cfb2105c9/tool_bin/openroad"

if [[ ! -x "$YOSYS_EXE" ]]; then
    YOSYS_EXE="$(command -v yosys || true)"
fi

if [[ ! -x "$OPENROAD_EXE" ]]; then
    OPENROAD_EXE="$(command -v openroad || true)"
fi

if [[ -z "$YOSYS_EXE" || ! -x "$YOSYS_EXE" ]]; then
    echo "ERROR: Yosys not found. Activate the Crucible tool environment." >&2
    exit 1
fi

if [[ -z "$OPENROAD_EXE" || ! -x "$OPENROAD_EXE" ]]; then
    echo "ERROR: OpenROAD not found. Activate the Crucible tool environment." >&2
    exit 1
fi

export YOSYS_EXE OPENROAD_EXE
export PATH="$(dirname "$YOSYS_EXE"):$(dirname "$OPENROAD_EXE"):$PATH"

echo "Using Yosys: $YOSYS_EXE"
"$YOSYS_EXE" -V
echo "Using OpenROAD: $OPENROAD_EXE"
"$OPENROAD_EXE" -version

SWEEP_DIR="$PROJECT_ROOT/results/sweep"
SDC_DIR="$SWEEP_DIR/sdc"
LOG_DIR="$PROJECT_ROOT/logs/sweep"
STATUS_CSV="$SWEEP_DIR/run_status.csv"

if [[ ! -d "$FLOW_DIR" ]]; then
    echo "ERROR: ORFS flow directory not found: $FLOW_DIR" >&2
    exit 1
fi

if [[ ! -f "$PROJECT_ROOT/flow/config.mk" ||
      ! -f "$PROJECT_ROOT/flow/uart.sdc" ]]; then
    echo "ERROR: Project configuration or SDC file is missing." >&2
    exit 1
fi

mkdir -p "$SDC_DIR" "$LOG_DIR"

if [[ ! -f "$STATUS_CSV" ]]; then
    echo "run_id,period_ns,target_util_pct,make_exit_code,gds_exit_code,wall_seconds,final_odb,final_gds" > "$STATUS_CSV"
fi

periods=(100 10 4 3)
utils=(30 45 60)

for period in "${periods[@]}"; do
    for util in "${utils[@]}"; do

        run_id="p${period}_u${util}"

        # I can run just one combination while testing the setup.
        if [[ -n "${ONLY_RUN:-}" && "$run_id" != "$ONLY_RUN" ]]; then
            continue
        fi

        # Skip only runs that actually produced both final files.
        completed=$(awk -F, -v id="$run_id"             '$1==id && $7=="yes" && $8=="yes" {ok=1} END {print ok+0}'             "$STATUS_CSV")

        if [[ "$completed" == "1" ]]; then
            echo "Already completed; skipping $run_id"
            continue
        fi

        sdc_file="$SDC_DIR/${run_id}.sdc"
        # Keep each attempt separate so I don't lose earlier failure logs.
        attempt=$(awk -F, -v id="$run_id"             '$1==id {n++} END {print n+1}' "$STATUS_CSV")

        run_log="$LOG_DIR/${run_id}_attempt${attempt}.log"
        output_dir="$SWEEP_DIR/$run_id/attempt_${attempt}"

        result_dir="$FLOW_DIR/results/sky130hd/uart/$run_id"
        orfs_log_dir="$FLOW_DIR/logs/sky130hd/uart/$run_id"
        report_dir="$FLOW_DIR/reports/sky130hd/uart/$run_id"

        mkdir -p "$output_dir"

        # Create a period-specific SDC while retaining 20% I/O delays.
        awk -v p="$period" '
            /^set clk_period / {
                printf "set clk_period %.3f\n", p+0
                next
            }
            { print }
        ' "$PROJECT_ROOT/flow/uart.sdc" > "$sdc_file"

        echo "=========================================="
        echo "Starting $run_id"
        echo "Period: $period ns | Utilisation: $util%"
        echo "=========================================="

        {
            echo "Run ID: $run_id"
            echo "Period: $period ns"
            echo "Target utilisation: $util%"
            echo "ORFS base commit: 122fe36e0a435d654791eea9ac736360b24ab3b3"
            echo
        } > "$run_log"

        # Remove only stale outputs belonging to this unrecorded run.
        rm -rf "$result_dir" "$orfs_log_dir" "$report_dir"

        start_time=$(date +%s)

        (
            cd "$FLOW_DIR" &&
            make \
                DESIGN_CONFIG="$PROJECT_ROOT/flow/config.mk" \
                FLOW_VARIANT="$run_id" \
                CORE_UTILIZATION="$util" \
                SDC_FILE="$sdc_file" \
                SWAP_ARITH_OPERATORS=0
        ) 2>&1 | tee -a "$run_log"

        make_rc=${PIPESTATUS[0]}

        gds_rc="not_run"

        # Try GDS generation whenever the final database exists,
        # even if the preceding Make invocation returned an error.
        if [[ -f "$result_dir/6_final.odb" ]]; then
            (
                cd "$FLOW_DIR" &&
                make \
                    DESIGN_CONFIG="$PROJECT_ROOT/flow/config.mk" \
                    FLOW_VARIANT="$run_id" \
                    CORE_UTILIZATION="$util" \
                    SDC_FILE="$sdc_file" \
                    SWAP_ARITH_OPERATORS=0 \
                    KLAYOUT_CMD=/usr/bin/klayout \
                    gds
            ) 2>&1 | tee -a "$run_log"

            gds_rc=${PIPESTATUS[0]}
        fi

        end_time=$(date +%s)
        elapsed=$((end_time - start_time))

        final_odb="no"
        final_gds="no"

        [[ -f "$result_dir/6_final.odb" ]] && final_odb="yes"
        [[ -f "$result_dir/6_final.gds" ]] && final_gds="yes"

        # Preserve final layout files in the project repository.
        for file in 6_final.def 6_final.gds 6_final.sdc \
                    6_final.spef 6_final.v; do
            if [[ -f "$result_dir/$file" ]]; then
                cp "$result_dir/$file" "$output_dir/"
            fi
        done

        # Preserve the ORFS reports and stage logs.
        if [[ -d "$report_dir" ]]; then
            mkdir -p "$output_dir/orfs_reports"
            cp -a "$report_dir/." "$output_dir/orfs_reports/"
        fi

        if [[ -d "$orfs_log_dir" ]]; then
            mkdir -p "$output_dir/orfs_logs"
            cp -a "$orfs_log_dir/." "$output_dir/orfs_logs/"
        fi

        {
            echo
            echo "Make exit code: $make_rc"
            echo "GDS exit code: $gds_rc"
            echo "Wall-clock seconds: $elapsed"
            echo "Final ODB present: $final_odb"
            echo "Final GDS present: $final_gds"
        } >> "$run_log"

        printf '%s,%s,%s,%s,%s,%s,%s,%s\n' \
            "$run_id" "$period" "$util" "$make_rc" "$gds_rc" \
            "$elapsed" "$final_odb" "$final_gds" >> "$STATUS_CSV"

        echo "Completed $run_id"
        echo "Make exit: $make_rc | GDS exit: $gds_rc"
        echo "Final ODB: $final_odb | Final GDS: $final_gds"
        echo "Runtime: ${elapsed}s"
    done
done

echo
echo "Sweep script finished."
echo "Status table: $STATUS_CSV"
