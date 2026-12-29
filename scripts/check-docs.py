#!/usr/bin/env python3
"""Checks that every function and method has docs: what it does, each parameter, and what it returns.

    python3 scripts/check-docs.py            every file in the repo
    python3 scripts/check-docs.py --staged   only what is about to be committed, as the pre-commit hook does

Tests are left out: their names say what they check. How to write the docs in each language: docs/code-docs.md.
"""
import ast, re, subprocess, sys

SWIFT = re.compile(r"^\s*(?:@\w+(?:\([^)]*\))?\s+|[a-z]+(?:\([a-z]+\))?\s+)*?func\s+([^\s(<]+)")
GO = re.compile(r"^func\s+(?:\([^)]*\)\s*)?(\w+)")
SHELL = re.compile(r"^\s*(?:function\s+)?(\w+)\s*\(\)\s*\{")


def git(*args):
    """Runs a git command, and stops the check if it fails.

    Args:
        args: The command's own arguments, such as "ls-files".

    Returns:
        What the command printed.
    """
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def is_checked(path):
    """Decides whether a file's functions need docs.

    Args:
        path: The file's path in the repo.

    Returns:
        True for code that is not a test.
    """
    return path.endswith((".swift", ".go", ".sh", ".py")) and not path.startswith("Tests/") \
        and not path.endswith("_test.go")


def split(text):
    """Splits a parameter list at its commas, but not at those inside brackets or strings.

    Args:
        text: The list, without its own brackets.

    Returns:
        The parts that are not empty, trimmed.
    """
    parts, depth, quoted, start = [], 0, False, 0
    plain = text.replace("->", "  ")
    for at, letter in enumerate(plain):
        if letter == '"':
            quoted = not quoted
        elif not quoted and letter in "([{<":
            depth += 1
        elif not quoted and letter in ")]}>":
            depth -= 1
        elif not quoted and letter == "," and depth == 0:
            parts.append(text[start:at])
            start = at + 1
    return [part.strip() for part in [*parts, text[start:]] if part.strip()]


def bracketed(text, start):
    """Finds the text between a round bracket and the one that closes it.

    Args:
        text: The code to look in.
        start: Where the opening bracket is.

    Returns:
        The text between the two, and the position after the closing one.
    """
    depth = 0
    for at in range(start, len(text)):
        depth += {"(": 1, ")": -1}.get(text[at], 0)
        if depth == 0:
            return text[start + 1:at], at + 1
    return text[start + 1:], len(text)


def swift_signature(text):
    """Reads a Swift function's parameters, and whether it returns something.

    Args:
        text: The code from the function's name on.

    Returns:
        The parameters' names as the function's body uses them, and True if it returns a value.
    """
    inside, end = bracketed(text, text.index("("))
    names = [part.split(":")[0].split()[-1].strip("`") for part in split(inside)]
    result = re.match(r"\s*(?:async\b|throws\b(?:\([^)]*\))?|rethrows\b|\s)*->\s*(\S+)", text[end:])
    return names, bool(result) and result[1] not in ("Void", "()")


def go_signature(text):
    """Reads a Go function's parameters, and whether it returns something.

    Args:
        text: The code from the function's name on.

    Returns:
        The parameters' names, and True if it returns a value.
    """
    inside, end = bracketed(text, text.index("("))
    return [part.split()[0] for part in split(inside)], not text[end:].lstrip(" ").startswith("{")


def comment_above(lines, number, marker):
    """Collects the comment directly above a function. Attributes such as @ViewBuilder can sit between them.

    Args:
        lines: The file's lines.
        number: The index of the function's line.
        marker: What a comment line starts with.

    Returns:
        The comment's text without the markers, or an empty string.
    """
    above, found = number - 1, []
    while above >= 0 and lines[above].strip().startswith("@"):
        above -= 1
    while above >= 0 and lines[above].strip().startswith(marker) and not lines[above].startswith("#!"):
        found.insert(0, lines[above].strip()[len(marker):])
        above -= 1
    return "\n".join(found)


