#!/usr/bin/env bash
# run_sim.sh -- simulate manip_stack.sv against all three testbenches.
# ⛔ NO STDERR SUPPRESSION ANYWHERE IN THIS FILE. CO order 071430Z: a suppressed error is
#    not a zero. Every step either prints its verdict or prints NOT MEASURED.
set -u
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
rtl="$here/../rtl"
work="${1:-/dev/shm/manipsim}"
mkdir -p "$work" || { echo "NOT MEASURED: cannot create $work"; exit 1; }
cd "$work" || exit 1

if [ -z "${XILINX_VIVADO:-}" ]; then
  s=/tools/Xilinx/2026.1/Vivado/settings64.sh
  # ⚠ `set -u` + Vivado's own settings script = "PYTHONPATH: unbound variable". Their
  #   script is not -u clean. Relax it for the source ONLY, then put it straight back.
  if [ -f "$s" ]; then set +u; source "$s"; set -u
  else echo "NOT MEASURED: no Vivado settings at $s"; exit 1; fi
fi

fail=0

# ⛔ GROUND TRUTH FIRST. arch/magnitude.py re-derives the magnitude arithmetic from HIS
#   machine_init.hex and emits arch/rtl/mag_table.vh. If his artifacts are absent it prints
#   NOT MEASURED and exits 2 -- the RTL table must never be trusted without this passing.
for gen in magnitude field2 orbits weld; do
printf '%-12s ' "$gen.py"
mp="$work/$gen.log"
if python3 "$here/../$gen.py" > "$mp" 2>&1; then
  command grep -aoE '=== ALL .* CHECKS PASS ===' "$mp" | head -1
else
  rc=$?
  if [ "$rc" -eq 2 ]; then echo "NOT MEASURED -- $(command grep -aoE 'NOT MEASURED.*' "$mp" | head -1)"
  else echo "FAILED"; command grep -aE '^  .FAIL.' "$mp" | head -4; fi
  fail=1
fi
done
for gen in magnitude field2 orbits weld; do
printf '%-12s ' "$gen table"
python3 "$here/../$gen.py" --emit "$work/${gen}_regen.vh" > "$work/${gen}_regen.log" 2>&1
tgt="$rtl/mag_table.vh"
[ "$gen" = field2 ] && tgt="$rtl/field2_table.vh"
[ "$gen" = orbits ] && tgt="$rtl/orbit_table.vh"
[ "$gen" = weld ]   && tgt="$rtl/weld_table.vh"
if [ ! -s "$work/${gen}_regen.vh" ]; then
  echo "NOT MEASURED: regeneration produced nothing -- see $work/${gen}_regen.log"; fail=1
elif cmp -s "$work/${gen}_regen.vh" "$tgt"; then echo "matches its generator (byte-identical)"
else echo "*** DRIFTED from arch/$gen.py -- regenerate it ***"; fail=1; fi
done
if false; then
printf '%-12s ' "magnitude.py"
mp="$work/magnitude.log"
if python3 "$here/../magnitude.py" > "$mp" 2>&1; then
  command grep -aoE '=== ALL MAGNITUDE CHECKS PASS ===' "$mp" | head -1
else
  rc=$?
  if [ "$rc" -eq 2 ]; then echo "NOT MEASURED -- $(command grep -aoE 'NOT MEASURED.*' "$mp" | head -1)"
  else echo "FAILED"; command grep -aE '^  .FAIL.' "$mp" | head -4; fi
  fail=1
fi

fi
# ⛔ AND THE EMITTED TABLE MUST MATCH WHAT magnitude.py WOULD EMIT NOW. A generated file
#   that has drifted from its generator is a hand-edit pretending to be a measurement.
#   (stderr goes to a log, not away -- order 071430Z.)
if false; then
printf '%-12s ' "mag_table.vh"
python3 "$here/../magnitude.py" --emit "$work/mag_table_regen.vh" > "$work/regen.log" 2>&1
if [ ! -s "$work/mag_table_regen.vh" ]; then
  echo "NOT MEASURED: regeneration produced nothing -- see $work/regen.log"; fail=1
