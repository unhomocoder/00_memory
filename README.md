# iclaw

Project memory and governance protocol for Claude Code and Cowork.

Three on-demand skills replace always-resident governance Markdown. The design
premise: `CLAUDE.md` is the only file loaded on every prompt, so it stays short
and states no protocol — it points at skills, which load only when invoked. An
off-tangent question costs zero memory tokens.

| Skill | Use when |
|---|---|
| `iclaw:project-init` | Starting a project, branching one, or migrating a folder onto the protocol |
| `iclaw:project-memory` | Session start, recording a decision, session end |
| `iclaw:project-artifacts` | Before writing any file to `output/` |
| `iclaw:digest` | A short faithful summary of any source: TL;DR, key points, action items, open questions |
| `iclaw:handoff` | A self-contained block to paste into a new chat, built from LONGTERM, STATE and the session's threads |
| `iclaw:recap` | Takeaway, threads, settled and open points for one thread or the session, read from the session file's `## Threads` |

Four skills were retired on 2026-12-12 for lack of use and sit in `retired/skills/`, where
they are not loaded: `define`, `paper-digest`, `rerender`, `walkthrough`. Moving a folder
back to `skills/` restores it.

The reading skills work with no project folder. Inside an iclaw project they also log the
source as Consumed and add a `_canon/corpus.md` row.

**Each project owns its `CLAUDE.md`.** `templates/CLAUDE.md` is a starting shape. A
project keeps the working-folder and memory pointers and the safety rules, and writes
its own description, `## Reader` paragraph and project-only rules. There is no generated
block and nothing is hash-checked in it. The session modes block (`>>L`, `>>ko`) was
removed in 1.17.0: asking in plain words does the same job, and `>>` at the start of a
chat line is rendered as a quote.

**Lines of work.** A session file is named for the work it belongs to
(`2026_12_14_final-exam.md`), and `STATE.md` keeps one section per open line of work.
There is no fixed list; a project may name its usual ones in `CLAUDE.md`. Files named
`..._session.md` are the earlier form and are never renamed.

**Concurrent conversations.** Several conversations can be open in one project. Each
writes its log to its own session file only; reading any memory is allowed; shared files
(`LONGTERM.md`, `STATE.md`, canon, the manifest) are edited a row at a time. See
`iclaw:project-memory`, *One conversation, one session file*.

**Shared reader rules.** `templates/reader-rules.md` is the single source for the rules every
reading skill follows (idea before term, plain wording without changing the claim, keep
numbers and warnings). Each skill carries an inlined copy stamped with its hash. After
editing the template run `bash scripts/reader_rules.sh sync`; before a release,
`bash scripts/reader_rules.sh check` must print `OK`.

## Project shape

```
{nn}_{project_name}/
├── CLAUDE.md              short, project-owned
├── _memory/
│   ├── LONGTERM.md        curated big picture      ─┐ read every
│   ├── STATE.md           handoff, rewritten       ─┘ session start (none for profile reference)
│   ├── _index.md          generated view
│   └── sessions/          one file per conversation, named for its work, sealed with 끝
├── _canon/                opt-in, on demand: vocab.md, corpus.md, findings.md
├── input/
├── output/
└── {nn}_{branch}/         same structure, recursive
```

## Kinds of project

`profile:` in `CLAUDE.md` and `LONGTERM.md` says what kind of project this is, and
decides which sections `LONGTERM.md` carries and whether `STATE.md` exists.

| Profile | Use | Memory |
|---|---|---|
| `research` | Open-ended research | STATE + LONGTERM; `_canon/` usually on |
| `course` | A course being taken, or an exam being prepared | STATE + LONGTERM with a course card and deliverables; `_canon/` on |
| `reference` | A finished course kept for review | LONGTERM only, with a material map |
| `engineering`, `creative`, `none` | As named | STATE + LONGTERM |

`STATE.md` is a short handoff, updated at every seal. `LONGTERM.md`
holds what binds future work — decisions the user made, open [TBD] items, Do Not Repeat,
constraints. Results go to `_canon/findings.md`, loaded on demand. There are no status
markers: a decision is a row only once the user has made it. Rationale in
`docs/specs/2026-10-07-memory-kinds-and-marker-removal.md`.

## The leading underscore

It carries four distinct meanings. Only the first is enforced by tooling, and an agent
that infers the second from the first will treat `_canon/` as infrastructure it may
reorganize.

