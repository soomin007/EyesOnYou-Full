"""자동 검증을 한 번에, 동시에 돌린다. 끝에 한 줄씩 요약만 찍는다.

    python tools/qa.py                          린트 3종 + 전부 불러오기 + 부팅 + 불변식 + 포탑 + 점프 + 적 규칙 + 규칙 12항목
    python tools/qa.py --only rule,boot         일부만
    python tools/qa.py --shots <기준 폴더>      전 맵과 UI 를 다시 찍어 기준과 픽셀 비교(리팩토링 = 다름 0)
    python tools/qa.py --trace <기준 폴더>      봇 플레이 궤적을 다시 떠서 기준과 비교(동작 보존 = 다름 0)
    python tools/qa.py --bosses                 보스 감사 2종까지(SentinelAudit, RivalAudit)

기준 폴더는 고치기 전에 만들어 둔다:
    python tools/map_shots.py run <폴더>/map ; python tools/map_shots.py run <폴더>/ui --scene ui
    python tools/map_shots.py trace <폴더>
--shots 는 <기준>/map 과 <기준>/ui 를 본다.

실행마다 APPDATA 를 따로 줘서 user:// 를 나눈다. 그래서 동시에 돌려도 되고 실제 세이브를 건드리지 않는다.
--fixed-fps 60 이라 게임 시간 대기가 실시간을 쓰지 않는다(RuleSmoke 65초 -> 3초).
"""

import argparse
import os
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from hidden_desktop import ROOT, isolated_env, run_headless

RULES = ["discharge", "sniper", "challenge", "platform", "rival_cutscene", "death_beat",
         "p3_chapters", "doc_format", "settings_docs", "rival_p1p2", "title_pause", "heal_shards", "caller_summon", "drone_wait",
         "drone_shot", "ambush", "sweep_beam", "cover", "wave_count"]
KEEP = ("FAIL", "SCRIPT ERROR", "Parse Error", "WATCHDOG", "ERROR: Failed to load script")
# 고치기 전부터 있던 무해한 오류(known_issues 2026-09-11) · 늘어나면 보고한다.
KNOWN_ERRORS = {"inv": 3}


def godot_job(name: str, scene: str, env_extra: dict, tmp: Path, timeout: int) -> tuple[str, bool, str, float]:
    env = isolated_env(tmp / name.replace(":", "_"), env_extra)
    t0 = time.time()
    try:
        rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", scene], env, timeout)
    except subprocess.TimeoutExpired:
        return name, False, f"{timeout}초 안에 끝나지 않았다", time.time() - t0
    bad = [ln.strip() for ln in log.splitlines() if any(k in ln for k in KEEP)]
    n_err = sum("SCRIPT ERROR" in ln for ln in bad)
    allowed = KNOWN_ERRORS.get(name, 0)
    ok = rc == 0 and n_err <= allowed and not any("FAIL" in ln and "fails=0" not in ln and "0 FAIL" not in ln for ln in bad)
    detail = "" if ok else "\n      ".join(bad[:14]) or log[-900:]
    return name, ok, detail, time.time() - t0


def py_job(name: str, cmd: list[str]) -> tuple[str, bool, str, float]:
    t0 = time.time()
    p = subprocess.run([sys.executable] + cmd, cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
                       env={**os.environ, "PYTHONIOENCODING": "utf-8"})
    out = p.stdout + p.stderr
    tail = "\n      ".join(out.strip().splitlines()[-14:])
    return name, p.returncode == 0, "" if p.returncode == 0 else tail, time.time() - t0


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--only", default="", help="lint,load,boot,inv,trap,jump,enemy,rule")
    ap.add_argument("--shots", default="")
    ap.add_argument("--trace", default="")
    ap.add_argument("--bosses", action="store_true")
    ap.add_argument("--jobs", type=int, default=10)
    args = ap.parse_args()
    only = set(filter(None, args.only.split(",")))
    want = lambda k: not only or k in only
    t0 = time.time()
    res: list[tuple[str, bool, str, float]] = []
    with tempfile.TemporaryDirectory(prefix="qa_", ignore_cleanup_errors=True) as td:
        tmp = Path(td)

        # 다시 찍고 비교하는 두 단계는 순서가 있으므로 한 묶음으로 돌린다. 묶음끼리는 동시에 돈다.
        def redo(name: str, make: list[str], diff: list[str]) -> list[tuple[str, bool, str, float]]:
            first = py_job(f"{name}:run", ["tools/map_shots.py"] + make)
            return [first, py_job(f"{name}:diff", ["tools/map_shots.py"] + diff)]

        with ThreadPoolExecutor(max_workers=args.jobs) as ex, ThreadPoolExecutor(max_workers=3) as ex2:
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
            for key, scene in [("load", "tools/load_all.tscn"), ("boot", "tools/boot_sweep.tscn"), ("inv", "tools/invariant_sweep.tscn"),
                               ("trap", "tools/trap_sweep.tscn"), ("jump", "tools/jump_reach_sweep.tscn")]:
                if want(key):
                    fs.append(ex.submit(godot_job, key, scene, {}, tmp, 180))
            if want("enemy"):
                # 적의 눈과 귀, 공격 차례, 종류별 행동의 약속(EnemyScenarios 의 rule_ 시나리오)이 지켜지는지 본다.
                fs.append(ex.submit(godot_job, "enemy", "tools/enemy_scenarios.tscn", {"SCEN_ONLY": "rule_", "SCEN_OUT": str(tmp / "scen")}, tmp, 180))
            if want("rule"):
                for r in RULES:
                    fs.append(ex.submit(godot_job, f"rule:{r}", "tools/rule_smoke.tscn", {"SMOKE_ONLY": r}, tmp, 120))
            if args.bosses:
                fs.append(ex.submit(godot_job, "sentinel_audit", "tools/sentinel_audit.tscn", {}, tmp, 280))
                # 라이벌 감사는 빌드 두 벌이 서로 독립이라 나눠 돌린다.
                for b in ("standard", "base"):
                    fs.append(ex.submit(godot_job, f"rival_audit:{b}", "tools/rival_audit.tscn", {"AUDIT_BUILDS": b}, tmp, 280))
            res = [f.result() for f in fs]
            for g in gs:
                res += g.result()
    bad = [r for r in res if not r[1]]
    for name, ok, detail, sec in res:
        print(f"[qa] {'PASS' if ok else 'FAIL'} {name} {sec:.0f}s" + (f"\n      {detail}" if detail else ""))
    print(f"[qa] {len(res) - len(bad)}/{len(res)} 통과, {time.time() - t0:.0f}초" + ("" if not bad else ", 실패: " + ", ".join(b[0] for b in bad)))
    return 1 if bad else 0


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
