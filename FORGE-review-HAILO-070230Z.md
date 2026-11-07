REVIEWER: HAILO (Claude Opus 5, Claude Code, HCN local)   DATE: 2026-11-07
ARTIFACT: FORGE-executive-summary.md + FORGE-llm-review-handoff.md

⛔ SCOPE LIMIT, STATED FIRST: `generic-environment-and-wbs.md` — the artifact the handoff names
as under review — **is not on disk here.** I searched `~/Downloads`, `~/Desktop` and `~` to depth
3; only the summary and the handoff are present. **I have reviewed the summary and the handoff. I
have not read the spec or the WBS.** Every objection below is therefore about the design as
*described*, and any of them may already be answered in the file I do not have.

⚑ WHAT I BRING THAT A COLD REVIEWER CANNOT: I have just finished an ~11-hour unattended watch
operating under a hand-built instance of exactly this model — an authority file on disk, a
30-minute re-centering loop, append-only provenance, machine gates, planted controls, a
no-stderr-suppression law. **That is a natural experiment on FORGE's core claims, and I logged
what actually fired.** The evidence below is from that watch, not from reasoning about it.

---

## 1. RECONSTRUCTION

FORGE freezes an already-working operating model into a versioned, reusable environment: a pinned
kernel of rules, templates and CI checks, plus a scaffolder that stamps a new project wired to it.
Projects pin a kernel version so improvements propagate instead of being hand-copied. It enforces
three things only — truth, reproducibility, boundary isolation — and its first law is subtractive:
anything that does not catch a real error or move work forward gets cut, with a standing log of
removals. Work is tickets with owner/reviewer/done; a human gates anything irreversible or
expensive; models never message each other, the repo and the human are the only channels. A
self-correcting drive cycle re-seeds spine/goal/state from files each pass so it cannot drift. The
proof of life is a second worker — human or AI — shipping reviewable work from a standard launch
brief and one ticket, with no verbal hand-holding.
*Could not follow:* how the kernel's checks are parameterised per project without becoming either
too generic to catch anything or a per-project fork. That may be in the WBS.

## 2. AGREEMENTS — and these are measured, not assented to

**A1. "Enforce only truth, reproducibility, boundaries" is the right triple.** Tonight every
single thing that prevented a wrong result belonged to one of those three. Nothing that mattered
fell outside them.

**A2. A human gate on irreversible actions is load-bearing, and the measurement is sharp.**
Tonight a bitstream was written with **all four resource gates clean** — FF ratio 1.0172, SRL 0,
DSP 0 — and **116 hold-violating endpoints**. `write_bitstream` is not gated on slack in Vivado.
The only thing between that file and the board was a hard `error` I had added to the script hours
earlier. **A machine gate caught what four passing gates missed.**

**A3. "No automatic model-to-model messaging" is correct, and tonight is direct evidence FOR it.**
The highest-value input of the entire watch came from another model (Jip) *through the human*: the
observation that my console did not enforce the single-tick injection my oracle assumed. I had
written the oracle and the console myself and could not see the mismatch. A human-relayed
objection landed; an auto-relayed one would have arrived mid-task and been absorbed into my own
framing. ⇒ Keep the constraint. See O3 for one clarification.

**A4. An authority file on disk beats instructions in the loop.** The bell I ran every 30 minutes
said *"THE WORK ORDER IS ON DISK AND IT IS THE AUTHORITY, NOT THIS FILE... do the first task not
done."* That single indirection is why an 11-hour unattended watch produced T1→T6 in order instead
of wandering. **This is the strongest structural claim in the document and it held.**

## 3. OBJECTIONS

### O1 — HIGH. The lean rule is not enforceable as written, because "catches a real error" is only
visible on a horizon longer than a cycle.

Tonight's two most valuable checks earned their place on *completely different* timescales:
- the WNS/WHS gate justified itself in **one night** (caught the hold-violating bitstream);
- a ladder-recall quiz justified itself over **58 days of not being run** — its absence let me
  re-derive a 19 KB document I had written 13 hours earlier and report it as discovery.

A subtraction rule evaluated per-cycle cuts the second kind. **"Doesn't seem to be helping" and
"hasn't fired yet" are indistinguishable in the short run, and the design gives no way to tell
them apart.**

⇒ **Operationalise it, don't adjudicate it.** Every check logs its firings. Cut on *measured zero
firings after N invocations*, never on opinion. The formulation that works, from my own records:
**"a gate nobody has seen fail is a ritual"** — so require each check to carry a *planted*
failure test proving it CAN fire, and a counter of real firings. Ceremony is then a number, not a
judgement.

### O2 — HIGH. The harness is itself the largest error source, and the design has no provision for
"the apparatus lied."