| Meaning | Applies to |
|---|---|
| Excluded from `{nn}` numbering | any `_`- or `00_`-prefixed directory |
| Protocol-owned durable storage | `_memory/`, `_canon/` |
| Generated view; the filesystem is authoritative | `_index.md`, `_manifest.md` |
| Out of band, not a project | `_seed_*/`, `_archive/` |

Relative paths written inside `_memory/` and `_canon/` files resolve **against the file
they appear in**, never against the project root. `validate_project.sh` checks this.

## Validate

```bash
bash scripts/validate_project.sh <project_dir>
```

Exit 0 conforming; exit 1 with one `FAIL:` line per violation. Three severities:

| | Meaning |
|---|---|
| `FAIL` | Something the memory skills depend on is broken. Sets exit 1 |
| `NOTE` | An advisory, or a finding on a file that must not be edited (sealed, or under `_memory/legacy/`). Report it; do not act on it. Exit unaffected |
| `WARN` | A target exceeded, not a rule broken |

`FAIL` is kept for what the skills read or write by a fixed rule: the profile and its
required memory files, the identity guard, `끝` sealing, the templates' own unfilled
placeholders, retired status markers, a `CLAUDE.md` that defers to a parent, a `canon:`
declaration that disagrees with the filesystem, canon paths that do not resolve, and an
`active` branch row with no directory.

Layout and naming are a project's own business and are `NOTE`s: a missing `input/` or
`output/`, output file names that differ from the pattern (one line with a count, since
existing files are never renamed), a view without its stamp, a session filename without
a date. The session-start read budget stays a `WARN`.

## Versions, run folders and clearing space

A new version of an artifact is made by copying the previous file and editing the copy,
not by writing it out again; within a session the current version is edited in place
until the user has used it. Run folders (virtual environments, caches, copied
workspaces) go in `work/`, not `output/`. See `iclaw:project-artifacts`.

```bash
bash scripts/debloat.sh <project_dir>            # report only
bash scripts/debloat.sh <project_dir> --apply    # remove rebuildable folders
```

It scans `output/` and `work/` only, removes only what can be rebuilt (`.venv`,
`__pycache__`, `node_modules` and similar), lists superseded versions without deleting
them, and never touches `_memory/`, `_canon/` or `input/`.

## Archiving a project

```bash
bash scripts/archive.sh complete <project_dir>
bash scripts/archive.sh move <project_dir> "<where the work went>"
bash scripts/archive.sh restore <parent>/_archive/<project>
bash scripts/archive.sh list <workspace_dir>
```

`move` puts the folder, whole, in its parent's `_archive/`, marks the parent's branch row
`archived <date>`, records the date, original path and note in the project's `LONGTERM.md`
frontmatter, and rebuilds `_archive/_index.md`. It refuses while a session file is
unsealed. Nothing is deleted. Sessions are told that a project missing from its usual
place may be archived, and to look there before reporting it missing. Numbering counts
archived branches, so a number is never reused.

Finished and archived are separate. When the user says a project is done,
`iclaw:project-memory` goes through the open threads and objectives with them and writes
a `## Closing Record` in `LONGTERM.md`; `complete` then marks the project and its parent
row `complete <date>` and leaves the folder in place. Archiving afterwards records the
project as completed; archiving without it records it as set aside. The checker fails a
project marked complete that has no closing record, and checks nothing about whether the
record is right.

## Changing and releasing the plugin

`docs/changing-the-plugin.md` is the policy: additive changes versus format-changing
ones, how a usage review proposes changes, and how skills are kept or retired.

```bash
bash scripts/release_check.sh          # gate: run before every release
bash scripts/skill_usage.sh [days]     # how often each skill was invoked (default 56 days)
bash scripts/review_gather.sh [days]   # collect a week's inputs for the usage review (default 7 days)
```

The gate passes only if the version changed and has a changelog row, the scripts and
skills are well formed, and no live project fails that passed under the released
version. To have Claude Code take releases by itself, set `"autoUpdate": true` on the
`00_memory` entry under `extraKnownMarketplaces` in `~/.claude/settings.json`. Cowork
keeps its own copy and is updated from its Plugins page.