elif cmp -s "$work/mag_table_regen.vh" "$rtl/mag_table.vh"; then
  echo "matches its generator (byte-identical)"
else
  echo "*** DRIFTED from arch/magnitude.py -- regenerate it ***"; fail=1
fi
fi

# ⛔ THE EMISSION-LAYER GATE. orbits.py proves the orbit form reproduces the seam SLOT LISTS.
#   That is NOT the same claim as "the generator emits the same RTL from orbit indices", and
#   conflating them would be the error I keep making. This runs both through plan()+emit_cell()
#   and requires byte-identical output, plus HIS check_inputs/assert_bijection on both paths.
# ⛔ THE SEAM-CONTRIBUTION GATE. I almost reported "en4 has zero effect" from identical
#   CENSUSES. A cycle-type census does not identify a permutation. This pins the node-by-node
#   contribution (10% / 5% / 15%, disjoint and additive) so that claim cannot recur.
# ⛔ THE TWO-BODY POTENTIAL'S GENERATOR + DRIFT GATE. arch/twobody.py derives the resolvent of
#   the one-hop propagative tick (F3/R6/R7) EXACTLY in Fraction, cross-checks it against an
#   independent numpy pinv, and emits nine literals. It also GATES that its shell keys are
#   byte-identical to causal_table's, so the two tables cannot drift apart.
#   ⚑ Its strongest internal check is the GAUGE: sum_i size_i * num_i == 0.
printf '%-12s ' "twobody.py"
tp="$work/twobody.log"
if python3 "$here/../twobody.py" > "$tp" 2>&1; then
  echo "PASS -- $(command grep -acE '^  .PASS.' "$tp") claims, $(command grep -aoE 'TWOB_DEN=[0-9]+' "$tp" | head -1)"
else
  rc=$?
  if [ "$rc" -eq 2 ]; then echo "NOT MEASURED -- $(command grep -aoE 'NOT MEASURED.*' "$tp" | head -1)"
  else echo "FAILED"; command grep -aE '^  .FAIL.' "$tp" | head -4; fi
  fail=1
fi
printf '%-12s ' "twobody drift"
ts=$(sha256sum "$rtl/twobody_table.vh" | cut -d" " -f1)
python3 "$here/../twobody.py" > "$work/twobody_regen.log" 2>&1
ts2=$(sha256sum "$rtl/twobody_table.vh" | cut -d" " -f1)
if [ "$ts" = "$ts2" ]; then echo "PASS -- twobody_table.vh matches its generator"
else echo "*** DRIFTED from arch/twobody.py -- regenerate it ***"; fail=1; fi

# ⛔ THE CAUSAL FIELD'S GENERATOR + DRIFT GATE. arch/causal.py re-derives the fan-out depth
#   from HIS machine_init.hex and emits arch/rtl/causal_table.vh. It PASS/FAILs every claim,
#   including the two that constrain the design: that depth is a DECODE of Re(q) (so the static
#   arm is free) and that the per-node lag is NOT a bijection (so the pair is READ-ONLY).
#   ⚑ If CAUSAL_COLL ever regenerates to 0 the RTL $errors on purpose -- a field that became
#     safe to feed back is a DESIGN CHANGE and must not be inherited silently.
printf '%-12s ' "causal.py"
cp="$work/causal.log"
if python3 "$here/../causal.py" > "$cp" 2>&1; then
  echo "PASS -- $(command grep -acE '^  .PASS.' "$cp") claims, $(command grep -aoE 'CAUSAL_COLL=[0-9]+' "$cp" | head -1)"
else
  rc=$?
  if [ "$rc" -eq 2 ]; then echo "NOT MEASURED -- $(command grep -aoE 'NOT MEASURED.*' "$cp" | head -1)"
  else echo "FAILED"; command grep -aE '^  .FAIL.' "$cp" | head -4; fi
  fail=1
