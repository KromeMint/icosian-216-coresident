# checkpoints/

`ab_route.dcp` — the **post-route** Vivado checkpoint for `ring216_4` mode **A+B**: both
organizations coresident, 216 plates, four seams on whole right-H6 fibers.

```
  50,538 LUT (43.15%) · 183,253 FF (78.23%) · 0 CARRY8 · 0 DSP · 0 BRAM
  WNS +1.766 ns at a 5.000 ns constraint -> 309.2 MHz · 0 unrouted nets
  54,948,993 bytes · sha256 in ab_route.dcp.sha256
  part xck26-sfvc784-2LV-c · Vivado v2026.1
```

Committed whole: it is under GitHub's 104,857,600-byte single-file hard limit. (The
112 MB `post_route_n8.dcp` in `icosian-lattice-computer` had to be split in two for that
reason; this one does not.)

## What it is for

A routed checkpoint is the only artifact that lets you continue **without re-routing** —
the route took ~20 minutes and converged through 73,071 → 17,007 → 3,911 → 944 → 228 → 36
→ 1 overlaps.

```tcl
  open_checkpoint checkpoints/ab_route.dcp

  # power with REAL activity instead of the vectorless estimate (2.077 W / 1.780 W dynamic)
  read_saif <your.saif>
  report_power -file power_with_saif.rpt

  # a bitstream, when the board is on the bus
  write_bitstream -force ring216_4.bit

  # or just interrogate it -- this is how the FLOP_LATCH filter bug was found
  llength [get_cells -hier -filter {PRIMITIVE_GROUP==REGISTER}]    ;# 183,253
  llength [get_cells -hier -filter {PRIMITIVE_GROUP==FLOP_LATCH}]  ;# 0 -- NOT A GROUP IN 2026.1
```

⚠ Verify before use: `sha256sum -c ab_route.dcp.sha256`.
⚠ It is OOC (out-of-context). No I/O buffers, no PS, no ILA/VIO — those come with the
bring-up top, not this one.