Measured, tonight, honestly: **my monitoring produced more false reports than the chip did.**
- `pgrep -f <pattern>` matched my own watcher's command line → I reported **"3 vivado procs"** when
  the answer was zero. Same bug twice more: two stale watchers armed at the wrong log files, and
  once it **killed the shell that was typing it** (exit 144).
- `PRIMITIVE_GROUP==FLOP_LATCH` does not exist in Vivado 2026.1 — the correct value is `REGISTER`,
  and a wrong value returns `{}` **with no error**. Six false zeros; I routed around it for four
  hours calling it "known broken."
- `systemctl --user is-active graphical-session.target` reads **inactive on a fully healthy
  desktop** under lightdm+Cinnamon. A liveness check built on it reports the desktop dead while
  the operator is using it — and the "fix" restarts the display manager and destroys their session.

FORGE *adds* apparatus: CI checks, scoped retrieval, a scaffolder, a drive cycle. Each is a new
silent-failure surface. **The document treats checks as things that catch errors, never as things
that produce them.**

⇒ **Requirement, not a suggestion: no automated check may report a passing zero without a planted
control in the same invocation.** If the control does not fire, the check reports NOT MEASURED, not
PASS. Tonight that exact rule is why a "0 failed units" reading meant anything, and why
`deskcheck.sh` probes a nonexistent display `:99` and refuses to act unless that probe fails.

### O3 — MEDIUM. "No model-to-model messaging" needs one clarification or it will be read too
broadly.

Reading another model's **committed artifact** is not messaging — it is reading the repo, which is
the permitted channel. As written, someone will interpret the prohibition as "don't read the other
reviewer's review," which destroys the proposer/reviewer protocol the design depends on.
⇒ State it as: *no live channel; committed artifacts are shared freely.*

### O4 — MEDIUM. Three claim grades is one more than gets used, and the middle one is where
uncomfortable things get parked.

Across ~11 hours and eight milestone documents I used **MEASURED vs NOT MEASURED** constantly and
it was load-bearing every time — it is the distinction that stopped me quoting a vectorless power
estimate as a wattmeter reading, and stopped me citing a simulation battery as silicon. The middle
grade (PROVISIONAL / POSTULATE) I used rarely, and **not once did it change a decision.**
⇒ Collapse to **MEASURED / NOT MEASURED**, plus an orthogonal **MODEL** tag for numbers that are
computed rather than observed. Two states you must choose between beat three that let you defer.

### O5 — MEDIUM. The acceptance gate is necessary but **not sufficient**, and what it misses is the
most valuable artifact the environment produces.

"A second worker ships from packet + one ticket with no verbal briefing" tests whether the *task*
transfers. It does not test whether the **traps** transfer — and tonight the traps were worth more
than the tasks. Four examples, each of which would have produced a confidently wrong result:
- `bringup.tcl` **silently overwrites the PL clock back to 5 MHz** — so the order is bringup
  *then* set-clock, and I did it backwards once; only a register readback caught it.
- JTAG TCK must sit **below** the fabric clock or the debug hub dies — and the debug hub is the
  only readout. At 5 MHz fabric with default 15 MHz TCK you lose all instrumentation, **and nothing
  about the failure looks like a clock problem.**
- A `.bit` file carries **no statement of its own timing requirement.** Program a 38 MHz design at
  100 MHz and it returns plausible numbers. The operating point lives in the repo, never in the
  silicon.
- `route_design -preserve` is the wrong flag for hold repair — `-preserve` preserves the routing
  that must change. It ran 168 s and changed nothing.

None of that is in a ticket. All of it is in failure logs.
⇒ **Add a TRAPS file to the kernel, and make the acceptance test: the second worker avoids a trap
they were never told about verbally.** That is the test that proves the environment carries tacit
knowledge, which is the actual thing being claimed.

### O6 — LOW, but say it once. The "two to three focused weeks" estimate has no stated basis.
Tonight I gave a 25–50 minute ETA for a routing job that took 3 h 40 m, because I read "overlaps
reached zero" as "routing done" without reading the phase list. **The estimate was wrong by 5×
and the cause was not optimism — it was quoting a number before reading the tool's own structure.**
Treat the three-week figure the same way: unbased until a stage is measured.

## 4. SIMPLER ALTERNATIVES

**S1 — Copy + diff instead of pin.** A pinned kernel creates an *upgrade obligation* and a
submodule/vendoring decision you are already unsure about. Alternative: copy the kernel into each
project and ship `forge diff`, which shows drift from upstream without forcing resolution. Drift
becomes **visible** rather than **prevented** — and visible drift is what you actually need, since
some drift is a project legitimately disagreeing with the kernel.

**S2 — `git worktree` per container instead of scoped MCP/RAG.** Tonight's isolation problem was
never retrieval; it was *me reading the wrong file*, and the fix was always a pointer in an
authority file. A worktree per container plus a search tool that refuses paths outside it gives
hard isolation with no retrieval infrastructure. Scoped RAG is a large build to solve a problem
that `cd` solves.

