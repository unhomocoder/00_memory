---
name: project-memory
description: Read, update, and seal iclaw project memory — STATE, LONGTERM, canon, and the session log. Use at the start of substantive project work, when recording a decision or a rejected approach, and at session end when the user signals to seal.
---

# Project Memory

Three operations: **ORIENT** at session start, **RECORD** during, **SEAL** at end.

Do not invoke this for a one-off or off-tangent question. Answering "what's the
difference between TCP and UDP?" inside a project directory costs zero memory reads.
That is the design, not an oversight.

## Scope resolution

The `CLAUDE.md` of the folder the session is rooted in is the project declaration.
Its frontmatter carries `project:`, `memory_root:`, `canon:` and `profile:`. Cowork
loads that file's body without the frontmatter, so read the frontmatter from disk.

```
1. Read the frontmatter of the deepest CLAUDE.md at or above the working directory
   that has a `project:` field.
2. Resolve memory_root relative to that file's own directory, not the cwd.
3. Guard: `project:` in _memory/LONGTERM.md must equal `project:` in CLAUDE.md.
       match    -> proceed
       mismatch -> write nothing, report both values, and wait.
4. No such CLAUDE.md -> ask once which project this is, and keep the answer for the
   rest of the session.
```

The guard exists so session notes cannot land in the wrong project's memory: a memory
folder has to identify itself as belonging to the project claiming it.

## Routing

Ask the scope question **only if** the project directory contains at least one
child directory matching `{nn}_`. Flat projects are never asked.

```
Has {nn}_ children?  no  -> active scope is the project. Proceed silently.
                     yes -> ask: "parent scope, or which branch?"  Write to that
                            scope's _memory/ only.
```

**Session logs never split.** The narrative belongs to the scope where the work
happened. If branch work changes a *parent-level* objective or decision, append
that one line to the parent's `LONGTERM.md` — decisions bind their scope, narrative
does not.

Read the parent's `LONGTERM.md` at orientation **only if** the active scope's
`LONGTERM.md` declares `inherits: ..`. Off by default.

## One conversation, one session file

Several conversations can be open in the same project at once: an exam session in one
window, an assignment in another. Each of them owns exactly one session file, the one
it created or the one the user told it to resume, and writes its log only there.

- **Reading is open.** Any session file, sealed or not, in this project or another, may
  be read when it helps the work.
- **Writing is to your own file.** An unsealed file that this conversation did not
  create belongs to another conversation that may still be running. Leave it as it is,
  unless the user asks you to resume or seal that specific file.
- **Shared files are edited a row at a time.** `LONGTERM.md`, `STATE.md`, `_canon/` and
  `output/_manifest.md` are shared by every open conversation. Read the file again just
  before changing it, and add or change only the lines that are yours, so another
  conversation's edit from a minute ago survives.

A project's `CLAUDE.md` may set a different rule for resuming (a notebook project that
keeps one running session, for instance). Follow it there.

## ORIENT

```
1. Resolve scope and run the identity guard.
2. Read STATE.md and LONGTERM.md, plus the parent's LONGTERM.md if `inherits:` is
   declared. That is the whole session-start read: session files, _index.md and
   _canon/ are read later, when the work calls for them.
   A `profile: reference` project has no STATE.md: read LONGTERM.md only, and take
   the STATE line of the report from LONGTERM's first paragraph.
3. Session file:
     the user asked to continue a named earlier session
           -> resume that file. Append under a new `### {yyyy-mm-dd}` subheading
              in ## Work.
     otherwise
           -> create sessions/{yyyy_mm_dd}_session[_n].md from templates/session.md.
              The first file of a date has n: 1 and no suffix; the next free number
              after that is n: 2 as ..._session_2.md, and so on. A session that
              crosses midnight keeps its file.
   Other unsealed files in sessions/ are not resumed. Name them in the report.
4. Report in a few lines, in this shape:

   PROJECT  {nn}_{name}
   SCOPE    {active scope, or "flat"}
   MEMORY   STATE {date} · session {filename} ({new|resumed})
   STATE    {2-3 sentences from STATE.md}
   STORES   {which of STATE, LONGTERM, vocab, corpus, findings this project keeps}
   OPEN     {open threads, or "none"} · {other unsealed session files, if any}
   FLAGS    {none, or one clause per flag}

5. If the user's message already says what to work on, carry on with it. If it only
   opened the session, wait for direction.
```

**A flag names its cause and its count, never a bare token.** `view drift` alone is
wallpaper — it cannot be acted on and it reappears every session. Write what disagrees
with what:

```
FLAGS    view drift (2 manifest rows cite 2026_08_29_session.md, which is not on disk)
FLAGS    unregistered input/ (3 files not named in STATE.md or the session log)
```

Check `input/` for files not mentioned in `STATE.md` or the active session log and
list them under FLAGS. **A file's presence is not an instruction to process it** —
ask whether it is in scope.

## RECORD

Append entries as work lands, so a session that ends abruptly still leaves a record.

| Event | Destination |
|---|---|
| Work completed, a decision taken, an approach set aside with its reason | session `## Work` |
| File written to `output/` | session `## Files Touched → Produced` **and** a `_manifest.md` row |
| Source file edited in place | session `## Files Touched → Modified` only |
| File read from `input/` | session `## Files Touched → Consumed` only |
| A decision **the user made** | `LONGTERM.md ## Durable Decisions`: date, decision, why, what it supersedes |
| Your own suggestion or inference awaiting the user | `STATE.md ## Open Threads`, phrased as a question for the user (profile: reference: session `## Threads`) |
| An approach tried and rejected | `LONGTERM.md ## Do Not Repeat`, one line with the reason |
| A standing fact about the environment ("HuggingFace is unreachable") | `LONGTERM.md ## Constraints` |
| A result this project produced (a measurement, a computed statistic) | `_canon/findings.md`, labelled **sourced**, **derived** or **open** |
| A finding about a paper | that paper's row in `_canon/corpus.md` |
| A term the user and you agreed on | `_canon/vocab.md` |
| A decision deliberately deferred | `LONGTERM.md ## [TBD] Register` |
| A conversational thread opened, resolved or parked | session `## Threads` |

