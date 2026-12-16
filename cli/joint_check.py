"""Finds Luau lines that are likely to break when R15 avatars switch to AnimationConstraint joints.

    python cli/joint_check.py src/

Standard library only. Exit code: 0 = nothing found, 1 = lines to look at, 2 = bad path.
Keep the rules in step with src/JointCheck.luau (both are tested on tests/fixture.luau).
"""
import re
import sys
from pathlib import Path

ADVICE = {
    "motor-check": "New avatar joints are not Motor6Ds. Also accept AnimationConstraint.",
    "c0-write": "Writing C0 or C1 errors on an AnimationConstraint. Set joint.Transform instead (see RigPose). "
                "Fine if this is a Weld or your own Motor6D.",
    "c0-read": "AnimationConstraint has no C0 or C1. Use joint.Attachment0.CFrame or joint.Attachment1.CFrame. "
               "Fine if this is a Weld or your own Motor6D.",
    "attachment-move": "Moving a rig attachment makes Roblox rebuild the rig. Set joint.Transform instead (see RigPose).",
    "ragdoll": "Avatars already have BallSocketConstraints. A ragdoll that swaps Motor6Ds for them needs rewriting.",
}

ASSIGN = r"\s*(?:=(?!=)|[*+\-/]=)"
TOKENS = re.compile(
    r"--\[(=*)\[.*?(?:\]\1\]|\Z)"      # long comment
    r"|\[(=*)\[.*?(?:\]\2\]|\Z)"       # long string
    r"|--[^\n]*"                       # comment
    r"|\"(?:\\.|[^\"\\\n])*\"?|'(?:\\.|[^'\\\n])*'?|`(?:\\.|[^`\\\n])*`?",
    re.S,
)
ATTACHMENT = re.compile(r"(?:RigAttachment.*|Attachment[01])\.(?:CFrame|Position|Orientation)" + ASSIGN)
C_WRITE = re.compile(r"\.C[01]" + ASSIGN)
C_READ = re.compile(r"\.C[01]\b")
MOTOR = re.compile(r"(?:IsA|OfClass|WhichIsA)\s*\(?\s*[\"']Motor6D[\"']|ClassName\s*[=~]=\s*[\"']Motor6D[\"']")
SOCKET = re.compile(r"Instance\.new\s*\(?\s*[\"']BallSocketConstraint[\"']")


def without_comments(source):
    """Blanks out comments but keeps strings and line numbers."""
    def replace(match):
        text = match.group()
        return re.sub(r"[^\n]", " ", text) if text.startswith("--") else text
    return TOKENS.sub(replace, source)


def rule_for(line):
    if ATTACHMENT.search(line):
        return "attachment-move"
    if C_WRITE.search(line):
        return "c0-write"
    if C_READ.search(line):
        return "c0-read"
    if MOTOR.search(line) and "AnimationConstraint" not in line:  # naming both means it already handles both
        return "motor-check"
    return None


def scan(source):
    """Returns sorted (line number, rule, text) tuples."""
    clean = without_comments(source.replace("\r\n", "\n"))
    lines = clean.split("\n")
    found = [(n, rule_for(line), line.strip()) for n, line in enumerate(lines, 1) if rule_for(line)]
    if "Motor6D" in clean:
        found += [(n, "ragdoll", line.strip()) for n, line in enumerate(lines, 1) if SOCKET.search(line)]
    return sorted(found)


def main(argv=None):
    argv = sys.argv[1:] if argv is None else argv
    if any(a in ("-h", "--help") for a in argv):
        print(__doc__)
        return 0
    paths = [Path(p) for p in argv]
    if not paths or not all(p.exists() for p in paths):
        print(__doc__, file=sys.stderr)
        return 2
    files = []
    for path in paths:
        files += [path] if path.is_file() else sorted(p for p in path.rglob("*") if p.suffix in (".lua", ".luau"))
    total, rules = 0, set()
    for file in files:
        for number, rule, text in scan(file.read_text(encoding="utf-8", errors="replace")):
            print(f"{file}:{number}: {rule}: {text[:120]}")
            total += 1
            rules.add(rule)
    for rule in sorted(rules):
        print(f"\n{rule}: {ADVICE[rule]}")
    print(f"\n{total} line(s) to look at in {len(files)} file(s)")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main())
