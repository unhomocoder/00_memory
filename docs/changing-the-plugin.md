# Changing the plugin

For whoever edits this repository: the user, a session working on the plugin, or a
scheduled review that proposes changes. The plugin is expected to change often. What
keeps frequent change safe is that a project never has to know which version is
installed, and this file says how to keep that true.

## Why projects do not need to keep up

A project's files record only `protocol: iclaw/1.0.0`. Skills are read fresh in each
session, so new behaviour arrives without any project file being touched. That works
only while every version can still read what earlier versions wrote. So:

- **A new version reads every old file.** An older form stays valid for as long as files
  in that form exist: `_session` filenames, a `STATE.md` without `## Lines of work`, an
  archive made before `archived_as:` existed.
- **Old files are not rewritten to match.** Sealed session files never change. Other
  files move to a new form only when a session next writes them for its own reasons.
- **A missing optional thing means "the older form", not an error.** New fields,
  sections and folders are optional when introduced.

## Two kinds of change

**Additive.** Wording, a reason, a clearer instruction; a new skill, script, optional
field or section; a check made looser; an advisory added. These can go in a routine
batch.

**Format-changing.** Anything that makes an existing project file invalid, changes
where something is written or what it is named, removes a field or section a skill
reads, turns an advisory into a failure, or removes a skill. These need the user's
explicit approval for that specific change, a stated path for existing projects (usually
"old form keeps working"), and a line in the changelog's Migration column. If old files
can no longer be read, the protocol number changes too; that has not been needed yet.

If it is unclear which kind a change is, treat it as format-changing.

## Proposing changes from a usage review

A review that reads the user's sessions and proposes improvements works under these
terms. `docs/weekly-review.md` is the working brief for that session.

- **Propose, do not apply.** Each proposal says what was observed (with counts or
  examples), what would change, and which kind of change it is. Nothing is released
  without the user's answer.
- **One commit per proposal,** on a branch, so the user can approve all, some or none
  and the approved set can be released as it stands.
- **A pattern seen in one week is weak evidence.** Say how often and in how many
  projects. A rule added for one occasion becomes a constraint on every later session;
  prefer removing or loosening a rule that caused friction over adding a new one.
- **Report the checker, do not nag sessions with it.** Run `validate_project.sh` over
  the live projects and list the advisories in the report. That is where the user reads
  them; sessions mention only failures in files they wrote.
- **Do not edit project files as part of a plugin change.** A project's `CLAUDE.md`
  and memory belong to that project.

## Skills: which to keep

Skills cost little while unused, but each one is a description every session reads and
a file someone has to keep correct. The aim is a small set that is used, not a growing
one.

- **Core:** `project-memory`, `project-artifacts`, `project-init`. The protocol depends
  on them; usage does not decide their fate.
- **Optional:** everything else. `scripts/skill_usage.sh` shows how often each was
  invoked in the last eight weeks, by a session or typed by the user.
- **Retiring.** An optional skill with no use in eight weeks is a candidate, and the
  review proposes it; the user decides. Retiring moves the folder from `skills/` to
  `retired/skills/`, where it is not loaded, with a changelog row. Nothing is deleted,
  and moving it back restores it. A skill another skill refers to by name needs that
  reference removed in the same change.
- **Before adding one,** check whether a sentence in an existing skill or in a
  project's `CLAUDE.md` would do. A new skill is justified when the task recurs, has a
  product with a shape worth fixing, and is not something a capable model does well
  unprompted.
- **The count is partial.** It covers transcripts on this machine. Cowork sessions are
  not included, so ask the user before retiring something they may use there.

## Releasing

```bash
bash scripts/release_check.sh
```

Run it before every release and release only when it passes. It checks that the version
changed and has a changelog row, that scripts and skills are well formed, that the
shared reader rules are in sync, and that no live project fails which passed under the
version already released. A project that failed before is reported but does not block.

Then: commit, tag the commit `v<version>`, and push `main` with its tag:

```bash
git tag -a v1.22.0 -m "iclaw 1.22.0 — <summary>"
git push origin main --follow-tags
gh release create v1.22.0 --verify-tag --title "iclaw 1.22.0 — <summary>" --notes-file <notes.md>
```

The GitHub Release carries the notes: what changed and what existing projects need to
do, taken from the new changelog row, then the commits since the previous tag. Write the
notes to a temporary file outside the repository. `gh` is the GitHub CLI; on this machine
it is at `C:\Program Files\GitHub CLI\gh.exe` if the shell does not find it by name. If
it is missing or not signed in, push anyway and tell the user the Release was not created.

Every version has a tag, so `git checkout v1.19.0` or GitHub's Tags page gives the plugin
as it was at that release. Installs take a release only when `version` in
`.claude-plugin/plugin.json` changes, so a push without a bump reaches nobody. With
auto-update on, Claude Code picks the release up by itself at the next launch. Cowork
keeps its own copy and is updated from its Plugins page.

Pushing is the user's decision each time unless they have said otherwise for that run.
