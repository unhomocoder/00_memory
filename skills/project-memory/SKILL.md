---
name: project-memory
description: Read, update, and seal iclaw project memory — STATE, LONGTERM, canon, and the session log. Use at the start of substantive project work, when recording a decision or a rejected approach, at session end when the user signals to seal, and when the user says a project is finished.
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

## Lines of work

A project usually has more than one thing going on. A course has quick questions about
lectures, an assignment, exam study and a final project; a research branch may have a
prototype and a survey. Each of these is a line of work, and memory is kept per line so
that two of them can run side by side and each can be picked up later on its own.

- **A session file is named for its line of work:** `2026_12_14_final-exam.md`,
  `2026_12_14_assignment-3.md`. Take the name from what the user's first message is
  about: lowercase, hyphenated, four words at most, naming the work and not the day's
  topic. Reuse the name an earlier session or `STATE.md` already gives that work, so its
  files line up by name. If the message does not say what the work is, use `general`.
- **`STATE.md` has one section per open line of work,** under `## Lines of work`. Each
  says where that work stands, its open threads, and its latest session file.
- **Continuing a line of work is a new file with the same name.** A conversation that
  picks up exam study on a later day creates that day's `..._final-exam.md` and starts
  from the line's section in `STATE.md`. Earlier files of the same name are there to
  read when the detail is needed.
- **There is no fixed list.** The project's `CLAUDE.md` may name its usual lines; a new
  one is created whenever the work is new. A line that is finished has its section
  removed from `STATE.md` when the user says it is done; its session files stay.

Session files named `..._session.md` or `..._session_2.md` are the earlier form. They
are read like any other and never renamed.

## Archived projects

A project or branch that is not where a path, a branch row or the user says it is may
have been archived. That is ordinary, not an error.

- Look in the parent's `_archive/` folder, or read `_archive/_index.md` there, before
  saying something is missing. `archive.sh list <workspace_dir>` shows every archive.
- An archived project's memory, canon and output are complete and may be read like any
  other. Say in one line that it is archived, when, and whether it was completed or
  set aside (`archived_as:` in its `LONGTERM.md`, or the `Closed as` column of the
  index). A set-aside project's open threads were never resolved; read them that way.
- Relative paths inside an archived project's files were written from its original
  location, given by `archived_from:` in its `LONGTERM.md`; resolve them from there.
- Do not write to an archived project on your own account. Two cases, by what the user
  asks for:
  - **One piece of work there** (a late submission, a correction, an export): do it in
    place, without restoring. Output, manifest rows and the session file go where they
    would in a live project, and the project stays archived.
  - **Work resuming there:** restore it first (`iclaw:project-init`, archive mode).
- If it is in no `_archive/` either, then say it is missing, with where you looked.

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
           -> create sessions/{yyyy_mm_dd}_{work-name}.md from templates/session.md,
              with `work:` set to the same name (see Lines of work). If that file
              already exists it belongs to another conversation: add _2, _3, ...
              A session that crosses midnight keeps its file.
              If STATE.md has a section for this line of work, start from it.
   Other unsealed files in sessions/ are not resumed. Name them in the report.
4. Report in a few lines, in this shape:

   PROJECT  {nn}_{name}
   SCOPE    {active scope, or "flat"}
   WORK     {line of work} · session {filename} ({new|resumed})
   STATE    {2-3 sentences: the project's state, then this line's}
   STORES   {which of STATE, LONGTERM, vocab, corpus, findings this project keeps}
   OPEN     {this line's open threads, or "none"} · {other lines of work in
            STATE.md} · {other unsealed session files, if any}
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
| Your own suggestion or inference awaiting the user | This line's open threads in `STATE.md`, phrased as a question for the user (profile: reference: session `## Threads`) |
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
     open or parked     -> this line's section in STATE.md, with where each stopped
                           (profile: reference has no STATE -- list them in ## Summary)
     rejected approach  -> LONGTERM.md ## Do Not Repeat
     settled term       -> _canon/vocab.md, if canon is enabled
3. Update STATE.md. Read it again first: another conversation may have changed it.
   Rewrite this line of work's section under `## Lines of work` (where it stands,
   open threads, `Latest:` this session's filename), adding the section if it is
   not there yet. Leave other lines' sections as they are. Touch the project-wide
   text above them only if this session changed the project as a whole. Keep each
   section a short handoff. Set `updated:` and `last_session:`.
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

## CLOSE

Use this when the user says the project itself is finished: the course ended, the paper
went out, the experiment is done. Finished is a claim about the work, and it is separate
from archiving, which only moves the folder out of the way. A finished project may stay
where it is and keep being read.

The point of closing is that a reader months later can tell what was achieved and what
was left, without guessing from a `STATE.md` that still lists open work. So go through
what is open with the user, once, in a single message, and record their answers:

- **Open threads** (every line's section in `STATE.md`): each one is either closed, or
  kept with the words "left open at close" and one line on why. Whether a thread is
  really done is the user's call; propose a reading where the files make it clear, and
  ask about the rest.
- **Objectives** in `LONGTERM.md`: tick the ones met; mark the others "not done at
  close" instead of leaving a bare unticked box.
- **`[TBD]` rows:** leave them, with "undecided at close" in the `Waits on` cell.

Then add this section to `LONGTERM.md`, after `## Objectives`:

```markdown
## Closing Record

- **Closed:** {yyyy-mm-dd}, stated by the user.
- **Outcome:** {the result in the user's terms: a grade, a submission, a finding, "stopped; reason"}
- **Final deliverables:** {paths under output/, or what was submitted and where}
- **Left open at close:** {threads and objectives not finished, or "nothing"}
- **Worth reusing:** {what a later project might come back for, or "nothing noted"}
```

Use the user's words for the outcome and do not fill a line from inference; "not
stated" is a valid entry. Rewrite `STATE.md`'s opening text as one paragraph saying the
project is closed and pointing at the record. Then mark it:

```bash
bash <plugin_dir>/scripts/archive.sh complete <project_dir>
```

That sets `status: complete` and `completed:` in the frontmatter and marks the parent's
branch row. It refuses only when the record is missing. Sealing this session is still
the user's separate signal.

A closed project is not locked. If work resumes, start a session as usual, add a dated
line under the record saying it was reopened, and set `status: active`.

Afterwards, ask whether the project should also be archived, and do nothing if the
answer is no. Archiving without closing is fine too: the archive then records the
project as set aside (`iclaw:project-init`, archive mode).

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
| `status: complete` in `LONGTERM.md` | The project is finished. Read `## Closing Record` at orientation and say so in the report. Work may continue only as a reopening (see *CLOSE*) |
| A branch row or a path names a folder that is not there | Check the parent's `_archive/` first (see *Archived projects*) |
| A view disagrees with the filesystem | Report under FLAGS. Never recreate a missing file, never delete a row for one |

## Validation

After sealing, run the validator. Report any `FAIL` line and fix what this session
caused. `NOTE` and `WARN` lines are advisories about the project's own conventions:
mention one only when it concerns a file this session wrote.

```bash
bash <plugin_dir>/scripts/validate_project.sh <project_dir>
```
