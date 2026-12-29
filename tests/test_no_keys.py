"""Fails when a file that git knows holds something that looks like a key.

It rings after a push, so it is the second line. The first is .gitignore (a .env file never gets in).
It prints the file and the line number, never the key itself.
A download without git has no list of files: then it skips and says so. On the test server (CI) it fails instead.
"""
import os, re, subprocess, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
KEY = re.compile(
    r"AKIA[0-9A-Z]{16}|gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{20,}"
    r"|(?:(?<![A-Za-z0-9])|(?<=\\[nrt]))sk-[A-Za-z0-9_-]{20,}"  # not in "risk-...", but after a \n written out in JSON
    r"|AIza[0-9A-Za-z_-]{30,}|xox[baprs]-[A-Za-z0-9-]{10,}|-----BEGIN [A-Z ]*PRIVATE KEY"
    r"|eyJ[A-Za-z0-9_-]{20,}\.eyJ")
KEY_FILE = re.compile(r"(^|/)\.env(?!\.example$)(\..+)?$")


def known_to_git():
    """The files git knows, or None without git. A download inside another project must not count that project."""
    if not (ROOT / ".git").exists():
        return None
    try:
        out = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, capture_output=True, check=True).stdout
    except FileNotFoundError:  # git is not installed
        return None
    return [name for name in out.decode("utf-8").split("\0") if name]


def findings(name, text):
    found = ["a key file"] if KEY_FILE.search(name) else []
    return found + [f"line {n}" for n, line in enumerate(text.splitlines(), 1) if KEY.search(line)]


class NoKeys(unittest.TestCase):
    def test_the_alarm_rings(self):
        """An alarm that never rings proves nothing. The false keys are put together here, so no key stands in this file."""
        for false_key in ("AKIA" + "A" * 16, "ghp" + "_" + "a" * 36, "sk" + "-" + "a" * 30, "-----BEGIN " + "PRIVATE KEY-----"):
            self.assertEqual(findings("notes.txt", "one\n" + false_key), ["line 2"])
        self.assertEqual(findings("a.jsonl", r'{"text": "one\n' + "sk" + "-" + "a" * 30 + '"}'), ["line 1"])
        self.assertEqual(findings("notes.txt", "risk-assessment-of-something-long"), [])
        self.assertEqual(findings(".env", ""), ["a key file"])
        self.assertEqual(findings("app/.env.local", ""), ["a key file"])
        self.assertEqual(findings(".env.example", "API_KEY="), [])

    def test_no_key_in_this_project(self):
        names = known_to_git()
        if names is None:
            none = "NOTHING WAS CHECKED for keys: this copy has no git, so there is no list of files"
            self.fail(none) if os.environ.get("CI") else self.skipTest(none)
        self.assertTrue(names, "git listed no file, so nothing was checked")
        bad = []
        for name in names:
            path = ROOT / name
            if path.is_file():
                bad += [f"{name}: {what}" for what in findings(name, path.read_text("utf-8", errors="ignore"))]
        self.assertEqual(bad, [], "This looks like a key. Make the key invalid first, then take it out.")


if __name__ == "__main__":
    unittest.main()
