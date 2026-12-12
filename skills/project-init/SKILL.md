---
name: project-init
description: Scaffold a new iclaw project, branch an existing project into a sub-project, or migrate an existing folder onto the iclaw protocol. Use when starting a new project, adding a nested sub-project or topic branch, or bringing an unmanaged folder under iclaw memory.
---

# Project Init

Creates the iclaw project structure. Templates live in this plugin's `templates/`
directory; copy and fill them rather than composing files from scratch.

## Modes

| Mode | When | Numbering |
|---|---|---|
| `new` | A project at the workspace root | Next `{nn}` among root siblings |
| `branch` | A sub-project inside an existing project | **Restarts at `01`** among that project's children |
| `migrate` | An existing unmanaged folder | Keeps its current name |

Ask which mode applies if it is not obvious from the request.

## Numbering

List sibling directories. **Exclude any whose name begins with `_` or `00_`** —
those are infrastructure, not projects. Add the folders inside the parent's `_archive/`
and the rows of the parent's branch table, so a number that was ever used is not given
out again after its branch is archived or removed. Take the highest two-digit prefix
among all of these, add 1, zero-pad to two digits. If there are none, use `01`.

In `branch` mode the scan is over the *parent project's* children, so a branch in a
project that has none is `01` regardless of the parent's own number.

## What to ask before writing

1. Project name (lowercase, underscores for spaces).
2. One paragraph: what this project is, and what "done" looks like.
3. Initial objectives, if any.
4. Enable `_canon/`? Default no, except for profile `course` (default yes, with
   `vocab.md` and `corpus.md`). Enable it when the project will accumulate domain
   reference that must be looked up mid-task. Ask **which shape**, since canon holds
   more than terminology: `vocab.md` for terms whose exact form is the point of
   recording them, `corpus.md` for a domain index — one row per source, with a stated
   entry threshold. `findings.md` for results the project itself produces. Any
   combination, or none.
5. Profile — what kind of project this is:

   | Profile | Use for |
   |---|---|
   | `research` | Open-ended research, continuous discussion of new approaches |
   | `course` | A course being taken now, or an exam being prepared for |
   | `reference` | A finished course or body of material kept for later review |
   | `engineering` | Building software |
   | `creative` | Fiction, worldbuilding |
   | `none` | None of the above |

How much to ask depends on where the request comes from.

- **Branching from a live session.** The conversation already holds the parent's goals,
  vocabulary and the reason for the branch. Draft the answers yourself, including the
  description and any rules for `## This project only`, and ask only for what the
  conversation does not settle.
- **A fresh conversation.** There is nothing to draw on, so ask the questions together,
  in one message.

Either way the confirmation gate below shows the user what will be written.

## Confirmation gate

**Print the full tree you are about to create and wait for explicit confirmation.
Create nothing before the user says yes.**

## What to write

In this order:

```
{nn}_{project_name}/
├── CLAUDE.md                  from templates/CLAUDE.md
├── _memory/
│   ├── LONGTERM.md            from templates/LONGTERM.md
│   ├── STATE.md               from templates/STATE.md    ← not for profile reference
│   ├── _index.md              from templates/_index.md
│   └── sessions/              empty
├── _canon/                    only if enabled
│   ├── vocab.md               from templates/vocab.md    ← if terminology
│   ├── corpus.md              from templates/corpus.md   ← if a domain index
│   └── findings.md            from templates/findings.md ← if own results
├── input/                     empty
└── output/
    └── _manifest.md           from templates/_manifest.md
```

Replace every `{placeholder}` — `{project_name}`, `{nn}`, `{yyyy-mm-dd}`. A file
that still contains `{` after writing is a defect.

The project owns its `CLAUDE.md`, and the template is a starting shape, not a contract.
Write `## Reader` and `## This project only` for this project: a filing-only branch needs
two sentences about the reader, a study project needs more, and a section with nothing
to say is left out. Two things should hold in every project. The file stands on its own,
because Cowork loads it without the parent's. And the body, not only the frontmatter,
says what kind of project this is and which `_canon/` files it keeps, because Cowork
does not load the frontmatter.

Set `CLAUDE.md` frontmatter: `project`, `memory_root: ./_memory`, `canon` (`none`
or `./_canon`), `profile`, `protocol: iclaw/1.0.0`.

**Do not create a session log.** That is `iclaw:project-memory`'s job, on the first
real session.

If the user already knows the project's usual lines of work (for a course: questions on
lectures, assignments, exam study, a final project), list them in one sentence under
`## This project only` so sessions name their files consistently. Leave it out otherwise;
lines of work are created as the work appears.

## Seeding

**Seed `LONGTERM.md` from the answers gathered above. Never leave an unfilled
template.** Write the purpose paragraph into `## What This Project Is` and each
objective as a `- [ ]` line. If the user supplied durable decisions, constraints, or
deferred items during the conversation, write those into their sections too.

An empty scaffold is a failure of this skill, not a neutral starting point — the
next session reads `LONGTERM.md` expecting to learn what the project is.

## Profile blocks

Append to `LONGTERM.md` after `## Constraints`:

| Profile | Sections |
|---|---|
| `research` | `## Corpus Conventions` |
| `course` | `## Course` (full name, instructor, term, exam dates, grading), `## Deliverables` (a table: item, due, status), `## Conventions` |
| `reference` | `## Material Map` (a table: folder, what it holds). Also **delete `## Objectives`** — nothing is ongoing — and create no `STATE.md` |
| `creative` | `## Cast`, `## World Rules` |
| `engineering` | `## Interfaces`, `## Conventions` |
| `none` | nothing |

