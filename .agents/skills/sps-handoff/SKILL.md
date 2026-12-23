---
name: sps-handoff
display-name: Saidspend Handoff
description: Use in the Saidspend iOS app when the user asks for a handoff or a progress update, or wants to stop for now. Updates PROGRESS.md with where the project stands and what's next in simple words, then every GitHub issue as in progress, to do or done.
---

# Saidspend Handoff

Update `PROGRESS.md` at the root of the checkout this session is in, so someone who has been away can see in a minute what is finished, where the project is and what comes next. Issues and PRs come from GitHub, never from memory.

## Steps

1. Read the old `PROGRESS.md`, if there is one, for its "Updated" time and what was decided next.
2. Get the issues with their status on the Saidspend board, and the PRs:

   ```sh
   gh issue list --state all --limit 1000 --json number,title,url,state,stateReason,closedAt,projectItems \
     --jq 'sort_by(.number)[] | "\(.projectItems[0].status.name // "Not on the board") | \(.state) \(.stateReason) \(.closedAt // "") | [#\(.number)](\(.url)) \(.title)"'
   gh pr list --state open --json number,title,url,closingIssuesReferences
   ```

3. Work out what's next from what the user last decided, in this chat, project memory or the old file. Drop it once GitHub shows it's done.
4. Rewrite the file in the format below, with every issue in exactly one group.
5. Reply with the file's full path and, in a line or two, what changed since the old file.

## Which group

- **Done:** the issue is closed. If it was closed as not planned, add "(not planned)".
- **In progress:** the issue is open, and the board says In Progress or an open PR closes it. Add the PR's link. An open PR with no issue goes here too, marked "(PR, no issue)".
- **To do:** every other open issue.

If the board and GitHub disagree, such as a closed issue still marked Todo, follow these rules and mention it in the reply. Don't change the board.

## Format

```markdown
# Saidspend progress

Updated: <date, time and time zone>

**Where we are:** <one or two sentences: what the app can do today, and what was just finished or is being built>

**Next:** <the one thing the user decided to do next, with its link, or "not decided yet">

**After that (suggested):** <one or two items>

## In progress (<count>)
- [#N](<url>) <what it does, in a few words>

## To do (<count>)
- [#N](<url>) <what it does, in a few words>

**No tickets yet:** <screens in docs/PRODUCT.md that aren't in `Saidspend/Features/`>

## Done (<count>)
[#N](<url>), [#N](<url>)
```

- Keep it to one short page, about 30 lines. Leave out anything the user doesn't need to know or act on.
- Use simple words: features and screens, not code, file or type names. Shorten issue titles.
- To do: what's next comes first. Done: links only, on one line, newest closed first.
- Never call a feature finished while its tickets are open, and never write a suggestion as a decision.
- An empty group says "Nothing".

## Rules

- Project items only. Leave out the conversation, how the session worked (branches, worktrees, tools), test runs and advice, unless the user asks for them.
- Don't commit, push, stash or tidy anything, and don't change any issue. `PROGRESS.md` is ignored by git.
