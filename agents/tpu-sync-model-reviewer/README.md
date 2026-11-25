# `tpu-sync-model-reviewer`: Adversarial C++ ↔ Lean Model & Sync Auditor

`tpu-sync-model-reviewer` is a read-only adversarial review subagent for [`tpu_sync/formal_verification/`](../../tpu_sync/formal_verification/) (`TpuSyncVerify`). Where [`tpu-sync-lean-helper`](../tpu-sync-lean-helper/README.md) uses the Lean models to answer C++ questions and check C++ diffs, `tpu-sync-model-reviewer` works in the opposite direction: **it audits the Lean models, theorem statements, coverage tables, and docs against the shipping `tpu_sync/` C++ code** to catch defects that Lean's kernel cannot check.

---

## When to Run It

1. **Upstream Sync / Re-Pin Audit (`Sync` mode)**: After merging upstream `main` and re-pinning `tpu_sync/formal_verification/`, before committing. Audits every `MODIFIED`/`FAIL` anchor from `resolve_anchors.py --diff <old> <new>`, every edited `.lean` and `docs/` file, and unchanged sibling C++ functions for silent assumption shifts.
2. **Gate-1 Spec Skeleton Audit (`Gate-1` mode)**: When adding or expanding a Lean model, *before* writing `Invariant.lean` / `Progress.lean` proofs. Reviews `Model.lean` + `Traces.lean` (`decide` replays + mutants) + `sorry`-stubbed top-level theorem statements so proof effort is never spent on a flawed `step` or weak `Safe`.
3. **Full Module / Pre-Commit Audit (`Full` mode)**: Before committing or exporting changes under `tpu_sync/formal_verification/`.

---

## Blocking Rubric (Four Angles)

| Angle | What It Checks | Blocking Examples (`HIGH` / `MEDIUM`) |
|---|---|---|
| **1. C++ Transcription & Lock Scopes** | `Model.lean` models shipping C++ only (`conventions.md` §"Describe the code as it is"); at most one lock scope per `Ev` (§"One lock scope per event"); transitive callers/callees on syncs | Candidate fix or policy toggle in `Model.lean`; unlocked callback/wait window folded into one atomic `Ev`; C++ key/helper change invalidating a sibling assumption |
| **2. Assumptions & Non-Vacuity** | Every `none` guard in `step` is runtime-enforced in C++, restricted via `sysRestricted`, or documented as `A_k`; `Safe` is caller/hardware-observable; `trace_*` and `mutant_*` are non-vacuous | Silent precondition in `step`; ghost-counter internals leaked into `Safe`; weakened public theorem signature; `mutant_*` that passes `Safe` or models shipping C++ |
| **3. Test-Pairing & Coverage Honesty** | Every `(test, trace)` in `Coverage.paired` matches the actual GTest/pytest stimulus, refusal path, and transport mode; `unaccounted = []`; doc tables match `.lean` counts | Cross-`uuid` refusal paired to a same-`uuid` branch; out-of-scope Peregrine test paired into a TCP-only model; whitebox `*TestPeer` call not moved to `notReplayable` |
| **4. Proof, Heartbeat & Deliverable Hygiene** | `lake build` (`maxHeartbeats = 20000`, `0` warnings), `resolve_anchors.py --check`, `TpuSyncVerify.top_level_axiom_gate`, shared combinator reuse, and `tpu_sync/formal_verification/` self-containment | `set_option maxHeartbeats` on a `theorem`; missing headline theorem in `top_level_axiom_gate`; duplicated multi-field state literals; stray line citations or fork-only (`findings/`, `agents/`, `notes/`) references |

---

## Setup & Invocation

1. **Via `agents.json` discovery**: Register this repository's `agents` directory (`"entries": [{ "path": "agents" }]` in `agents.json`) and invoke `@tpu-sync-model-reviewer` or `invoke_subagent` with `TypeName: "tpu-sync-model-reviewer"`.
2. **Ad-hoc in any session**: Have the main agent read [`config.yaml`](config.yaml) and register `tpu-sync-model-reviewer` on the fly with `define_subagent`, then launch it with `invoke_subagent` on the target diff or module list. An ad-hoc reviewer defined without write tools has **no shell**: it can read files but cannot run `git diff`, `lake build`, `resolve_anchors.py`, or `run_lean.sh`, so its report is from reading only. In that case the caller must run the build and anchor check, hand the reviewer the diff text, and treat any "builds green" or "mutation survives" statement in the report as unverified reasoning. Granting write tools gives it a shell but also edit tools; the read-only rule then rests on the prompt alone.

### Example Prompts

- **Sync audit**:
  > Run `tpu-sync-model-reviewer` in `Sync` mode on the uncommitted re-pin from `<old>` to `<new>`.
- **Gate-1 skeleton audit**:
  > Run `tpu-sync-model-reviewer` in `Gate-1` mode on `TpuSyncVerify/Transfer/Reshard/Receive/{Model,Traces}.lean` and the stubbed `Safe` / `can_settle` statements before we start `Invariant.lean`.

---

## Layout

```text
agents/tpu-sync-model-reviewer/   # fork-only; never referenced inside tpu_sync/formal_verification/
├── README.md                     # Overview, 4-angle blocking rubric, and invocation guide
├── agent.json                    # Declarative subagent manifest
└── config.yaml                   # Read-only subagent system prompt, rubric, and tool allowlist
```
