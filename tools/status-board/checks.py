#!/usr/bin/env python3
"""게임의 자동 검사를 모두 돌려 checks.json을 쓴다. 현황판은 이것으로 '검사 통과'를 말한다.
쓰는 법: python3 tools/status-board/checks.py <구워 둔 게임 폴더> <고도> [--only 이름,이름] [--jobs 4] [--logs 폴더]
--only로 다시 돌리면 그 검사만 바뀐다(같은 커밋일 때). 진짜 서버에는 닿지 않는다."""
import argparse, concurrent.futures as cf, json, os, pathlib, re, shutil, signal, subprocess, tempfile, time
from datetime import datetime, timezone
HERE = pathlib.Path(__file__).parent
a = argparse.ArgumentParser(); a.add_argument("game"); a.add_argument("godot"); a.add_argument("--only", default=""); a.add_argument("--jobs", type=int, default=4); a.add_argument("--logs", default=""); a.add_argument("--older", default="")
a = a.parse_args(); G = pathlib.Path(a.game).resolve(); logs = pathlib.Path(a.logs or tempfile.mkdtemp()); logs.mkdir(parents=True, exist_ok=True)
git = lambda *q: subprocess.run(["git", "-C", str(G), *q], check=True, capture_output=True, text=True).stdout.strip()
# 오래 걸리는 것은 나란히 돌리게 나눈다
PARTS = dict(across="plan|meet|nobody|tales|hand|page|late", seeds="story|duet|leave|two", beam="tell gabung|tell lux|leave gabung|leave lux|light", days="roads|turns|rooms|today", faces="clothes|scenes", haul="|leans", play="|swim", ride="|tight", brolly="|caps", errand="rules|scenes|quits")
cast = list(json.loads((G / "godot/words/cast.json").read_text())); cast = [c if isinstance(c, str) else c.get("id") for c in cast]
hosts = re.findall(r'(\w+) = \["', re.search(r"const INNER := \{.*?\}", (G / "godot/nests.gd").read_text(), re.S)[0]) + ["mend", "plum"]
SKIP = {"net", "liarsbar", "yut_mat"}  # 다른 검사가 부르는 조각
ALONE = {"mates"}  # 진짜 시간으로 재는 것
jobs = {}  # 이름 -> [(명령, 로그 이름)]
for p in sorted((G / "godot").glob("check*.gd")):
    k = p.stem.replace("check_", "") if p.stem != "check" else "walk"
    if k in SKIP: continue
    parts = PARTS.get(k, "").split("|")
    if k == "apart":
        told = "".join((G / f"godot/{f}.gd").read_text() for f in ("story", "tales", "beam", "crumb") if (G / f"godot/{f}.gd").exists())
        w = [c for c in cast if re.search(rf"\b{c} = \{{14:", told)] + ["nasera"]; parts = ["friends"] + w
    jobs[k] = [([a.godot, "--headless", "--path", "godot", "--script", p.name] + (["--", *q.split()] if q else []), f"{k}-{q}".strip("-").replace(" ", "-")) for q in parts]
ts = ["node", "--experimental-strip-types", "--no-warnings"]
for f in ("check", "check_ledger", "check_shared", "check_meal", "check_museum", "check_parcel", "check_post", "check_release", "check_town", "check_photos"): jobs["srv_" + f.replace("check_", "")] = [(ts + [f"moshi-server/{f}.mjs"], "srv_" + f)]
jobs |= {"srv_deploy": [(["node", "moshi-server/check_deploy.mjs"], "srv_deploy")], "srv_crowd": [(["node", "moshi-server/crowd.mjs"], "srv_crowd")], "srv_shelf": [(["node", "moshi-patch/check.mjs"], "srv_shelf")],
         "pack_build": [(["node", "godot-forge/release/check_build.mjs"], "pack_build")], "pack_patch": [(["node", "godot-forge/release/check_patch.mjs", a.godot], "pack_patch")]}
for f in "together pages homes move older spring supper lights harvest letters meal museum town parcel photos".split(): jobs["two_" + f] = [(["node", f"moshi-server/{f}.mjs", a.godot], "two_" + f)]
if a.older: jobs["two_mixed"] = [(["node", "moshi-server/mixed.mjs", a.godot, a.older], "two_mixed")]
only = [q for q in a.only.split(",") if q]
if only: jobs = {k: v for k, v in jobs.items() if k in only}

