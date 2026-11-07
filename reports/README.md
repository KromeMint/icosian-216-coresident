# reports/ — VERSIONED, APPEND-ONLY

**CO order `061505Z NOV 26`:** *"Make sure our pushes aren't deleting old submissions, but rather
we are creating a provenance with the most current being the most current and all the historical
progress still readable, even if it wasn't perfect."*

⛔ **NEVER overwrite a report. NEVER delete one. NEVER force-push, rebase, or amend after push.**
A superseded report stays exactly as it was and gets a pointer forward. "Even if it wasn't
perfect" is the operative clause — a wrong number that was honestly measured is part of the
record, not something to tidy away.

| version | what it covers | state |
|---|---|---|
| `v01/` | the A+B coresident 216 **without injection** (`ring216_4` / `top_216ab.bit`): synth, route, timing, power, and the PRUNED negative examples | COMPLETE — this is the CONTROL arm |
| `v02/` | the A+B coresident 216 **with injection** (`ring216_inj` / `top_216inj.bit`): synth, route, timing, and on-silicon results | in progress |

`v01` filenames are preserved verbatim from when they were produced, including the
`*.PRUNED.*` runs — those are kept **because they are the negative examples that give the FF
gate its meaning.** A gate nobody has seen fail is a ritual.

## ⛔ WHY ONE `.dcp` IS NOT TRACKED

`top_216inj_holdfix_FAILED.dcp` (72.3 MB) was written by `holdfix.tcl` so a failed hold fix could
be inspected. GitHub warns above 50 MB and a 70 MB binary per failed attempt would bloat the repo
for no evidential gain: **the checkpoint's content is fully described by
`top_216inj_holdfix_timing.rpt`, which is ~100× smaller and is the thing anyone would actually
read.** The file is kept on disk, not in git.

⚑ This is NOT a provenance exception. The rule is "never delete a REPORT" — the report is kept.
`checkpoints/ab_route.dcp` stays tracked because it is a deliberate, hash-verified, documented
continuation point with `PROVENANCE.md` beside it (54.9 MB). A failed intermediate is not that.

`top_216inj_holdfix3.dcp` (71.1 MB) is also untracked, same reasoning: its content is described by
`top_216inj_holdfix3_timing.rpt` + `_util.rpt`, and **the bitstream and the `.ltx` ARE tracked** —
those are what you need to reproduce the silicon result. The checkpoint is a continuation point,
kept on disk.
