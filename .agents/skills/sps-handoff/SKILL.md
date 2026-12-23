---
name: sps-handoff
display-name: Saidspend Handoff
description: Use in the Saidspend iOS app when Viswa asks for a handoff, wants to stop for now, or is about to clear, compact or switch sessions. Writes PROGRESS.md so the next session can carry on.
---

# Saidspend Handoff

Write `PROGRESS.md` at the root of the checkout or worktree this session is in. Replace the old one.

Git and GitHub stay the shared record. This note holds only what they can't show: what was half done, what was decided in chat, and what already failed.

## Steps

1. Run `git status`, `git branch --show-current`, `git log --oneline -5` and `git stash list`. Take facts from these, not from memory.
2. Write the file in the format below. Keep it under 40 lines, in short plain sentences.
3. Say in one line that it's ready, and give its full path.

## Format

```markdown
# Handoff: <date and time>

**Branch:** <name>  **Worktree:** <full path>  **Issue or PR:** <#N or none>
**Tests:** GREEN / RED / not run since the last change

## Goal
<one or two sentences>

## Done
- <what works now, with file names>

## Not finished
- <what is half done, and where it stopped>

## Decided
- <decision, and why>

## Tried and didn't work
- <what, and why it failed>

## Needs Viswa
- <question or something to try on a device, or "nothing">

## Next step
<the one thing to do first>
```

## Rules

- Never write "GREEN" unless the full Test command passed after the last code change.
- Mark a guess as a guess.
- No keys, tokens or passwords.
- A decision that should last also belongs in `docs/DECISIONS.md`. Say so, and ask before adding it.
- Don't commit, push, stash or tidy anything. `PROGRESS.md` is ignored by git.
