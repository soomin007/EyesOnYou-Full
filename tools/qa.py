"""자동 검증을 한 번에, 동시에 돌린다. 끝에 한 줄씩 요약만 찍는다.

    python tools/qa.py                          린트 3종 + 전부 불러오기 + 부팅 + 불변식 + 포탑 + 점프 + 적 규칙 + 첫 몇 분 + 결말까지 한 판 + 규칙 + 최종 보스전의 규칙
    python tools/qa.py --only rule,boot         일부만
    python tools/qa.py --shots <기준 폴더>      전 맵과 UI 를 다시 찍어 기준과 픽셀 비교(리팩토링 = 다름 0)
    python tools/qa.py --trace <기준 폴더>      봇 플레이 궤적을 다시 떠서 기준과 비교(동작 보존 = 다름 0)
    python tools/qa.py --bosses                 막 3의 보스 감사까지(SentinelAudit)
    python tools/qa.py --all                    위의 것에 더해, 어두운 방의 길과 시험판을 끝까지 해 보는 검사와 지도의 카드까지. 웹에 올리기 전에 돌린다
    python tools/qa.py --only bosses            보스 감사만. 봇이 끝까지 싸우는 판을 출발을 달리해 여덟 번씩 동시에 돌리고 모아서 판정한다
    python tools/qa.py --only final             14-1 최종 보스전의 규칙만. 봇으로 끝까지 싸워 보는 것은 python tools/final_play.py check 이고 --all 에 들어 있다
    python tools/qa.py --logs <폴더>            Godot 이 찍은 글을 검사마다 파일로 남긴다(통과한 검사의 측정값까지 볼 때)

기준 폴더는 고치기 전에 만들어 둔다:
    python tools/map_shots.py run <폴더>/map ; python tools/map_shots.py run <폴더>/ui --scene ui
    python tools/map_shots.py trace <폴더>
--shots 는 <기준>/map 과 <기준>/ui 를 본다.

실행마다 APPDATA 를 따로 줘서 user:// 를 나눈다. 그래서 동시에 돌려도 되고 실제 세이브를 건드리지 않는다.
--fixed-fps 60 이라 게임 시간 대기가 실시간을 쓰지 않는다(RuleSmoke 65초 -> 3초).
"""

import argparse
import os
import re
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import campaign
from hidden_desktop import ROOT, isolated_env, run_headless

# 규칙의 이름은 RuleSmoke.gd 의 CASES 한 곳에만 적는다. 두 곳에 적어 두니 새로 만든 규칙이 여기서 빠졌다(12-24)
RULES = re.findall(r'"([a-z0-9_]+)"', re.search(r"const CASES: Array = \[(.*?)\]",
                                               (ROOT / "tools/RuleSmoke.gd").read_text(encoding="utf-8"), re.S)[1])
KEEP = ("FAIL", "SCRIPT ERROR", "Parse Error", "WATCHDOG", "ERROR: Failed to load script", "SHADER ERROR", "shader_compiler.cpp",
        "Error calling from signal", "already has a parent")
BROKEN = ("SCRIPT ERROR", "SHADER ERROR", "shader_compiler.cpp", "Error calling from signal", "already has a parent")      # 한 줄만 나와도 떨어진다. 셰이더 오류는 게임이 멈추지 않아 놓치기 쉽다
# 끝날 때 늘 나오는 줄. 이것이 아닌 ERROR 는 한 줄만 나와도 떨어진다. 휘두른 자국을 그리다 나는 오류가 이틀 동안 기록에만 남고 아무도 몰랐다(2027-01-02).
NOISE = ("still in use at exit", "leaked at exit", "Attempted to free invalid ID", "Unreferenced static string")
# 보스 감사: 보스, 빌드, 한 번만 돌리는 항목, 여러 판을 모으는 항목
BOSSES = [("sentinel", "base", "LAST,STORY,HURTS", "STEAM,GUN,BURN"), ("sentinel", "standard", "", "STEAM,GUN")]
# 봇이 방 하나나 싸움 하나를 끝까지 해 보는 검사. 저마다 여러 판을 동시에 띄우므로 하나씩 차례로 돌린다.
PLAYS = ["night_play", "drill_play", "decoy_play", "cut_play", "final_play"]
BOSS_STARTS = int(os.environ.get("AUDIT_STARTS")
                  or re.search(r"const STARTS: int = (\d+)", (ROOT / "tools/AuditRuns.gd").read_text(encoding="utf-8"))[1])