def problems(docs, names, returns, listed, result):
    """Compares a function's docs with its signature.

    Args:
        docs: The text of the docs.
        names: The parameters that must be described.
        returns: Whether it returns a value.
        listed: A pattern for one described parameter, with NAME in place of its name.
        result: A pattern for the description of what it returns.

    Returns:
        What is missing, in words.
    """
    if not docs.strip():
        return ["no docs"]
    missing = []
    if re.match(r"\s*(?:- )?(?:Parameters?|Returns|Args|Arguments)\b", docs):
        missing.append("no description")
    missing += [f"no docs for the parameter {name}" for name in names
                if name != "_" and not re.search(listed.replace("NAME", re.escape(name)), docs, re.M)]
    if returns and not re.search(result, docs, re.M):
        missing.append("nothing about what it returns")
    return missing


def check_python(path, text):
    """Checks a Python file.

    Args:
        path: The file's path, for error messages.
        text: What is in it.

    Returns:
        The line, name and problems of each function whose docs are not complete.
    """
    try:
        tree = ast.parse(text, path)
    except SyntaxError as error:
        return [(error.lineno, "this file", [f"can't be read, {error.msg}"])]
    found = []
    for node in ast.walk(tree):
        if not isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef)):
            continue
        a = node.args
        names = [x.arg for x in [*a.posonlyargs, *a.args, a.vararg, *a.kwonlyargs, a.kwarg] if x]
        names = [name for name in names if name not in ("self", "cls")]
        returns = any(isinstance(x, ast.Return) and x.value is not None for x in ast.walk(node))
        missing = problems(ast.get_docstring(node) or "", names, returns, r"^\s+NAME: \S", r"^Returns:\n\s+\S")
        found.append((node.lineno, node.name, missing))
    return [entry for entry in found if entry[2]]


def check_lines(path, text):
    """Checks a Swift, Go or shell file.

    Args:
        path: The file's path, whose ending gives the language.
        text: What is in it.

    Returns:
        The line, name and problems of each function whose docs are not complete.
    """
    lines, found = text.split("\n"), []
    pattern = SWIFT if path.endswith(".swift") else GO if path.endswith(".go") else SHELL
    for number, line in enumerate(lines):
        match = pattern.match(line)
        if not match:
            continue
        code = "\n".join([line[match.start(1):], *lines[number + 1:number + 40]])
        if "(" not in code:
            continue  # Not a function, only text that starts like one.
        if pattern is SWIFT:
            names, returns = swift_signature(code)
            missing = problems(comment_above(lines, number, "///"), names, returns,
                               r"^\s*- (?:Parameter )?NAME: \S", r"^\s*- Returns: \S")
        elif pattern is GO:
            names, returns = go_signature(code)
            missing = problems(comment_above(lines, number, "//"), names, returns, r"^\s*- NAME: \S", r"^ Returns: \S")
        else:
            # A shell function does not declare its parameters or its output, so only the description can be checked.
            missing = problems(comment_above(lines, number, "#"), [], False, "", "")
        if missing:
            found.append((number + 1, match[1], missing))
    return found


def main(staged):
    """Prints every function whose docs are not complete.

    Args:
        staged: Whether to check only the files about to be committed, as they are staged.

    Returns:
        The exit status: 1 if anything is missing, otherwise 0.
    """
    if staged:
        paths = git("diff", "--cached", "--name-only", "--diff-filter=d", "-z").split("\0")
    else:
        paths = git("ls-files", "-z").split("\0")
    count = 0
    for path in filter(is_checked, paths):
        # The staged copy can differ from the one on disk.
        text = git("show", f":{path}") if staged else open(path, encoding="utf-8").read()
        check = check_python if path.endswith(".py") else check_lines
        for line, name, missing in check(path, text):
            print(f"{path}:{line}: {name}: {', '.join(missing)}")
            count += 1
    if count:
        print(f"\n{count} function(s) need docs. How to write them: docs/code-docs.md")
    return 1 if count else 0


if __name__ == "__main__":
    sys.exit(main("--staged" in sys.argv[1:]))
