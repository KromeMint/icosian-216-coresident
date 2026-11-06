# PROVENANCE — ab_route.dcp

A routed checkpoint is only an engineering artifact if you can say what produced it.

## The artifact

```
  file        checkpoints/ab_route.dcp
  bytes       54948993
  sha256      e2fc0346eb8d169cb5898332e31d117cf07e5e50cd0b838bc0d7a9262658b851
  stage       POST-ROUTE  (opt_design -> place_design -> phys_opt_design -> route_design)
  context     OUT-OF-CONTEXT. No I/O buffers, no PS, no ILA/VIO.
```

## Toolchain

```
  vivado v2026.1 (64-bit)
  SW Build 6511674 on Tue Jun 16 11:01:26 MDT 2026
  verilator 5.020 2024-01-01 (Debian 5.020-1)   [functional verification only]
  icarus    12.0 (stable)                        [cross-check only]
  set_param general.maxThreads 1
```

## Target

```
  part        xck26-sfvc784-2LV-c          AMD Kria KV260 SOM
  resources   117,120 LUT · 234,240 FF · 14,640 CARRY8 · 1,248 DSP48E2 · 144 BRAM
  constraint  create_clock -name clk -period 5.000      (200 MHz target)
```

## Source commits

```
  icosian-216-coresident    5a7fdc46d9434bbd57fec060f09cf9fd1595fd8b
                            the commit holding the exact rtl/ that was read
  icosian-lattice-computer  80456eee591d04a95e40aae754c366636bc144e1
                            the proven chain this extends (cell6_sp3 / ring36_sp3 /
                            ring216_sp3_top) and the model inputs
  fib-icosian-architecture  ab3536f2e339dfbb285714b7ffe1ac99ac20e3e6
                            conventional-arithmetic reference decoders, controls only
```

## Exact inputs, by hash

```
  a9d635e1726719d966f8f82678e25a261520d72a56705b3fe12af3cf30fbe81a  rtl/cell6_4.sv
  6ce54132985b5f0d466a003a8edbc753038ed8630c2506575aa2d9482f1197ad  rtl/ring36_4.sv
  67aae302a25da8bf83ca131baa3f55cc09bf26c840bbc162c36a422ca4296363  rtl/ring216_4.sv
  8ce083089210757a580074eeb0649afe03c79c031940ec3285cf705bfc081288  tcl/route4.tcl
  764c6433cc40093ffa97613a513b478fdaf59d7daf111ba4fd36b8fc512bb6f2  seams4_h6.json
  59a872b1dcbead8604c0c0ff17d4d264ccdb200ee03e8affcf398dd9ed563e06  perm_cell6.txt
```

Upstream model inputs, in `icosian-lattice-computer @ 80456eee591d04a95e40aae754c366636bc144e1`:

```
  fa3daeb453834dc0b3ddde68a8a1310f935cffa112df7769d525edecd8640eb7  plate1/coupled_routes.json
  6fef1d4cb2cca80782dbc0fed983824825202efe28b7b4f54af8ef858f7a162e  sim/generated/perm.hex
  b4f98217c9cff004de16a283c15473a20c538cd0d108401a50ef69a94b55df1e  sim/generated/machine_init.hex
  40d7917b3ec5246c3576c59e40d6f8355c7b9705594752ccd778a69792fc9c50  plate1/cell6_sp3.sv
  9ae68e2cff6996180c290a30631bc3bb8147f1088ccbbfee93ca75165de5879d  plate1/ring36_sp3.sv
  b8b30e62328cc6df27d4ba199e10cf8f15e6faa9cc0f37d2192d002286583d13  plate1/ring216_sp3_top.sv
```

## Build parameters

```
  top         ring216_4
  generics    EN3=1  EN4=1       both organizations live: A = 36x6, B = 6x36
  mode        out_of_context
  hierarchy   -flatten_hierarchy none    6 blocks x 6 cells x 6 plates
                                         (a FLAT 216 top stalls past elaboration)
```

## Measured result held in this checkpoint

```
  CLB LUTs        50,538   43.15%
  CLB Registers  183,253   78.23%    FF gate 183,253/181,440 = 1.010, nothing pruned
  CARRY8               0
  F7 / F8     21,168 / 10,584        the staged 120:1 readout
  DSP48E2              0
  BRAM                 0
  WNS            +1.766 ns   ->  fmax 309.2 MHz
  Unrouted nets        0
  Power          2.077 W total · 1.780 W dynamic · 0.297 W static   [VECTORLESS]
```

Reports from this same run: `reports/util_AB_route.rpt`, `reports/timing_AB.rpt`,
`reports/power_AB.rpt`.

## Reproduce

```bash
  source /tools/Xilinx/2026.1/Vivado/settings64.sh
  vivado -mode batch -source tcl/route4.tcl     # ~20 min; overlaps 73,071 -> 1
  cd checkpoints && sha256sum -c ab_route.dcp.sha256
```

⚠ A DCP is **not** expected to be bit-reproducible across tool versions or thread counts —
placement is heuristic. **The reports are the reproducible evidence; the checkpoint is a
continuation point.** A re-route on the same tool and part should land within placement
variance of +1.766 ns (the single-organization baseline routed at 298.3 MHz, this at 309.2).