logs: Path | None = None


def odd(line: str) -> bool:
    return line.startswith("ERROR:") and not any(k in line for k in NOISE)


def godot_job(name: str, scene: str, env_extra: dict, tmp: Path, timeout: int, *extra: str) -> tuple[str, bool, str, float]:
    env = isolated_env(tmp / name.replace(":", "_"), env_extra)
    t0 = time.time()
    try:
        rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", *extra, scene], env, timeout)
    except subprocess.TimeoutExpired:
        return name, False, f"{timeout}초 안에 끝나지 않았다", time.time() - t0
    if logs:
        (logs / (name.replace(":", "_") + ".log")).write_text(log, encoding="utf-8")
    bad = [ln.strip() for ln in log.splitlines() if odd(ln) or any(k in ln for k in KEEP)]
    n_err = sum(odd(ln) or any(k in ln for k in BROKEN) for ln in bad)
    ok = rc == 0 and n_err == 0 and not any("FAIL" in ln and "fails=0" not in ln and "0 FAIL" not in ln for ln in bad)
    known = [ln.strip() for ln in log.splitlines() if "[AUDIT] KNOWN" in ln]
    # 재지 못하고 넘어간 항목도 적는다. 감사가 앞 단계에 갇혀 뒤를 통째로 건너뛴 것을 하루 동안 통과로만 알고 있었다(2026-12-24).
    known += [ln.strip()[:150] for ln in log.splitlines() if "[AUDIT] SKIP" in ln]
    detail = "\n      ".join(known if ok else bad[:14]) or ("" if ok else log[-900:])
    return name, ok, detail, time.time() - t0