fi
# ⛔ and the emitted table must match what causal.py would emit NOW -- same drift rule as the
#   magnitude table. A generated file that has drifted from its generator is a silent fork.
printf '%-12s ' "causal drift"
cs=$(sha256sum "$rtl/causal_table.vh" | cut -d" " -f1)
python3 "$here/../causal.py" > "$work/causal_regen.log" 2>&1
cs2=$(sha256sum "$rtl/causal_table.vh" | cut -d" " -f1)
if [ "$cs" = "$cs2" ]; then echo "PASS -- causal_table.vh matches its generator"
else echo "*** DRIFTED from arch/causal.py -- regenerate it ***"; fail=1; fi

printf '%-12s ' "seam_contrib"
sc="$work/seam_contrib.log"
if python3 "$here/../seam_contrib.py" > "$sc" 2>&1; then
  command grep -aoE '=== ALL SEAM-CONTRIBUTION CHECKS PASS ===' "$sc" | head -1
else
  rc=$?
  if [ "$rc" -eq 2 ]; then echo "NOT MEASURED -- $(command grep -aoE 'NOT MEASURED.*' "$sc" | head -1)"
  else echo "FAILED"; command grep -aE '^  .FAIL.' "$sc" | head -4; fi
  fail=1
fi

printf '%-12s ' "orbit_emit"
oe="$work/orbit_emit.log"
if python3 "$here/../orbit_emit_check.py" > "$oe" 2>&1; then
  command grep -aoE '=== ORBIT EMISSION IS IDENTICAL TO THE SHIPPED PATH ===' "$oe" | head -1
else
  rc=$?
  if [ "$rc" -eq 2 ]; then echo "NOT MEASURED -- $(command grep -aoE 'NOT MEASURED.*' "$oe" | head -1)"
  else echo "FAILED"; command grep -aE '^  .FAIL.' "$oe" | head -4; fi
  fail=1
fi

# ⛔ tb_lanes8 IS IN THIS LIST DELIBERATELY. Every other TB uses LANES=4, where the verdict
#   arms' r0..r3 happens to be ALL the lanes -- so the LANES=8 lane-blindness defect was
#   UNREACHABLE by the suite, not merely unfixed. Removing it makes it unreachable again.
for tb in tb_reset tb_stack tb_stack2 tb_lagcert tb_magcert tb_field2 tb_weld tb_causal tb_twobody tb_lanes8; do
  printf '%-12s ' "$tb"
  log="$work/$tb.log"
  xvlog -sv --nolog -i "$rtl" "$rtl/manip_stack.sv" "$rtl/causal_pair.sv" "$rtl/twobody_pair.sv" "$rtl/mag_norm.sv" "$rtl/weld_cert.sv" "$here/$tb.sv" > "$log" 2>&1
  LIBRARY_PATH=/usr/lib/x86_64-linux-gnu xelab -debug typical --nolog "$tb" -s "s_$tb" >> "$log" 2>&1
  if ! command grep -qa "Built simulation" "$log"; then
    echo "ELAB FAILED -- see $log"; command grep -aoE '^ERROR.*' "$log" | head -2; fail=1; continue
  fi
  out="$work/$tb.out"
  xsim "s_$tb" --runall --nolog > "$out" 2>&1
  v=$(command grep -aoE '=== (PASS|FAIL).*' "$out" | head -1)
  if [ -z "$v" ]; then echo "NOT MEASURED: no verdict line in $out"; fail=1
  else
    echo "$v"
    # ⛔⛔ THIS WAS `case "$v" in *FAIL*)` AND IT READ A PASSING RUN AS A FAILURE. tb_causal
    #   printed "=== PASS tb_causal: 34 checks, 0 FAILED" and the word FAILED inside the PASS
    #   line matched the pattern -- every generator and all eight testbenches green, and the
    #   suite still said SIM CHECKS FAILED. An audit that can fail clean is the same defect
    #   class as one that can pass dirty: the verdict must be read from the VERDICT, not from
    #   a substring that happens to appear anywhere in the message.
    case "$v" in
      "=== PASS"*) ;;
      "=== FAIL"*) fail=1; command grep -aE '^  FAIL' "$out";;
      *) echo "NOT MEASURED: unparseable verdict '"'"'$v'"'"'"; fail=1;;
    esac
  fi