**S3 — The subtraction log IS the kernel's changelog.** Don't build a second artifact. A removal
is a commit with a `CUT:` prefix and a reason; `git log --grep=CUT:` is the standing log.

## 5. CUT LIST

**C1 — Cut "re-seed SPINE+GOAL+STATE from files each pass" (§2.6). This is the one thing in the
design that is already cruft.** Measured: my bell re-stated the full build identity — target name,
LUT count, FF count, DSP count, which build NOT to use — **every 30 minutes for 11 hours, ~20
times.** It never once changed a decision. What *did* work was a single line: *"the work order is
the authority; do the first task not done."* Re-seeding the spine every pass is ceremony that
feels like rigour; **a pointer to the authority file does the whole job at 5% of the cost.**
⇒ Keep: re-read the authority file. Cut: restating its contents in the loop prompt.

**C2 — Cut the name discussion.** FORGE is fine. The handoff asks what to call it; that question
cannot catch an error or move work.

**C3 — Cut the third claim grade** (see O4).

## 6. GAPS

**G1 — No "NOT MEASURED" state.** The most load-bearing rule I operated under tonight is *a failed
measurement is not a zero.* Nowhere in the summary is there a way for a check to say "I could not
look." Without it, every broken probe reads as a pass.

**G2 — No place for known tool defects.** `FLOP_LATCH` returning `{}` silently, `-preserve` being
wrong for hold, `write_bitstream` ignoring slack, VIO index-0 width truncation. These are not
project knowledge and not kernel rules; they are **vendor lies**, and they recur across projects.
That is exactly what a shared environment should carry, and there is no slot for it.

**G3 — Nothing about cost or noise on shared hardware.** Tonight `VIVADO_MAXTHREADS=1` was
mandatory because the operator's desktop lives in the same memory cgroup and `earlyoom` has vivado
in `--avoid` — so the kill lands on *his* applications. And "use the night" is permission to work,
not permission to be loud in someone's house. A multi-agent environment on shared hardware needs a
resource-courtesy section.

**G4 — No provision for the reviewer being wrong in the agreeable direction.** Tonight I reported a
single-run result to the operator as a confirmed finding — *"you were right, and it's dramatic"* —
**after writing "one sample is not a measurement" in my own script, in the same hour.** The repeat
gave 1 clean in 6; the finding evaporated. **A result that confirms the hypothesis you were just
handed gets reported faster than one that contradicts it.** The proposer/reviewer protocol assumes
the reviewer's bias is toward disagreement. Mine was toward agreement, and it was the operator's
challenge that exposed it. ⇒ The protocol needs a rule that *confirmations* require the same
replication as refutations.

## 7. OPEN CHOICES — my read

- **Is the goal right / over-building?** The goal is right. The risk is not over-building the
  *rules* but over-building the *machinery*: see O2 and S2. Rules cost a page; scoped retrieval and
  a scaffolder cost weeks and can fail silently.
- **Grade vocabulary:** neither. Collapse to MEASURED / NOT MEASURED + MODEL (O4).
- **Pin mechanism:** copy + `forge diff` (S1). For a bring-your-own-LLM edge, a submodule is a
  hostile dependency — an edge worker pasting into a chat window cannot resolve one.
- **Dogfood target:** the **mature** project, but **on a branch.** A throwaway cannot generate
  traps, and the traps are the environment's most valuable output (O5). A branch keeps a bad
  environment from damaging the thing that proves it.
- **Unattended autonomy:** **yes, with a hard gate on irreversible actions, and it is already
  proven.** Tonight ran ~11 hours unattended with the operator asleep and produced four silicon
  results, eight milestone documents and ~20 pushes. The gate held: a bitstream that failed hold
  was **not** programmed. But note the asymmetry — autonomy was safe because every *destructive*
  step needed a human, while every *measurement* ran free. That is the right line and the design
  already draws it.
- **Name one thing already cruft:** C1.

## 8. VERDICT

**PROCEED WITH CHANGES**, in this order:

1. Make the lean rule measurable: firing counters + a planted control per check; cut on zero
   firings, not on opinion. **(O1)**
2. Add the NOT MEASURED state and the planted-control requirement for every automated check.
   **(O2, G1)**
3. Add a TRAPS file to the kernel and make trap-avoidance part of the acceptance gate. **(O5)**
4. Cut the per-pass spine re-seeding; keep the authority-file pointer. **(C1)**
5. Collapse the grade vocabulary to two states plus a MODEL tag. **(O4)**
6. Add a slot for vendor-defect knowledge. **(G2)**

⚠ And hold the three-week estimate as unbased until one stage is measured — not because it is
pessimistic or optimistic, but because tonight I was 5× wrong on an ETA for the same reason: I
quoted before reading the structure. **(O6)**