A fact the user has not supplied is left out, never guessed: a `## Course` card with no
exam date says nothing about the exam date, or lists it in `## [TBD] Register`.

These hold **durable facts only**. Discarded ideas stay in session logs and never
graduate here — long-term memory is read every session and must stay lean.

## Branch mode — one extra step

Append a row to the **parent's** `LONGTERM.md` under `## Branches of this project`,
replacing the `_None._` placeholder on first use:

```
| Branch | Created | Status | Purpose |
|---|---|---|---|
| {nn}_{branch_name} | {yyyy-mm-dd} | active | {one-line purpose} |
```

The `Status` column is mandatory. `validate_project.sh` fails a row without one, and
fails an `active` row naming a directory that does not exist.

The branch is otherwise a complete, independent project. It gets its own memory,
its own `input/` and `output/`, and its own numbering space.

**Inheritance is opt-in and off by default.** Set `inherits: ..` in the branch's
`LONGTERM.md` frontmatter only if the user asks for the parent's long-term memory
to be read at every orientation.

**Canon in a branch:** default to disabled. The parent's `_canon/` already governs.
Create a branch `_canon/` only when the branch has terminology genuinely its own —
and note that on conflict the branch's canon wins, and the conflict must be flagged
rather than silently resolved.

## Retire mode — the counterpart to branch

A branch that is finished, abandoned, or folded into another does **not** lose its row.
The row is history, on the same argument as the manifest's never-delete rule.

Four statuses, and the difference matters:

| Status | Means | Typical case |
|---|---|---|
| `active` | Live now. The directory must exist | Work in progress |
| `dormant {yyyy-mm-dd}` | Inactive, expected to return | A course between terms |
| `complete {yyyy-mm-dd}` | Finished, with a closing record. Stays in place | A course that ended and is kept for review |
| `retired {yyyy-mm-dd}` | Over without being finished. Not coming back | An abandoned experiment |

`complete` is set by the close step in `iclaw:project-memory`, which writes the closing
record with the user; do not set it by hand.

**Ask which one applies. Never infer it from inactivity** — a branch with no sessions
this month may simply be a course that has not started.

1. Set the row's `Status` in the parent's `LONGTERM.md`.
2. Extend its `Purpose` cell with where the work went — a successor branch, an `output/`
   artifact, or "abandoned, nothing carried forward". A retired row that does not say
   what happened is worse than no row.
3. Set `status: archived` in the branch's own `LONGTERM.md` frontmatter.
4. **Never delete the directory** without explicit confirmation, and never as part of
   this operation. Retiring a branch is a bookkeeping act; removing its files is a
   separate decision the user makes.

If the directory is already gone when you find the row, say so and date the retirement
to the day you audited it, not to a date you inferred.

## Archive mode

Archiving takes a project out of the way without losing it. Use it when the user says a
project or branch should stop showing up: explored and set aside, finished, or merged
into another.

```bash
bash <plugin_dir>/scripts/archive.sh move <project_dir> "<where the work went, one line>"
```

The script moves the folder, whole, into its parent's `_archive/`, marks the parent's
branch row `archived {yyyy-mm-dd}`, records `status: archived`, the date, the original
path and the note in the project's own `LONGTERM.md` frontmatter, and rebuilds
`_archive/_index.md`. Nothing is deleted and no file inside the project is otherwise
changed. Use the script instead of moving the folder by hand, so the row and the index
never disagree with the folders.

- **Finished or set aside.** If the project was closed first (`iclaw:project-memory`,
  CLOSE), the archive records it as completed. Otherwise it records it as set aside,
  and does not refuse. When the user says a project is done and should be archived,
  offer the close step first; when they only want it out of the way, archive it.
- **The note says where the work went:** a successor branch, an artifact, "merged into
  `07_cont_engineering`", or "explored briefly, nothing carried forward". It is what a
  later session reads to decide whether the archive is worth opening.
- **It refuses while a session file is unsealed,** because another conversation may be
  using it. Tell the user which files are open and let them decide; sealing is theirs.
- **Confirm before archiving,** naming the folder. It is reversible, but it changes what
  every other session sees.
- **To bring one back:** `archive.sh restore <parent>/_archive/<project>`.
- **To see everything archived:** `archive.sh list <workspace_dir>`, or read the
  parent's `_archive/_index.md`.
- **Afterwards,** if the parent's `CLAUDE.md` or `LONGTERM.md` text points at the
  archived branch by path, update that sentence, and tell the user that the Cowork
  project for the folder, if there is one, has to be removed in the app.

`archived` is a fifth row status beside `active`, `dormant`, `complete` and `retired`. It says
where the folder is, not whether the work will return, so it needs no judgment about
the future.

## Migrate mode

**Create only what is missing. Never overwrite an existing `CLAUDE.md`.**

Report what was already present and what you added. If the folder has an older
memory convention (a `{name}_memory/` folder, dated memory files, a
`{name}_shared_vocab.md`), do not reformat or move anything — report what you found
and ask. Old sealed files are read-only forever.

## Self-check

Run the validator and report its output verbatim:

```bash
bash <plugin_dir>/scripts/validate_project.sh <project_dir>
```

Expected: `OK: <dir> conforms to iclaw/1.0.0`.

Fix every `FAIL` before telling the user the project is ready: a `FAIL` means something
the memory skills depend on is broken. `NOTE` and `WARN` lines are advisories. Mention
them in one line and leave them alone; a `NOTE` may name a file that must not be edited,
such as a sealed session log.