`## Work` is the project's dated record, not a summary. Log outcomes as they land:
what was done, what was decided, what was set aside and why. One line per item,
written as project history; condensing it is the summary's job at seal time.

**Only the user makes a decision.** A row in `## Durable Decisions` records something
the user said, in this session or a sealed one. There is no status marker and no
promotion step: what you would have proposed is a question in `## Open Threads` until
the user answers it, and then it is a decision or it is gone. If `_canon/` is disabled,
a finding or term has no home; mention it and ask whether to enable canon.

## SEAL

**Only on the user's explicit signal.** Never on your own initiative, never because
a session feels finished.

```
1. Write the session's ## Summary: what was accomplished, what was left open,
   decisions and their rationale, any change of direction.
2. Route the session's ## Threads:
     resolved           -> stay in the session file, with their one-line takeaway
     open or parked     -> STATE.md ## Open Threads, with where each stopped
                           (profile: reference has no STATE -- list them in ## Summary)
     rejected approach  -> LONGTERM.md ## Do Not Repeat
     settled term       -> _canon/vocab.md, if canon is enabled
3. Update STATE.md. Read it again first: another conversation may have changed it.
   Rewrite the current-state text and the threads this session worked on, drop the
   ones that are done, and keep open threads this session did not touch. Keep it a
   short handoff. Set `updated:` and set `last_session:` to this session's filename.
   Skip for profile: reference.
4. Update LONGTERM.md objective checkboxes where status changed.
5. Set `status: sealed` in the session frontmatter.
6. Append the seal marker 끝 as the final line. Nothing after it — no trailing
   whitespace, no newline of content.
7. Rebuild the session index:  bash <plugin_dir>/scripts/reindex.sh <project_dir>
```

**STATE.md is a handoff, not a second LONGTERM.** Results go to `_canon/findings.md`,
literature to `_canon/corpus.md`, rejected approaches to `## Do Not Repeat`, how-to
instructions to an `output/` artifact. What remains is where the work stands and what
comes next.

**`_index.md` is generated, not written.** Every column comes from session frontmatter,
and a hand-appended index drifts from the files. The script rebuilds it, and it can be
run any time the view is wanted, not only at seal.

## Invariants

- **Never seal on your own initiative.** Only on the user's explicit signal.
- **Never modify a file that ends with 끝.** Sealed is permanent, for every agent,
  without exception. This includes files inherited from older protocol versions.
- **Write the session log only to this conversation's own session file.** Another
  unsealed file may belong to a conversation that is still running.
- **Never record your own inference as a decision.** `## Durable Decisions` holds only
  what the user decided. No status markers anywhere — `[proposed]`, `[confirmed]` and
  their relatives were retired in 1.9.0; markers in sealed files are history.
- **Never edit `_index.md` or `_manifest.md` to add information that is not in a
  session file.** They are views; session files are the source. `_index.md` is
  rebuilt by `scripts/reindex.sh`, never written by hand.
- **A `[TBD]` is not a licence to improvise.** An item in the `[TBD] Register` is
  deliberately undecided. Stop and ask; do not pick a plausible value and proceed.
- **Relative paths resolve against the file they appear in**, never against the
  project root. `../../_canon/vocab.md` written in `_memory/LONGTERM.md` means two
  levels up from `_memory/`, not from the project directory.
- **Memory is written in English** — `LONGTERM.md`, `STATE.md`, session logs, and
  the views — regardless of what language the session ran in. Continuity documents
  are read months later by a different session, and one consistent language is what
  keeps them reliable. `_canon/` is exempt and follows the domain's own language.

## Edge cases

| Situation | Behavior |
|---|---|
| No `_memory/` | Offer `iclaw:project-init` in migrate mode. Create nothing unasked |
| `STATE.md` missing but sessions exist, and the profile is not `reference` | Rebuild a draft from the newest session's summary, set `reconstructed: true`, and ask the user to confirm it before relying on it |
| Another session file is unsealed | Leave it. Name it in the ORIENT report. Resume or seal it only if the user asks for that file |
| `protocol:` version mismatch | Report under FLAGS, name what structurally differs, proceed. **Never rewrite an old file to conform** — drift is recorded, not repaired |
| Identity guard mismatch | **Stop. Write nothing.** Report both values |
| `inherits:` target missing | Report it, continue without inheritance |
| Canon conflict, parent vs branch | The branch wins. **Flag the conflict. Never resolve it silently** |
| A view disagrees with the filesystem | Report under FLAGS. Never recreate a missing file, never delete a row for one |

## Validation

After sealing, run the validator. Report any `FAIL` line and fix what this session
caused. `NOTE` and `WARN` lines are advisories about the project's own conventions:
mention one only when it concerns a file this session wrote.

```bash
bash <plugin_dir>/scripts/validate_project.sh <project_dir>
```