`docs/weekly-review.md` is the brief for the weekly usage review: a scheduled session
reads the week, writes a report to `_reviews/<date>/` in the workspace (outside this
repository, because it holds the user's own words), and prepares each plugin proposal as
one commit on a `review/<date>` branch. Nothing is released until the user answers.

## Rebuild a session index

```bash
bash scripts/reindex.sh <project_dir>
```

`_memory/_index.md` is a view over `sessions/`, rebuilt from session frontmatter. It is
not maintained by hand and is not tied to sealing — run this whenever the view is
wanted.

## Changing a skill

**There is no live-edit shortcut.** Installed plugins run from a *cache copy*, not from
this directory, and the refresh is version-gated. Editing a `SKILL.md` here changes
nothing until all seven steps (0–6) are done. One command per line: Windows PowerShell
5.1 has no `&&`, and chaining these is a parser error there.

```bash
# 0. git status --short must be EMPTY. An untracked file is not in the package,
#    and every command below will report success without it.
git status --short
# 1. edit skills/<name>/SKILL.md; if templates/reader-rules.md changed, run
#    bash scripts/reader_rules.sh sync   (and check must print OK)
# 2. bump "version" in .claude-plugin/plugin.json   ← without this, step 4 is a no-op
# 3. commit and push — the marketplace resolves from the git remote, not this folder
git add -A
git commit -m "..."
git push
# 4. refresh Claude Code
claude plugin marketplace update 00_memory
claude plugin update iclaw@00_memory
# 5. restart the session — the skill registry binds at session start
# 6. refresh Cowork: in the Claude desktop app, open the 00_memory marketplace,
#    refresh it, then Update the plugin. Cowork mirrors plugins from the app's own
#    registry, never from the cache in step 4, and nothing re-ingests on its own.
```

**Do not remove and re-add the plugin when Update looks inactive.** Steps 4 and 6 are
the whole update path and they work — 1.8.0 installed this way, matching commit
`0546ce8`. See *Never remove the plugin in order to update it* below for why removal is
the more expensive road.

Skipping step 2 is the failure that bites hardest: every command reports success,
`claude plugin list` shows the plugin enabled, and the session silently keeps running
the previous version.

## Verify what is actually loaded

`~/.claude/plugins/installed_plugins.json` names the live copy, its version, **and the
git commit it was built from**. That is the only check that cannot lie — `claude plugin
list` reports enablement, not version, and the cache directory lists every version ever
installed.

```bash
cat ~/.claude/plugins/installed_plugins.json
```

```json
"iclaw@00_memory": [{ "version": "1.8.0",
                      "gitCommitSha": "0546ce872d6a9299d1967674bb6d43d3c4706b13" }]
```

Match that SHA against `git log -1 --format=%H`. If they agree, the running plugin is
this working tree. If they disagree, step 2 or step 3 was skipped.

## Never remove the plugin in order to update it

Updating is steps 0–6. Removing and re-adding is not a stronger version of that — it is
a different operation with its own failure mode, and it is how an afternoon gets lost.

Three registries hold this marketplace, and a removal that clears only some of them
looks successful and reverts:

| Registry | File / surface | Cleared by |
|---|---|---|
| CLI runtime | `~/.claude/plugins/known_marketplaces.json` | `claude plugin marketplace remove 00_memory` |
| CLI declarative | `~/.claude/settings.json` → `extraKnownMarketplaces` | hand-editing that file |
| Account | claude.ai → Settings → Plugins | **the web app only** |

`extraKnownMarketplaces` is declarative: Claude Code reconciles the runtime registry
against it at startup, so `marketplace remove` deletes the entry, reports success, and
the next launch re-clones it. Observed 2026-09-08 — the plugin record emptied at
15:44:28 and `marketplaces/00_memory` was re-cloned at 15:51:59, with `settings.json`
the only remaining file naming it.

The account-level entry is the one the desktop app checks when it says a plugin is
*already added*. Removing it from the desktop app has not worked here; removing it from
the **web** did.

Order, if you must remove: web first, then `extraKnownMarketplaces`, then
`marketplace remove`, then delete the on-disk copies, then restart both apps.

## Old versions in the cache are normal

`~/.claude/plugins/cache/` is additive — every installed version stays. Only the path in
`installed_plugins.json` is live; the rest are inert and safe to delete.

```bash
ls ~/.claude/plugins/cache/00_memory/iclaw/
```

One directory is **not** inert bookkeeping: `~/.claude/plugins/cache/iclaw/` holds
1.0.0–1.6.0 from before the 1.7.1 marketplace rename. That marketplace no longer exists,
so nothing can ever refresh or remove them. Delete the directory.

## Docs

- `docs/starting-a-new-project.md` — **start here.** You copy nothing out of this
  folder; `iclaw:project-init` writes the scaffold

- `docs/specs/2026-08-28-iclaw-protocol-v3-design.md` — the protocol
- `docs/plans/2026-08-28-iclaw-plugin-implementation.md` — build plan
- `_archive/` — superseded v2.0.0 governance corpus
