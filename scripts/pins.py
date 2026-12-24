#!/usr/bin/env python3
# Copyright 2026 James Trefry
# SPDX-License-Identifier: MIT
"""Keep a repo's pinned rattle-* libraries together.

CI builds each repo with libraries pinned to commits. Run this from the repo
whose pins you want, or name its folder:

    pins.py update [folder]   move every pin to its library's current main
    pins.py check [folder]    say whether the pinned commits fit together

They fit when every pin is on its library's main, and is at least as new as
the commit that each other pinned library was itself tested with. That takes
seconds, and needs no compiler. It cannot see that a newer library broke an
older one, so it notes each library that was tested with older commits.
It also fails when README.md says how to clone the libraries, and leaves out
one that MODULE.bazel needs: a newcomer's first build would stop there.
"""

import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

COMPILER = "anthropics/rattle"
# Where a repo may list its pins.
LISTS = [".github/workflows/test.yml", ".github/actions/rattle/action.yml"]
PIN = re.compile(r"(repository: *(\S+)\n\s*ref: *)([0-9a-f]{40})\b")


def git(*args, folder=None):
    where = ["-C", str(folder)] if folder else []
    return subprocess.run(["git", *where, *args], capture_output=True, text=True)


def read_pins(text):
    return {repo: commit for _, repo, commit in PIN.findall(text)}


def pin_list(folder):
    for name in LISTS:
        path = folder / name
        if path.is_file() and len(read_pins(path.read_text())) > 1:
            return path
    sys.exit(f"{folder} pins no libraries")


def short(repo):
    return repo.split("/")[-1]


class Libraries:
    """The history of each library's main, without its files."""

    def __init__(self, repos, scratch):
        self.folders = {repo: Path(scratch) / short(repo) for repo in repos}
        with ThreadPoolExecutor() as pool:
            list(pool.map(self.clone, repos))

    def clone(self, repo):
        done = git("clone", "-q", "--bare", "--filter=blob:none", "--single-branch",
                   "--branch", "main", f"https://github.com/{repo}", str(self.folders[repo]))
        if done.returncode:
            sys.exit(f"could not read {repo}: {done.stderr.strip()}")

    def main(self, repo):
        return git("rev-parse", "main", folder=self.folders[repo]).stdout.strip()

    def contains(self, repo, newer, older):
        """Whether `newer` is `older` or was built on it."""
        return git("merge-base", "--is-ancestor", older, newer,
                   folder=self.folders[repo]).returncode == 0

    def tested_with(self, repo, commit):
        """The pins that `repo` had at `commit`."""
        for name in LISTS:
            shown = git("show", f"{commit}:{name}", folder=self.folders[repo])
            if shown.returncode == 0 and read_pins(shown.stdout):
                return read_pins(shown.stdout)
        sys.exit(f"could not read what {short(repo)} {commit[:7]} was tested with")


def check(pins, libraries):
    problems, notes = [], []
    ours = {repo: commit for repo, commit in pins.items() if repo != COMPILER}
    on_main = {}
    for repo, commit in ours.items():
        if libraries.contains(repo, "main", commit):
            on_main[repo] = commit
            if commit != libraries.main(repo):
                notes.append(f"{short(repo)} {commit[:7]} is behind its main")
        else:
            problems.append(f"{short(repo)} {commit[:7]} is not on its main")
    for user, user_commit in on_main.items():
        for repo, tested in libraries.tested_with(user, user_commit).items():
            pinned = pins.get(repo)
            says = f"{short(user)} {user_commit[:7]} was tested with {short(repo)} {tested[:7]}"
            if pinned is None:
                problems.append(f"{says}, which is not pinned here")
            elif pinned == tested or (repo in ours and repo not in on_main):
                continue
            elif repo == COMPILER:
                problems.append(f"{says}, not {pinned[:7]}")
            elif libraries.contains(repo, pinned, tested):
                notes.append(f"{says}, older than the {pinned[:7]} here")
            else:
                problems.append(f"{says}, but {pinned[:7]} here is older")
    return problems, notes


def left_out(folder):
    """Libraries that the build needs, and that README.md does not say to clone."""
    readme, module = folder / "README.md", folder / "MODULE.bazel"
    if not (readme.is_file() and module.is_file()):
        return []
    text = readme.read_text()
    told = set(re.findall(r"git clone \S*/rattle-([\w-]+)", text))
    for names in re.findall(r"for name in ([\w -]+); do git clone", text):
        told.update(names.split())
    needed = re.findall(r'path = "\.\./rattle-([\w-]+)"', module.read_text())
    return [f"README.md does not say to clone rattle-{name}, which MODULE.bazel needs"
            for name in needed if told and name not in told]


def main():
    command = sys.argv[1] if len(sys.argv) > 1 else ""
    if command not in ("update", "check") or len(sys.argv) > 3:
        sys.exit(__doc__)
    folder = Path(sys.argv[2] if len(sys.argv) > 2 else ".")
    path = pin_list(folder)
    text = path.read_text()
    pins = read_pins(text)
    with tempfile.TemporaryDirectory() as scratch:
        libraries = Libraries([repo for repo in pins if repo != COMPILER], scratch)
        if command == "update":
            moved = {repo: commit if repo == COMPILER else libraries.main(repo)
                     for repo, commit in pins.items()}
            for repo, commit in moved.items():
                if commit != pins[repo]:
                    print(f"moved {short(repo)} {pins[repo][:7]} to {commit[:7]}")
            path.write_text(PIN.sub(lambda m: m[1] + moved[m[2]], text))
            pins = moved
        problems, notes = check(pins, libraries)
    for note in notes:
        print(f"note: {note}")
    for problem in problems:
        print(f"error: {problem}")
    missing = left_out(folder)
    for problem in missing:
        print(f"error: {problem}")
    if missing and not problems:
        sys.exit(1)
    if problems:
        sys.exit("The pinned libraries do not fit together. Move them all: pins.py update")
    print("the pinned libraries fit together")


if __name__ == "__main__":
    main()
