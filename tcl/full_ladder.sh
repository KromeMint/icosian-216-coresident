#!/usr/bin/env bash
# full_ladder.sh -- fmax by FULL 25,920-node dump, not a subsample.
# ⛔ WHY THIS EXISTS: the STRIDE=15 ladder passed 1728/1728 at 142.856 MHz and the FULL dump at
#    the same frequency failed 5 nodes -- at slots 8, 51, 65, every one of which the stride
#    skipped. A subsample cannot bound fmax. "My search's edge is not the thing's edge."
# ⛔ No stderr suppression. Clock must read back or the point is NOT MEASURED.
set -o pipefail
cd "$(dirname "$0")/.." || exit 1
R=reports/v02
LED=$R/216inj_FMAX_FULLDUMP_062220Z.csv
source /tools/Xilinx/2026.1/Vivado/settings64.sh
echo "# FULL 25,920-node dumps. Oracle = analysis/perm_from_rtl.py (RTL-parsed). 9 ticks." > "$LED"
echo "req_mhz,actual_mhz,ticks_done,matched,sampled,pct,bad_nodes,drain_reads_per_s,verdict" >> "$LED"
for F in ${LADDER:-125 111 100}; do
  echo "=== ${F} MHz FULL ==="
  xsdb ~/icosian-lattice-computer/silicon/scripts/bringup.tcl 2>&1 | command grep -aE 'BRINGUP-DONE|ERROR'
  ACT=$(PLMHZ=$F xsdb tcl/setpl.tcl 2>&1 | command grep -aoE '\-> [0-9.]+ MHz' | command grep -aoE '[0-9.]+' | tail -1)
  [ -z "${ACT:-}" ] && ACT=NOT_SET
  if [ "$ACT" = "NOT_SET" ] || [ "$(python3 -c "print(abs($ACT-$F)/$F>0.02)")" = "True" ]; then
    echo "  ⛔ CLOCK NOT SET (read back $ACT). NOT MEASURED."
    echo "$F,$ACT,-,-,-,-,-,-,NOT_MEASURED_clock_not_set" >> "$LED"; continue
  fi
  echo "  actual PL = $ACT MHz"
  D=$R/216inj_silicon_RUN9_FULL_${F}MHz_062220Z.txt
  HWMODE=run RUNN=9 BIT=$R/top_216inj_holdfix3.bit LTX=$R/top_216inj_holdfix3.ltx \
    OUT=$D PLATES=216 SLOTS=120 \
    timeout 1200 vivado -mode batch -nojournal -nolog -source tcl/hw_console.tcl > /dev/shm/h216/full${F}.log 2>&1
  DR=$(command grep -aoE '= [0-9.]+ node-reads/s' /dev/shm/h216/full${F}.log | command grep -aoE '[0-9.]+' | tail -1)
  command grep -aE 'DRAIN:|WROTE|ERROR' /dev/shm/h216/full${F}.log | command grep -av 'puts '
  if [ -s "$D" ]; then
    OUT=$(python3 analysis/check_dump.py "$D" 2>&1)
    echo "$OUT" | command grep -aE 'CONTROL |RESULT  |MATCH: all|MISMATCH on|mismatching'
    M=$(echo "$OUT" | command grep -aoE 'RESULT  : [0-9]+/[0-9]+' | command grep -aoE '[0-9]+/[0-9]+')
    P=$(echo "$OUT" | command grep -aoE '= [0-9.]+%' | command grep -aoE '[0-9.]+' | tail -1)
    T=$(command grep -aoE 'TICKS_DONE=[0-9]+' /dev/shm/h216/full${F}.log | tail -1 | command grep -aoE '[0-9]+')
    B=$(echo "$OUT" | command grep -aoE 'MISMATCH on [0-9]+' | command grep -aoE '[0-9]+')
    if echo "$OUT" | command grep -aq 'MATCH: all'; then V=PASS; B=0; else V=FAIL; fi
    echo "$F,$ACT,${T:-NOT_READ},${M%/*},${M#*/},${P:-0},${B:-?},${DR:-NOT_MEASURED},$V" >> "$LED"
  else
    echo "  ⛔ NO DUMP at $F MHz"
    echo "$F,$ACT,NO_DUMP,-,-,-,-,${DR:-NOT_MEASURED},NO_READOUT" >> "$LED"
  fi
done
echo "=== FULL LADDER DONE ==="; cat "$LED"
