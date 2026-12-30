#!/usr/bin/env python3
"""Stage the Markdown for the Zensical site build.

Usage: bin/fm-docs-stage.py
Fills .site-docs/ (the docs_dir in zensical.toml) with docs/ and with every
Markdown file that a staged page links to, so relative Markdown links work on
the site. A file outside docs/ goes below repo/, without leading dots, because
the build skips hidden directories.
A link to any other file outside docs/, or to a directory, becomes a GitHub URL.
Each staged page gets the dates of its last and first commit in its front
matter, which the theme shows below the page. This needs the full Git history.
The tracked files are not changed.
"""
import os
import re
import shutil
import subprocess

GITHUB = "https://github.com/timo-reymann/my-firstmate/blob/main/"
SOURCE = "docs"
STAGE = ".site-docs"
LINK = re.compile(r"(\]\()([^)\s#]*)(#[^)\s]*)?([^)]*\))")


def staged_path(source):
    """Return the path below STAGE for a repository file."""
    if source.startswith(SOURCE + "/"):
        return source[len(SOURCE) + 1:]
    return "/".join(["repo"] + [part.lstrip(".") for part in source.split("/")])


def with_dates(source, text):
    """Add the Git dates of source to the front matter of text."""
    log = subprocess.run(
        ["git", "log", "--follow", "--date=format:%-d %B %Y", "--format=%ad", "--", source],
        capture_output=True, text=True, check=True,
    ).stdout.splitlines()
    if not log:
        return text
    dates = "git_revision_date_localized: %s\ngit_creation_date_localized: %s\n" % (log[0], log[-1])
    if text.startswith("---\n"):
        return "---\n" + dates + text[4:]
    return "---\n" + dates + "---\n\n" + text


def rewrite(source, match, pending):
    target = match.group(2)
    if not target or "://" in target or target.startswith(("mailto:", "/")):
        return match.group(0)
    path = os.path.relpath(os.path.realpath(os.path.join(os.path.dirname(source), target)))
    if path.startswith(".."):
        return match.group(0)
    if os.path.isfile(path) and (path.endswith(".md") or path.startswith(SOURCE + "/")):
        if path.endswith(".md"):
            pending.append(path)
        link = os.path.relpath(staged_path(path), os.path.dirname(staged_path(source)) or ".")
    else:
        link = GITHUB + path
    return match.group(1) + link + (match.group(3) or "") + match.group(4)


def main():
    os.chdir(os.path.realpath(os.path.join(os.path.dirname(__file__), "..")))
    shutil.rmtree(STAGE, ignore_errors=True)
    shutil.copytree(SOURCE, os.path.join(STAGE))
    pending = [
        os.path.join(root, name)
        for root, _, files in os.walk(SOURCE)
        for name in files
        if name.endswith(".md")
    ]
    done = set()
    while pending:
        source = pending.pop()
        if source in done:
            continue
        done.add(source)
        with open(source, encoding="utf-8") as handle:
            text = handle.read()
        staged = os.path.join(STAGE, staged_path(source))
        os.makedirs(os.path.dirname(staged), exist_ok=True)
        with open(staged, "w", encoding="utf-8") as handle:
            text = LINK.sub(lambda match: rewrite(source, match, pending), text)
            handle.write(with_dates(source, text))


if __name__ == "__main__":
    main()
