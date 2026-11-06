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
