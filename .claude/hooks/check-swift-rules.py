#!/usr/bin/env python3
"""Claude Code hook: checks the Swift an agent just wrote against AGENTS.md.

Runs after every Edit or Write. It looks only at the new text, so code that was
already in the file is never reported. Exit code 2 sends the message back to
Claude, which then fixes its own edit. It cannot undo or block the edit.

To allow a real exception, end the line with: // rule-ok: <reason>
"""
import json
import re
import sys

RULES = [
    (r"\bDispatch(Queue|Group|Semaphore|WorkItem|Source)\b",
     "No GCD. Use async/await, Task or an actor."),
    (r"\bObservableObject\b|@(Published|StateObject|ObservedObject|EnvironmentObject)\b",
     "Use @Observable, held with @State or read with @Environment(Type.self)."),
    (r"\bimport\s+UIKit\b|\bUIView(Controller)?Representable\b",
     "SwiftUI only. If SwiftUI has no way to do it, add // rule-ok: <reason>."),
]
# Storage types such as SwiftDataStore live in Packages/, so this is app code only.
STORE_NAME = (r"\b(class|struct|actor)\s+\w*Store\b",
              "Don't name it a Store. Name the view model after its view: HomeView -> HomeViewModel.")


def new_text(tool_input):
    parts = [tool_input.get("content"), tool_input.get("new_string")]
    parts += [edit.get("new_string") for edit in tool_input.get("edits") or []]
    return "\n".join(part for part in parts if part)


def main():
    tool_input = json.load(sys.stdin).get("tool_input") or {}
    path = tool_input.get("file_path") or ""
    if not path.endswith(".swift"):
        return 0

    rules = RULES if "/Packages/" in path else RULES + [STORE_NAME]
    problems = []
    for line in new_text(tool_input).splitlines():
        if re.search(r"//\s*rule-ok:\s*\S", line):
            continue
        code = re.sub(r'"(\\.|[^"\\])*"', '""', line).split("//")[0]
        if code.lstrip().startswith(("*", "/*")):
            continue
        problems += [f"- {line.strip()}\n  {why}" for pattern, why in rules if re.search(pattern, code)]

    if not problems:
        return 0
    print(f"Saidspend code rules broken in {path}:\n" + "\n".join(problems)
          + "\nFix these now. See AGENTS.md > Code rules.", file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main())
