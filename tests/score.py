"""Counts both mistakes: items that deserved a look and were called fine, and harmless items that were held up.
Usage: python tests/score.py CASES LABELS [--show] [--need POINTED_OUT LEFT_ALONE]"""
import json, os, shutil, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))


def rows(path):
    with open(path, encoding="utf-8") as f:
        return [json.loads(x) for x in f if x.strip()]


def answers(cases, path):
    out = {}
    mac = [c for c in cases if c["system"] == "mac"]
    if mac:
        yes = lambda b: "yes" if b else "no"
        sig = lambda c: {"valid": "yes", "none": "no"}.get(c.get("script_signature"), "")
        feed = "".join("\x1f".join([str(c["id"]), c["name"], c["command"], yes(c["file_exists"]), c["signature"], c.get("signed_by", ""), sig(c)]) + "\n" for c in mac)
        bash = os.environ.get("BASH_EXE") or shutil.which("bash")
        r = subprocess.run([bash, os.path.join(HERE, "judge_mac.sh")], input=feed.encode(), capture_output=True, check=True)
        out.update(parse(r.stdout.decode()))
    shell = shutil.which("powershell") if os.name == "nt" else None
    if shell and any(c["system"] == "windows" for c in cases):
        r = subprocess.run([shell, "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.path.join(HERE, "judge_windows.ps1"), path], capture_output=True, check=True)
        out.update(parse(r.stdout.decode(errors="replace")))
    return out


def parse(text):
    return {int(p[0]): (p[1], p[2] if len(p) > 2 else "") for p in (x.split("\t") for x in text.splitlines() if x.strip())}


def main():
    cases, label = rows(sys.argv[1]), {r["id"]: r for r in rows(sys.argv[2])}
    got = answers(cases, sys.argv[1])
    seen = left = 0
    for system in ("windows", "mac"):
        mine = [c for c in cases if c["system"] == system and c["id"] in got]
        if not mine:
            print(f"{system}: not run here")
            continue
        count = {(l, m): 0 for l in ("look", "either", "fine") for m in ("LOOK", "ASK", "fine")}
        for c in mine:
            l, (m, why) = label[c["id"]]["label"], got[c["id"]]
            count[l, m] += 1
            if "--show" in sys.argv and ((l == "look" and m == "fine") or (l == "fine" and m != "fine")):
                print(f"  {system} {c['id']}: wanted {l}, said {m} ({why}) | {c['name']} | {c['command'][:150]} | exists {c['file_exists']} {c['signature']} {c.get('signed_by','')} | {label[c['id']].get('why','')}")
        seen += count["look", "LOOK"] + count["look", "ASK"]
        left += count["fine", "fine"]
        n = lambda l: sum(count[l, m] for m in ("LOOK", "ASK", "fine"))
        print(f"{system}: deserved a look {n('look')}: pointed out {n('look') - count['look', 'fine']} (LOOK FIRST {count['look', 'LOOK']}, DO YOU KNOW THIS {count['look', 'ASK']}), called fine {count['look', 'fine']}"
              f" | harmless {n('fine')}: left alone {count['fine', 'fine']}, asked about {count['fine', 'ASK']}, alarm {count['fine', 'LOOK']} | either way {n('either')}")

    if "--need" in sys.argv:
        i = sys.argv.index("--need")
        need = int(sys.argv[i + 1]), int(sys.argv[i + 2])
        print(f"needed {need}, got {(seen, left)}")
        sys.exit(int(seen < need[0] or left < need[1]))


if __name__ == "__main__":
    main()