done

# ⛔ THE EXTENSIBILITY GATE IS PART OF THE TEST, not a side note: the CO's requirement was
#   that adding an injection top "not be a world deconstruction project". A hardcoded
#   6-entry LIVE table broke NPAIR=5 and 7 outright once already, and NPAIR=5 later
#   elaborated SILENTLY with lag==spare. Both directions are checked here.
echo "--- extensibility: NPAIR gated below 6, elaborates above it"
for N in 5 7 8; do
  printf '  NPAIR=%-2s ' "$N"
  cat > "$work/_ext.sv" <<SV
\`default_nettype none
module _ext;
  localparam int NP = $N;
  logic clk=0, go=0, arm_clear=0, wr_shift=0;
  logic [\$clog2(NP)-1:0] wr_pair=0; logic [7:0] wr_lane=0;
  logic [10:0] t; logic [7:0] h180, deg; logic [1:0] pt; logic gs, fn, ac, as;
  logic [NP*8-1:0] rh; logic [83:0] cert, seen; logic [NP-1:0] pok, pus;
  manip_stack #(.W(8), .NPAIR(NP)) d (.clk(clk), .go(go), .arm_clear(arm_clear),
    .t(t), .h180(h180), .deg(deg), .phi_trit(pt), .gsign(gs), .focus_now(fn),
    .wr_shift(wr_shift), .wr_pair(wr_pair), .wr_lane(wr_lane), .rd_head(rh),
    .cert(cert), .seen(seen), .pair_ok(pok), .pair_used(pus),
    .any_cert(ac), .any_seen(as));
  initial begin \$display("ELAB_OK NP=%0d lag=%0d spare=%0d", NP, d.LAGPAIR, d.SPARE); \$finish; end
endmodule
\`default_nettype wire
SV
  el="$work/_ext_$N.log"
  rm -rf "xsim.dir/x_$N"          # ⛔ no stale snapshot to replay. See the note below.
  xvlog -sv --nolog -i "$rtl" "$rtl/manip_stack.sv" "$rtl/causal_pair.sv" "$work/_ext.sv" > "$el" 2>&1
  LIBRARY_PATH=/usr/lib/x86_64-linux-gnu xelab -debug typical --nolog _ext -s "x_$N" >> "$el" 2>&1
  if command grep -qa "Built simulation" "$el"; then
    r=$(xsim "x_$N" --runall --nolog 2>&1 | command grep -aoE 'ELAB_OK.*' | head -1)
    # ⛔⛔ THIS GATE READ A STALE SNAPSHOT AND REPORTED IT AS THE CURRENT RESULT. When
    #   elaboration failed, `xsim x_5` replayed a snapshot left by an earlier suite run and
    #   printed "ELAB_OK NP=8" for the NPAIR=5 case. It failed SAFE that time (reported NOT
    #   GATED, which is a failure) but the same path could equally report a stale PASS -- an
    #   audit that can pass dirty is not an audit. ⇒ The reported NP must MATCH the requested
    #   N, and the snapshot directory is removed before each run so there is nothing to replay.
    if ! echo "$r" | command grep -qa "NP=$N"; then
      echo "*** STALE OR MISSING SNAPSHOT: requested NPAIR=$N but read '$r'"; fail=1; continue
    fi
    if [ "$N" -lt 6 ]; then echo "*** NOT GATED (an \$error was expected): $r"; fail=1
    else echo "elaborates -- $r"; fi
  else
    g=$(command grep -aoE 'NPAIR must be[^"]*' "$el" | head -1)
    if [ "$N" -lt 6 ] && [ -n "$g" ]; then echo "GATED (correct): $g"
    else echo "ELAB FAILED unexpectedly -- see $el"; command grep -aoE '^ERROR.*' "$el" | head -2; fail=1; fi
  fi
done

if [ "$fail" -eq 0 ]; then echo "=== ALL SIM CHECKS PASS ==="; else echo "=== SIM CHECKS FAILED ==="; fi
exit "$fail"
