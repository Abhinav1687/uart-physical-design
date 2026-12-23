#!/usr/bin/env bash
set -uo pipefail

PROJECT_ROOT="$HOME/projects/WSS-I1-UART"
ORFS_ROOT="$HOME/projects/OpenROAD-flow-scripts"
FLOW_DIR="$ORFS_ROOT/flow"

RUN_ID="heldout_p2p5_u50"
PERIOD="2.5"
UTIL="50"

# I use the same tools as my main sweep.
source "$ORFS_ROOT/.venv/bin/activate"
export YOSYS_EXE="$HOME/Crucible/tools/yosys/0.63.0/tool_bin/yosys"
export OPENROAD_EXE="$HOME/Crucible/tools/openroad/26Q3-771-g7cfb2105c9/tool_bin/openroad"
export PATH="$(dirname "$YOSYS_EXE"):$(dirname "$OPENROAD_EXE"):$PATH"

"$YOSYS_EXE" -V
"$OPENROAD_EXE" -version

SDC_FILE="$PROJECT_ROOT/results/sweep/sdc/$RUN_ID.sdc"
LOG_FILE="$PROJECT_ROOT/logs/sweep/$RUN_ID.log"
OUT_DIR="$PROJECT_ROOT/results/sweep/$RUN_ID"
RESULT_DIR="$FLOW_DIR/results/sky130hd/uart/$RUN_ID"
REPORT_DIR="$FLOW_DIR/reports/sky130hd/uart/$RUN_ID"
ORFS_LOG_DIR="$FLOW_DIR/logs/sky130hd/uart/$RUN_ID"

mkdir -p "$(dirname "$SDC_FILE")" "$(dirname "$LOG_FILE")" "$OUT_DIR"

# I keep the same 20% input and output delays as the main sweep.
awk -v p="$PERIOD" '
    /^set clk_period / { print "set clk_period " p; next }
    { print }
' "$PROJECT_ROOT/flow/uart.sdc" > "$SDC_FILE"

echo "Starting held-out run: $RUN_ID"
echo "Period: $PERIOD ns | Utilisation: $UTIL%"

start_time=$(date +%s)

(
    cd "$FLOW_DIR" &&
    make DESIGN_CONFIG="$PROJECT_ROOT/flow/config.mk" \
        FLOW_VARIANT="$RUN_ID" \
        CORE_UTILIZATION="$UTIL" \
        SDC_FILE="$SDC_FILE" \
        SWAP_ARITH_OPERATORS=0
) 2>&1 | tee "$LOG_FILE"

make_rc=${PIPESTATUS[0]}
gds_rc="not_run"

# I generate GDS separately because final reporting can hit the Qt error.
if [[ -f "$RESULT_DIR/6_final.odb" ]]; then
    (
        cd "$FLOW_DIR" &&
        make DESIGN_CONFIG="$PROJECT_ROOT/flow/config.mk" \
            FLOW_VARIANT="$RUN_ID" \
            CORE_UTILIZATION="$UTIL" \
            SDC_FILE="$SDC_FILE" \
            SWAP_ARITH_OPERATORS=0 \
            KLAYOUT_CMD=/usr/bin/klayout \
            gds
    ) 2>&1 | tee -a "$LOG_FILE"

    gds_rc=${PIPESTATUS[0]}
fi

elapsed=$(($(date +%s) - start_time))

for file in 6_final.def 6_final.gds 6_final.odb \
            6_final.sdc 6_final.spef 6_final.v; do
    [[ -f "$RESULT_DIR/$file" ]] && cp "$RESULT_DIR/$file" "$OUT_DIR/"
done

if [[ -d "$REPORT_DIR" ]]; then
    mkdir -p "$OUT_DIR/orfs_reports"
    cp -a "$REPORT_DIR/." "$OUT_DIR/orfs_reports/"
fi

if [[ -d "$ORFS_LOG_DIR" ]]; then
    mkdir -p "$OUT_DIR/orfs_logs"
    cp -a "$ORFS_LOG_DIR/." "$OUT_DIR/orfs_logs/"
fi

[[ -f "$RESULT_DIR/6_final.odb" ]] && odb=yes || odb=no
[[ -f "$RESULT_DIR/6_final.gds" ]] && gds=yes || gds=no

echo "Make exit: $make_rc"
echo "GDS exit: $gds_rc"
echo "Runtime: ${elapsed}s"
echo "Final ODB: $odb | Final GDS: $gds"

printf '%s,%s,%s,%s,%s,%s,%s,%s\n' \
    "$RUN_ID" "$PERIOD" "$UTIL" "$make_rc" "$gds_rc" \
    "$elapsed" "$odb" "$gds" \
    >> "$PROJECT_ROOT/results/sweep/run_status.csv"

echo "Held-out run finished. Outputs: $OUT_DIR"