def run(cmd, name):
    home = tempfile.mkdtemp(prefix="chk-"); t = time.time(); log = logs / f"{name}.log"
    with open(log, "wb") as f:
        p = subprocess.Popen(cmd, cwd=G, stdout=f, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, start_new_session=True, env={**os.environ, "XDG_DATA_HOME": home, "WRANGLER_SEND_METRICS": "false", "CI": "1"})
        try: code = p.wait(1500)
        except subprocess.TimeoutExpired: code = "시간 넘김"
        try: os.killpg(p.pid, signal.SIGKILL)
        except ProcessLookupError: pass
    shutil.rmtree(home, ignore_errors=True); s = log.read_text(errors="replace")
    num = lambda *r: next((int(m[-1]) for q in r if (m := re.findall(q, s, re.I))), None)
    bad = num(r"problems?\s*[:=]?\s*(\d+)", r"(\d+) problems?"); asked = num(r"asked\s*[:=]?\s*(\d+)", r"(\d+) asked"); err = len(re.findall(r"SCRIPT ERROR|Parse Error", s))
    r = dict(name=name, code=code, asked=asked, bad=bad, err=err, sec=round(time.time() - t), ok=code == 0 and not bad and not err)
    print("  됨 " if r["ok"] else "안됨 ", r, flush=True); return r

print({k: [n for _, n in v] for k, v in jobs.items()}, flush=True)
todo = [(k, *q) for k, v in jobs.items() for q in v]; out = {k: [] for k in jobs}
with cf.ThreadPoolExecutor(a.jobs) as ex:  # 혼자 도는 게임 검사와 서버 검사
    fs = {ex.submit(run, c, n): k for k, c, n in todo if not k.startswith("two_") and k not in ALONE and k not in ("srv_crowd", "pack_patch")}
    for f in cf.as_completed(fs): out[fs[f]].append(f.result())
with cf.ThreadPoolExecutor(max(1, a.jobs // 2)) as ex:  # 게임 두세 개와 서버를 함께 켜는 것, 시간을 재는 것
    fs = {ex.submit(run, c, n): k for k, c, n in todo if k.startswith("two_") or k in ALONE or k in ("srv_crowd", "pack_patch")}
    for f in cf.as_completed(fs): out[fs[f]].append(f.result())
guide = (G / "CLAUDE.md").read_text(); say = {}
for m in re.finditer(r"^(?:godot|node) .*?(check\w*\.gd|moshi-server/\w+\.mjs|moshi-patch/check\.mjs|release/check_\w+\.mjs).*?#\s*(.+)$", guide, re.M):
    f = m[1]; s = re.sub(r"\s*\((?:--|TZ=|check_|나무를|머리나|저장을)[^)]*\)", "", m[2]).strip()
    k = "walk" if f == "check.gd" else f[6:-3] if f.startswith("check") else {"moshi-patch/check.mjs": "srv_shelf", "release/check_build.mjs": "pack_build", "release/check_patch.mjs": "pack_patch", "moshi-server/check.mjs": "srv_check", "moshi-server/crowd.mjs": "srv_crowd"}.get(f) or ("srv_" + f[19:-4] if "check_" in f else "two_" + f[13:-4])
    say.setdefault(k, s)
for k, v in {'coast_walk': '물에서 걸어 나오기: 물 밀기, 앞발과 뒷발, 털기', 'hill': '언덕: 비탈의 카메라, 오를 수 없는 둑', 'knack': '시험용 기술 1~5단계', 'srv_meal': '여럿이 한 접시의 서버 쪽: 맡기기, 한 번만, 사본', 'stove': '부엌의 도마와 냄비'}.items(): say.setdefault(k, v)
path = HERE / "checks.json"; head = git("rev-parse", "--short=8", "HEAD"); old = json.loads(path.read_text()) if path.exists() else {}
res = old.get("list", {}) if only and old.get("h") == head else {}
for k, v in out.items():
    asked = [r["asked"] for r in v if r["asked"]]
    res[k] = dict(say=say.get(k, ""), ok=all(r["ok"] for r in v), asked=sum(asked) if asked else None, bad=sum(r["bad"] or 0 for r in v), sec=sum(r["sec"] for r in v), **({"fail": [r["name"] for r in v if not r["ok"]]} if any(not r["ok"] for r in v) else {}))
path.write_text(json.dumps(dict(h=head, at=datetime.now(timezone.utc).isoformat(timespec="seconds"), where="리눅스, 화면 없이" + (f", {os.environ['FIXNOTE']}" if os.environ.get("FIXNOTE") else ""), list=dict(sorted(res.items()))), ensure_ascii=False, indent=1) + "\n")
print(head, "검사", len(res), "통과", sum(r["ok"] for r in res.values()), "설명 없는 것", [k for k, r in res.items() if not r["say"]])
