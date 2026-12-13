# Weekly usage review

For the session that runs the review, usually started by a scheduler on Saturday
morning with nobody watching. The prompt that starts it can be one line:

> Read `00_parent/docs/weekly-review.md` in the iClaw workspace and carry it out.

The same file covers the second half, when the user answers the report.

## What this is for

The user works across many projects and does not have time to notice their own
patterns or to look at what the checker says mid-work. Once a week a session reads
what happened, tells them what it saw, and proposes improvements they can approve all
of, some of, or none of. The report is the product. A week with nothing worth changing
is a normal result, and a short report that says so is a good one.

Read `docs/changing-the-plugin.md` first. Its terms for a usage review apply here: you
propose and do not apply, one week is weak evidence, and removing a rule that caused
friction is better than adding one.

## Part 1: the review run

1. **Gather.** Run `bash scripts/review_gather.sh` from the plugin folder. It writes
   `_reviews/<today>/inputs.md` in the workspace and prints the path. It takes a few
   minutes. Read the whole file. Read the previous report in `_reviews/` too, if there
   is one, so you know what was already proposed and what the user decided.
2. **Look closer where it pays.** The inputs cut each message short and hold nothing of
   what the sessions answered. When a pattern looks real, open the transcript or the
   project's session files and check it before you write it down. Cowork sessions are
   visible only through the session files their projects wrote; say so where it limits
   a conclusion.
3. **Write the report** to `_reviews/<today>/report.md`. The user reads it on a
   Saturday morning without this conversation, so lead with what they can act on.
4. **Prepare the plugin proposals** as commits (see below), then leave the repository
   on `main`.
5. **Stop.** Do not merge, bump the version, push, install, or edit any project's
   files. End with the closing message described below.

### The closing message

The user does not read the report every week. What they read is your last message, so
it carries only what you recommend:

- one line per proposal, numbered as in the report: what you would change, in plain
  words, with at most a clause of why;
- after those, anything only they can do, one line each, if there is any;
- the line that says how to answer, and the report's path.

Leave out the week's summary, the evidence, the checker findings and the skill counts.
Those stay in the report. When the user asks why a proposal was made, or asks for the
details, answer from the report then. If there is nothing to propose, say that in one
sentence.

### What to look for

- **Things asked for again and again.** The same instruction, correction or reminder
  typed in several sessions is something the user should not have to repeat. Say
  where it belongs: the plugin, one project's `CLAUDE.md`, or their own Claude memory.
- **Friction.** A session that stopped to ask something the files already answered, a
  rule the user overrode, a step they told a session to skip, a checker message that
  kept appearing.
- **What the week was spent on,** in a few lines per project, so the proposals have
  context. This is a summary, not a log.
- **The checker's findings.** List failures first, then advisories, grouped by project.
  This is where the user reads them.
- **Skills.** Anything unused for eight weeks is a retirement candidate under the
  change policy. A task the user did by hand several times might deserve a sentence in
  an existing skill, rarely a new one.
- **Housekeeping.** Sessions left unsealed for more than a week, large rebuildable
  folders, a review branch from an earlier week that was never answered.

### The report

Use this order. Leave a section out when it has nothing in it.

- **Summary:** three or four sentences. What the week looked like and how many
  proposals follow.
- **Proposals:** numbered from 1. For each: what was seen, with a count and where;
  what would change; whether it is additive or format-changing; and where the change
  is (a commit on the review branch, or "described only"). Keep each to a short
  paragraph.
- **Checker findings.**
- **Skill use.**
- **For you to do:** things only the user can do, such as updating Cowork or sealing
  an old session.
- **How to answer:** one line, for example "approve all", "approve 1 and 3", or
  "none".

Do not copy secrets into the report. If a message in the inputs contains a key, token
or password, leave it out and note only that it was there. Game text and personal
details from a project stay out as well.

### Proposals as commits

- Changes to the plugin go on a branch named `review/<today>`, cut from `main`, one
  commit per proposal. Start each subject with `review <today> #<n>:` so the number in
  the report finds the commit.
- Do not change the version or the changelog on the branch. Those are written once,
  at release, for the approved set.
- Keep the commits independent where you can, so approving one does not need another.
  Where two depend on each other, say so in the report.
- A format-changing proposal is described in the report and gets no commit until the
  user has approved that specific change.
- A change to a project's `CLAUDE.md` or memory, to the user's Claude settings, or to
  anything outside this repository is described only. Give the exact text so it can be
  applied in one step after approval.
- Run `bash scripts/release_check.sh` on the branch before finishing. It will block on
  the unchanged version; that one is expected. Anything else it reports goes in the
  report.
- Finish with `git checkout main`. The installed plugin is a separate copy, so the
  branch affects nothing until it is released.

If the previous week's branch is still there unanswered, do not stack a new one on it.
Mention it at the top of the report and cut the new branch from `main`.

## Part 2: when the user answers

The answer may come in any session, days later. Find the newest report in `_reviews/`
and its branch.

The user may ask first what is being suggested, or why. Give the recommendations in the
short form of the closing message, and the reasoning behind one only when they ask for
it.

- **"None":** delete the branch (`git branch -D review/<date>`) and add a line at the
  end of the report saying so.
- **Some or all:** on `main`, `git cherry-pick` the approved commits in order. Apply
  any approved "described only" items; for a project file, follow that project's own
  rules. Then bump `version` in `.claude-plugin/plugin.json`, add the changelog row,
  and run `bash scripts/release_check.sh` until it passes. Commit, and tag the commit
  `v<version>`. Delete the review branch.
  Add a line to the report: which numbers were approved, which were not, and the
  version released.
- **Pushing.** Approval of proposals is approval to release them, so push `main`
  with its tag (`git push origin main --follow-tags`) once the gate passes, then create the GitHub Release for the tag as
  `docs/changing-the-plugin.md` describes, unless the user said to hold. Never push with the gate
  failing.

After a push, Claude Code picks the release up by itself at its next launch when
auto-update is on for the `00_memory` marketplace. Cowork keeps its own copy; tell the
user which version to expect there so they can check its Plugins page.

A rejected proposal is information. Do not propose it again the next week unless the
evidence has changed, and say what changed if you do.