def py_job(name: str, cmd: list[str], env_extra: dict = {}) -> tuple[str, bool, str, float]:
    t0 = time.time()
    p = subprocess.run([sys.executable] + cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
                       env={**os.environ, "PYTHONIOENCODING": "utf-8", **env_extra})
    out = p.stdout + p.stderr
    rows = out.strip().splitlines()
    tail = "\n      ".join([ln for ln in rows[:-6] if ln.startswith("FAIL") or "SCRIPT ERROR" in ln][:12] + rows[-6:])      # 실패한 줄은 어디에 있든 보인다
    return name, p.returncode == 0, "" if p.returncode == 0 else tail, time.time() - t0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", default="", help="lint,load,boot,inv,trap,jump,rush,enemy,first,camp,mash,rule,final,play,cards,solid,bosses")
    ap.add_argument("--shots", default="")
    ap.add_argument("--trace", default="")
    ap.add_argument("--bosses", action="store_true")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--logs", default="")
    ap.add_argument("--jobs", type=int, default=10)
    args = ap.parse_args()
    only = set(filter(None, args.only.split(",")))
    want = lambda k: not only or k in only
    global logs
    if args.logs:
        logs = Path(args.logs)
        logs.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    res: list[tuple[str, bool, str, float]] = []
    with tempfile.TemporaryDirectory(prefix="qa_", ignore_cleanup_errors=True) as td:
        tmp = Path(td)

        # 다시 찍고 비교하는 두 단계는 순서가 있으므로 한 묶음으로 돌린다. 묶음끼리는 동시에 돈다.
        def redo(name: str, make: list[str], diff: list[str]) -> list[tuple[str, bool, str, float]]:
            first = py_job(f"{name}:run", ["tools/map_shots.py"] + make)
            return [first, py_job(f"{name}:diff", ["tools/map_shots.py"] + diff)]

        # 봇이 끝까지 싸우는 판은 하나씩 따로 띄워 동시에 돌린다. 다 끝나면 한 프로세스가 적어 둔 판들을 읽어 모아 판정한다(tools/AuditRuns.gd).
        def boss(name: str, build: str, once: str, pooled: str) -> list[tuple[str, bool, str, float]]:
            runs = tmp / f"runs_{name}_{build}"
            runs.mkdir()
            scene, env = f"tools/{name}_audit.tscn", {"AUDIT_BUILDS": build, "AUDIT_STARTS": str(BOSS_STARTS)}
            many = {**env, "AUDIT_CASES": pooled, "AUDIT_RUNS": str(runs)}
            # 감사 스크립트가 열리지 않으면 장면만 뜬 채 제한 시간까지 돈다. 판을 여럿 띄우기 전에 두 프레임만 열어 본다.
            opened = godot_job(f"{name}:{build}:열기", scene, env, tmp, 60, "--quit-after", "2")
            if not opened[1]:
                return [opened]
            parts = [ex.submit(godot_job, f"{name}:{build}:{i}번 판", scene, {**many, "AUDIT_START": str(i)}, tmp, 280) for i in range(BOSS_STARTS)]
            alone = [ex.submit(godot_job, f"{name}:{build}:{once}", scene, {**env, "AUDIT_CASES": once}, tmp, 280)] if once else []
            broken = [r for r in [p.result() for p in parts] if not r[1]]
            return [*[a.result() for a in alone], *broken, godot_job(f"{name}:{build}:{pooled}", scene, many, tmp, 120)]

        with ThreadPoolExecutor(max_workers=args.jobs) as ex, ThreadPoolExecutor(max_workers=7) as ex2:
            fs, gs = [], []
            for kind in ("map", "ui"):
                base = Path(args.shots) / kind
                if args.shots and base.exists():
                    now = tmp / f"shots_{kind}"
                    gs.append(ex2.submit(redo, f"shots:{kind}", ["run", str(now), "--scene", kind, "--shards", "6"], ["diff", str(base), str(now)]))
            if args.trace:
                now = tmp / "trace"
                gs.append(ex2.submit(redo, "trace", ["trace", str(now), "--shards", "8"], ["tracediff", args.trace, str(now)]))
            if want("lint"):
                fs.append(ex.submit(py_job, "text_lint", ["tools/text_lint.py"]))
                fs.append(ex.submit(py_job, "spawn_lint", ["tools/spawn_lint.py"]))
                fs.append(ex.submit(py_job, "name_lint", ["tools/name_lint.py"]))
                fs.append(ex.submit(py_job, "quote_lint", ["tools/quote_lint.py"]))      # 검사와 사진 도구에 베껴 둔 대사가 지금 게임에 있는가
                fs.append(ex.submit(py_job, "load_order", ["tools/load_order.py", "--check"]))
                fs.append(ex.submit(py_job, "i18n_lint", ["tools/i18n.py", "lint"]))
                fs.append(ex.submit(py_job, "say_font", ["tools/say_font.py", "--check"]))        # 대사 글꼴에 빠진 글자가 없는가
                fs.append(ex.submit(py_job, "shaders", ["tools/shader_rows.py", "--compile"]))
                fs.append(ex.submit(py_job, "rooms", ["tools/bake/roomfile.py", "check"]))
                fs.append(ex.submit(py_job, "stance", ["tools/bake/stance.py", "--check"]))      # 구운 방의 그림과 발이 놓이는 자리가 맞는가
                fs.append(ex.submit(py_job, "web_files", ["tools/web_files.py", "--check"]))
                fs.append(ex.submit(py_job, "sfx_level", ["tools/sfx_level.py", "--check"]))
                fs.append(ex.submit(py_job, "sfx_map", ["tools/sfx_map.py", "--check"]))
            for key, scene in [("load", "tools/load_all.tscn"), ("boot", "tools/boot_sweep.tscn"), ("inv", "tools/invariant_sweep.tscn"),
                               ("trap", "tools/trap_sweep.tscn"), ("jump", "tools/jump_reach_sweep.tscn")]:
                if want(key):
                    fs.append(ex.submit(godot_job, key, scene, {}, tmp, 180))
            if want("rush"):
                # 떼로 몰려오는 경비를 방마다 불러 본다. 표에 적힌 만큼 제때 내려서는가, 매달린 채로 죽지 않는가.
                # 무리마다 한 명이 더 오는 베테랑 요원으로도 한 번 더 본다.
                for name, level in [("rush", "2"), ("rush_veteran", "3")]:
                    for i in range(5):
                        fs.append(ex.submit(godot_job, f"{name}:{i}", "tools/rush_sweep.tscn", {"RUSH_PART": f"{i}/5", "RUSH_LEVEL": level}, tmp, 280))
            if want("enemy"):
                # 적의 눈과 귀, 공격 차례, 종류별 행동의 약속(EnemyScenarios 의 rule_ 시나리오)이 지켜지는지 본다.
                fs.append(ex.submit(godot_job, "enemy", "tools/enemy_scenarios.tscn", {"SCEN_ONLY": "rule_", "SCEN_OUT": str(tmp / "scen")}, tmp, 180))
            if want("first"):
                # 타이틀에서 튜토리얼과 브리핑을 지나 첫 방의 출구까지, 사람이 누르는 키와 터치로 지나갈 수 있는지 본다.
                # single 은 더블 점프를 모르는 사람이고, fall 은 첫 방에서 쓰러졌다가 다시 방에 서기까지다.
                for hand, path in (("wasd", "plain"), ("wasd", "single"), ("touch", "plain"), ("touch", "fall")):
                    fs.append(ex.submit(godot_job, f"first:{hand}_{path}", "tools/first_minutes.tscn",
                                        {"FIRST_WHO": "rusher", "FIRST_HAND": hand, "FIRST_PATH": path}, tmp, 120))
            if want("camp"):
                # 타이틀에서 결말을 지나 다시 타이틀까지. 결말 아홉 가지와 스토리 모드, 갈림길에 나오는 모든 맵을 지나간다.
                for c in campaign.CASES:
                    fs.append(ex.submit(godot_job, f"camp:{c}", "tools/campaign_smoke.tscn", campaign.env_of(c, 180), tmp, 180))
            if want("mash"):
                # 아무 키나 마구 누르며 돌아다니는 사람. 셋째는 폰처럼 손가락으로 누른다.
                for seed, touch in (("1", ""), ("2", ""), ("3", "1")):
                    fs.append(ex.submit(godot_job, f"mash:{seed}{'t' if touch else ''}", "tools/button_mash.tscn",
                                        {"MASH_SEED": seed, "MASH_TOUCH": touch}, tmp, 280))
            if want("rule"):
                for r in RULES:
                    fs.append(ex.submit(godot_job, f"rule:{r}", "tools/rule_smoke.tscn", {"SMOKE_ONLY": r}, tmp, 120))
            if want("final"):
                fs.append(ex.submit(godot_job, "final", "tools/final_play.tscn", {"FINAL_MODE": "rules"}, tmp, 280))
            gs += [ex2.submit(boss, *b) for b in BOSSES if args.bosses or args.all or {"bosses", b[0]} & only]
            res = [f.result() for f in fs]
            for g in gs:
                res += g.result()
        if args.all or "play" in only:
            res += [py_job(p, [f"tools/{p}.py", "check"]) for p in PLAYS]
        if args.all or "cards" in only:
            res.append(py_job("cards", ["tools/card_check.py"]))
        if args.all or "solid" in only:
            # 적과 문과 움직이는 바닥이 벽이나 발판 속에 들어가지 않는가. 방마다 봇이 지나가는 판과 가만히 선 판을 돌린다.
            # 장치를 맡긴 판과 끊은 판에서는 방에 서는 것과 적이 움직이는 길이 달라서 셋을 모두 본다(tools/HeldPlan.gd).
            for held, how in (("0", "아직 고르지 않은 판"), ("1", "맡긴 판"), ("2", "끊은 판")):
                res.append(py_job(f"solid:{how}", ["tools/map_shots.py", "solid", "--check", "--par", "6"], {"HELD": held}))
    bad = [r for r in res if not r[1]]
    for name, ok, detail, sec in res:
        print(f"[qa] {'PASS' if ok else 'FAIL'} {name} {sec:.0f}s" + (f"\n      {detail}" if detail else ""))
    print(f"[qa] {len(res) - len(bad)}/{len(res)} 통과, {time.time() - t0:.0f}초" + ("" if not bad else ", 실패: " + ", ".join(b[0] for b in bad)))
    return 1 if bad else 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
