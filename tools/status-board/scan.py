#!/usr/bin/env python3
"""현황판 자료 만들기: 게임 브랜치를 읽어 live.json을 쓴다.
쓰는 법: python3 tools/status-board/scan.py [git ref]   (기본: origin/claude/dreamy-einstein-x142a5)
받아 온 커밋만 읽는다. 작업 폴더와 게임 브랜치는 건드리지 않는다."""
import json, pathlib, re, subprocess, sys
from datetime import datetime, timezone
HERE = pathlib.Path(__file__).parent
REF = sys.argv[1] if len(sys.argv) > 1 else "origin/claude/dreamy-einstein-x142a5"

def git(*a):
    return subprocess.run(["git", "-C", str(HERE), *a], check=True, capture_output=True, text=True).stdout

TOP = git("rev-parse", "--show-toplevel").strip()
def show(p):
    return subprocess.run(["git", "-C", TOP, "show", f"{REF}:{p}"], check=True, capture_output=True, text=True).stdout

def keys(path, name):
    """고도 상수 표(const 이름 := {...})의 첫 단계 열쇠를 센다."""
    s = show(path); s = s[s.index(f"const {name} := {{"):]; s = s[s.index("{"):]
    depth, out = 0, []
    for m in re.finditer(r'#[^\n"]*\n|"(?:[^"\\]|\\.)*"|[{}\[\]()]|(\w+)\s*[=:](?!=)', s):
        t = m.group(0)
        if t[0] in "{[(": depth += 1
        elif t[0] in "}])":
            depth -= 1
            if not depth: break
        elif m.group(1) and depth == 1: out.append(m.group(1))
    return out

board = json.loads((HERE / "board.json").read_text())
sizes = {}
for line in git("-C", TOP, "ls-tree", "-r", "-l", REF).splitlines():
    meta, p = line.split("\t", 1); sizes[p] = meta.split()[3]
gd = [p for p in sizes if re.fullmatch(r"godot/(boot/)?\w+\.gd", p)]
text = {p: show(p) for p in gd}
sound = sum(t.count("AudioStream") for t in text.values())
letters = json.loads(show("godot/words/letters.json"))
furn = re.findall(r"price = \d+", re.search(r"const KINDS := \{.*?\n## ", text["godot/haul.gd"], re.S).group(0))
def n(f):
    try: return f()
    except Exception as e: print("셀 수 없음:", e, file=sys.stderr); return None
flowers = lambda: show("godot/play.gd").split("const CROPS := {")[1].split("\nconst")[0].count("flower = true")
strings = lambda o: 1 if isinstance(o, str) else sum(map(strings, o.values() if isinstance(o, dict) else o)) if isinstance(o, (dict, list)) else 0
meters = {k: dict(label=l, now=n(f), goal=g) for k, l, f, g in [
    ("fish", "물고기", lambda: len(keys("godot/fish.gd", "KINDS")), 50),
    ("bugs", "곤충", lambda: len(keys("godot/bug.gd", "KINDS")), 24),
    ("pick", "길에서 줍는 것", lambda: len(keys("godot/goods.gd", "KINDS")), None),
    ("crops", "작물", lambda: len(keys("godot/play.gd", "CROPS")) - flowers(), 20),
    ("flowers", "꽃", lambda: flowers(), None),
    ("clothes", "옷", lambda: len(json.loads(show("godot/people/clothes.json"))), 162),
    ("looks", "코디", lambda: len(json.loads(show("godot/words/looks.json"))), 136),
    ("gifts", "옷을 주는 이웃", lambda: len(json.loads(show("godot/words/gifts.json"))), 24),
    ("cook", "요리", lambda: len(keys("godot/play.gd", "COOK")), None),
    ("craft", "만들 수 있는 물건", lambda: len(keys("godot/play.gd", "CRAFT")), None),
    ("furn", "살 수 있는 가구", lambda: len(furn), 120),
    ("feel", "표현", lambda: len(keys("godot/feel.gd", "ALL")), None),
    ("hair", "새 머리", lambda: len(re.findall(r"^\s*\['h_\w+'", show("godot-forge/salon/cuts.mjs"), re.M)), None),
    ("cast", "주민", lambda: len(json.loads(show("godot/words/cast.json"))), None),
    ("lines", "말이 있는 주민", lambda: len(json.loads(show("godot/words/lines.json"))), 24),
    ("letters", "편지", lambda: sum(map(len, letters.values())), 169),
    ("errands", "이웃의 부탁", lambda: len(json.loads(show("godot/words/errands.json"))), 174),
    ("across", "세 이웃 이야기", lambda: sum(q["id"].startswith("HK") for q in json.loads(show("godot/words/across.json"))), 8),
    ("moments", "철의 장면이 있는 이웃", lambda: len(json.loads(show("godot/words/moments.json"))["season"]), 24),
    ("birth", "생일을 아는 친구", lambda: len(keys("godot/year.gd", "FRIENDS")), 9),
    ("sound", "소리를 내는 코드", lambda: sound, None)]}

DIRS = ["godot", "godot-forge", "moshi-server", "moshi-patch", "assets/sfx"]
commits = []
for block in git("-C", TOP, "log", "--format=%x01%h%x02%cI%x02%s", "--name-only", "-400", REF, "--", *DIRS).split("\x01")[1:]:
    head, *files = block.strip().split("\n")
    h, at, s = head.split("\x02"); commits.append((h, at, s, [f for f in files if f]))
fresh = set(git("-C", TOP, "log", "--format=%h", f"{board['reviewed']}..{REF}").split())
hit = lambda f, pats: any(f.startswith(p) if p.endswith("/") else f == p for p in pats)
cats, missing = {}, []
for g in board["groups"]:
    for c in g["c"]:
        pats = c["f"]; mine = [p for p in sizes if hit(p, pats)]
        missing += [f"{c['id']}: {p}" for p in pats if not any(hit(f, [p]) for f in sizes)]
        touched = [x for x in commits if any(hit(f, pats) for f in x[3])]
        cats[c["id"]] = dict(
            lines=sum(text[p].count("\n") for p in mine if p in text and "/check" not in p),
            checks=sum("/check" in p and not p.endswith(".uid") for p in mine),
            last=dict(zip(("h", "at", "s"), touched[0][:3])) if touched else None,
            new=sum(x[0] in fresh for x in touched))
h, at, s = git("log", "-1", "--format=%h%x02%cI%x02%s", REF).strip().split("\x02")
live = dict(head=dict(h=h, at=at, s=s), scanned=datetime.now(timezone.utc).isoformat(timespec="seconds"),
    reviewed=board["reviewed"], fresh=len(fresh),
    total=dict(lines=sum(t.count("\n") for p, t in text.items()), checks=sum("/check" in p for p in gd), sound=sound),
    meters=meters, cats=cats,
    log=[dict(zip(("h", "at", "s"), l.split("\x02"))) for l in git("log", "-8", "--format=%h%x02%cI%x02%s", REF).strip().split("\n")])
(HERE / "live.json").write_text(json.dumps(live, ensure_ascii=False, indent=1) + "\n")
print(h, "| 새 커밋", len(fresh), "| 없는 파일:", missing or "없음")
print({k: v["now"] for k, v in meters.items()}, live["total"])
