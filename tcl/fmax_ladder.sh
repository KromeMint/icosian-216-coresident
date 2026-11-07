#!/usr/bin/env bash
# fmax_ladder.sh -- measure the injectable 216's fmax ON SILICON.
#
# Timing-derived bound: WNS +5.308 ns at a 20 ns period -> 1/(20-5.308) = 68.07 MHz.
# ⛔ That is a STATIC-ANALYSIS bound, not a measurement, and the CO's standing point is that
#    this architecture can have operable BANDS above a linear-convention ceiling. So the ladder
#    goes well past 68 and each point is decided by the RTL-parsed oracle, not by the number.
# ⚑ Each point REPROGRAMS: the seed lives in FF INIT (configuration), so a clock change
#    corrupts state and the seed cannot be restored without reloading the bitstream.
# ⛔ No stderr suppression anywhere in here. A measurement that could not be taken is NOT MEASURED.
# ⛔ NO `set -u`: Xilinx settings64.sh itself references an unbound PYTHONPATH and kills the
# script on line 1. Measured 062148Z -- the ladder silently ran zero points.
set -o pipefail
cd "$(dirname "$0")/.." || exit 1
R=reports/v02
LED=$R/216inj_FMAX_LADDER.csv
source /tools/Xilinx/2026.1/Vivado/settings64.sh
echo "req_mhz,actual_mhz,ticks_done,matched,sampled,pct,verdict" > "$LED"
# ⛔ ONLY PLL-ACHIEVABLE VALUES. 68/75/85 are NOT in the set and setpl ERRORS OUT -- the first
#    ladder recorded them as device failures when the design was actually left at bringup's
#    5 MHz, below TCK, so the DEBUG HUB died. An instrument failure is not a device failure.
# ⛔ Pass/fail is NOT assumed monotonic -- the CO's band hypothesis is why the gaps are filled.
for F in ${LADDER:-66 71 76 83 90 111 166 200 250}; do
  echo "=== ${F} MHz ==="
  xsdb ~/icosian-lattice-computer/silicon/scripts/bringup.tcl 2>&1 | command grep -aE 'BRINGUP-DONE|ERROR'
  ACT=$(PLMHZ=$F xsdb tcl/setpl.tcl 2>&1 | command grep -aoE '\-> [0-9.]+ MHz' | command grep -aoE '[0-9.]+' | tail -1)
  [ -z "${ACT:-}" ] && ACT=NOT_SET
  echo "  actual PL = $ACT MHz"
  # ⛔ HARD GUARD. If the clock did not take, the fabric is at bringup's 5 MHz -- below TCK --
  #    and any dump is the hub failing, NOT the device. Record NOT MEASURED and move on.
  if [ "$ACT" = "NOT_SET" ] || [ "$(python3 -c "print(abs($ACT-$F)/$F>0.02)" )" = "True" ]; then
    echo "  ⛔ CLOCK NOT SET to ${F} MHz (read back: $ACT). NOT MEASURED -- skipping, no dump."
    echo "$F,$ACT,-,-,-,-,NOT_MEASURED_clock_not_set" >> "$LED"
    continue
  fi
  D=/dev/shm/h216/d${F}.txt
  STRIDE=15 HWMODE=run RUNN=9 BIT=$R/top_216inj_holdfix3.bit LTX=$R/top_216inj_holdfix3.ltx \
    OUT=$D PLATES=216 SLOTS=120 \
    timeout 900 vivado -mode batch -nojournal -nolog -source tcl/hw_console.tcl > /dev/shm/h216/hw${F}.log 2>&1
  command grep -aE 'DRAIN:|WROTE|ERROR' /dev/shm/h216/hw${F}.log | command grep -av 'puts '
  if [ -s "$D" ]; then
    OUT=$(python3 analysis/check_dump.py "$D" 2>&1)
    echo "$OUT" | command grep -aE 'CONTROL|RESULT|MATCH|MISMATCH|mismatching'
    M=$(echo "$OUT" | command grep -aoE 'RESULT  : [0-9]+/[0-9]+' | command grep -aoE '[0-9]+/[0-9]+')
    P=$(echo "$OUT" | command grep -aoE '= [0-9.]+%' | command grep -aoE '[0-9.]+' | tail -1)
    T=$(command grep -aoE 'TICKS_DONE=[0-9]+' /dev/shm/h216/hw${F}.log | tail -1 | command grep -aoE '[0-9]+')
    if echo "$OUT" | command grep -aq 'MATCH: all'; then V=PASS; else V=FAIL; fi
    echo "$F,$ACT,${T:-NOT_READ},${M%/*},${M#*/},${P:-0},$V" >> "$LED"
  else
    echo "  ⛔ NO DUMP PRODUCED -- the readout died at $F MHz (debug hub or fabric)"
    echo "$F,$ACT,NO_DUMP,0,0,0,NO_READOUT" >> "$LED"
  fi
done
echo "=== LADDER DONE ==="; cat "$LED"
