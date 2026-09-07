# Workflow — Baytna Lifecycle

> PROJECT → PHASE → TASK → SESSION → CHECKPOINT
> This file defines HOW work is organized. It is not project memory.

## Phases (P0–P5)

- P0 Planning — docs/planning (done)
- P1 Foundation — shell, tokens, widgets, data scaffolding
- P2 Vertical Slice — auth → workspace → home → add → operations
- P3 Analytics+Filters
- P4 Settings/Members/Categories
- P5 Notifications/Reports + Share Intent + Polish
No new phases unless project genuinely requires them.

## Tasks

- Each phase = 2–5 tasks max. One clear objective + Definition of Done per task.
- No micro-tasks. If a task has no verifiable DoD, merge it.

## Sessions

One session = one coherent task.
- CONTINUE: same task, iteration on same implementation, debugging same task.
- NEW recommended: task completed, domain changes substantially, context noisy/large, clean context improves reliability.
- Never new session just for message/token count.

## Plans

- Path: `.agent/plans/P{N}-{short-name}.md`
- Create only when phase is complex enough. Contains: Objective, Scope, Tasks, Dependencies, Validation, DoD.

## Checkpoints

- Path: `.agent/checkpoints/P{N}-{short-name}.md`
- Create when PHASE completes. Contains: objective, completed work, files changed, decisions, problems/solutions, validation, remaining work, next phase. Distilled only.

## STATE

- Path: `.agent/STATE.md` — update after each meaningful task. Keep short: phase, task, status, blockers, next step. Never a log.

## Memory

- Canonical: `baytna/BEYTNA_MEMORY.md` — durable knowledge only. Update only on durable discovery.
- ADRs stay in `family-budget-app/ADR.md`. `.agent/DECISIONS.md` is for future decisions only.

---

## Context Retrieval (selective, not everything)

### 1. CONTEXT FIRST — start of every task:
1. Read `.agent/STATE.md` (always)
2. Read `BEYTNA_MEMORY.md` only as needed (skim, don't load all)
3. Identify current Phase + Task
4. Retrieve ONLY docs relevant to that Task
5. Inspect actual code relevant to the Task

### 2. Retrieval bundle per task:
```
STATE
+ relevant MEMORY excerpt (not whole file)
+ relevant DECISIONS (if any)
+ relevant PLAN / CHECKPOINT (if exists for this phase)
+ relevant project docs (one or two of DESIGN.md / SCREENS.md / ADR.md / PLAN_BUILD.md / schema.sql)
+ actual source code (lib/... relevant files)
```
Do NOT load unrelated domains.

### 3. Code is source of truth:
If docs and code disagree → inspect code, verify behavior, do not blindly follow old docs. Record discrepancy only if it matters for future work.

---

## Domain Routing (classify, don't fragment)

Classify information when useful:
- Design / UX → DESIGN.md, SCREENS.md, prototype-mono.html
- Data / Backend → schema.sql, ADR.md
- App Shell / State → PLAN_BUILD.md §3, lib/core, lib/state
- Features → SCREENS.md + lib/features/*
- Testing → test/*
- Infrastructure → Supabase config, ADR.md

Do NOT create a Markdown file per domain. Use existing docs as source of truth.

---

## Information Promotion (not every message)

Promote ONLY when durable:
- Confirmed requirement, important decision, architectural constraint, important technical discovery, reusable debugging lesson, completed milestone

Destination:
- Durable project knowledge → `BEYTNA_MEMORY.md`
- Future decision → `.agent/DECISIONS.md`
- Current status → `.agent/STATE.md`
- Phase summary → `.agent/checkpoints/P{N}-*.md`

Do NOT promote: casual discussion, rejected ideas, temporary thoughts, large tool outputs, conversation filler.

---

## Avoid Context Bloat

Never:
- Copy conversation history into Markdown
- Copy large terminal outputs into memory
- Re-read every project doc every session
- Duplicate same info across multiple files
- Load completed phase history unless relevant

## Session Continuity

New session resumes from:
```
.agent/STATE.md + relevant MEMORY + relevant plan/checkpoint + current code
```
No previous conversation required.

---

## Operational Rules (automatic workflow)

### 1. START OF SESSION
- Read `.agent/STATE.md` → identify current Phase + Task.
- Retrieve only context relevant to that Task (per Retrieval bundle above).
- Inspect relevant code before making changes. Do not load everything.

### 2. DURING WORK
- Keep session focused on current Task. Do not switch to unrelated work.
- When a requirement/decision/constraint/discovery becomes confirmed → save to correct location (Memory / DECISIONS / STATE). Do not save temporary chat details.

### 3. TASK COMPLETION
- Verify implementation + run relevant checks (`flutter analyze` / tests).
- Update `.agent/STATE.md` (phase, task, status, blockers, next step).
- Keep session open if next task is tightly connected; otherwise recommend new session.

### 4. PHASE COMPLETION
- Verify phase + run checks.
- Update `STATE.md`.
- Update `BEYTNA_MEMORY.md` only with durable knowledge.
- Create `.agent/checkpoints/P{N}-{short-name}.md` (distilled, no conversation copy).
- Mark phase complete, identify next phase. Do NOT auto-start new session.

### 5. NEW SESSION HANDOFF
When recommending new session, provide short handoff:
- Current Phase, Completed work, Important decisions, Current blockers, Exact next Task
New session must continue from files alone.

### 6. MEMORY MAINTENANCE
- Keep `BEYTNA_MEMORY.md` concise. Update only when durable knowledge changes, not every task.

### 7. PLANS
- For complex phase: create `.agent/plans/P{N}-{short-name}.md` before implementation. Keep focused on that phase. Mark complete when done. No plans for trivial work.

### 8. DEBUGGING
- Use current code as primary evidence. Retrieve only relevant history. Do not load entire context. Preserve discovery only if reusable.

### 9. BOUNDARIES
- Do not create unnecessary sessions, files, phases, or docs. Do not force fixed levels. Do not duplicate existing docs.

---
*Hierarchy: Code/Runtime → Tests → STATE → Docs → DECISIONS → MEMORY → Conversation*
*Five areas integrated: Memory (.agent/BEYTNA_MEMORY.md) → State (STATE.md) → Planning (plans/) → Phases/Tasks (P0–P5) → Sessions/Checkpoints (checkpoints/)*
