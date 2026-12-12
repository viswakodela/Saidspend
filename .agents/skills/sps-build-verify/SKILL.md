---
name: sps-build-verify
display-name: Saidspend Build & Verify
description: Use in the Saidspend iOS app after finishing a code change, before calling a task done, committing, pushing or raising a PR, and whenever asked to build, verify, or run its tests. Full suite, fix new failures, report.
---

# Saidspend Build & Verify

The gate every Saidspend change passes before the session ends: the full build and the entire test suite are green, or there is an exact report of what is red, what was tried, and what decision is needed.

## When it runs

- **At the end of a unit of work**: when a code change is finished and about to be called done, staged, committed, pushed, or turned into a PR. This is a closing ritual, not a per-edit hook. During multi-step implementation, use quick builds or targeted test runs for feedback; the full gate runs once, when the work is complete.
- **On direct asks**: "verify", "run the tests", "make sure it builds".
- Not for docs-only changes, questions, or discussion: no app code changed, no gate.

## The one command

Run the **Test** command from [AGENTS.md › Build and test](../../../AGENTS.md#build-and-test), from the root of the checkout or worktree this session is in.

- It is the CLI twin of ⌘U: it builds the app and runs the whole test plan, the app target plus every local package.
- Never call a narrower run "verified". A build without tests, or a single test target, is not this gate.
- A warm run takes about 30 s. A cold run (first build, wiped DerivedData) takes minutes: use a long timeout and say so in the report.
- If the simulator it names is missing from `xcrun simctl list devices available`, use the closest available iPhone simulator and flag the substitution in the report.

## Definition of done (strict)

Done = the command ends `** TEST SUCCEEDED **` with zero failures. The suite has no flaky tests ([docs/TESTING.md](../../../docs/TESTING.md)), so any failure after a change is assumed new until proven otherwise.

When something fails:

1. Compile error → fix it, re-run.
2. Test failure → for each failing test, decide whether this session's change causes it. Fix the code, or the test if the test itself is wrong. Re-run.
3. Environmental (missing simulator, needs a real device) → report, don't fix.
4. A failure that was already red before the session started → report it, don't chase it, unless asked.
5. At most 3 fix-and-rerun cycles per distinct failure. Still red after that → stop and report: the failing test, what was tried, the suspected cause, and the decision needed.
6. Never paper over red: no deleting or skipping tests, no weakening an expectation, no `#if 0`, not without an explicit yes from the user.

## Boundaries

- Follow [AGENTS.md › Working agreements](../../../AGENTS.md#working-agreements) and [Git worktrees](../../../AGENTS.md#git-worktrees): this gate never commits, pushes or opens a PR by itself.
- The build writes only to DerivedData and gitignored folders. If it would touch anything else in the repo, stop and ask first.

## What this gate does not prove

- Voice (`SpeechAnalyzer`) and Foundation Models only run on a real device, or a simulator on a Mac with Apple Intelligence on. A green run elsewhere does not prove them. When voice code changed, say "voice changes not device-verified" in the report.
- Layout, dark mode, Dynamic Type, haptics: compile-only here; the user tries those on device.

## Report (always end with this)

- **Result:** GREEN / RED
- **Tests:** N passed / N failed (name each failure)
- **Fixed this session:** … (or "nothing needed")
- **Caveats:** pre-existing reds, simulator substitution, device-only paths.

For build-time *performance* questions, the `xcode-build-*` skills are the better tool; this gate is about correctness.
