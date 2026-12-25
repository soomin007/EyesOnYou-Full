"""최종 보스의 자세를 하나씩 세워 두고 찍는다(tools/FinalPose.gd).

    python tools/final_pose.py <일감.json> <폴더> [--size 1600x740] [--sheet 묶음.jpg] [--cols 3] [--width 640]

일감의 모양은 FinalPose.gd 의 첫머리에 있다. 창은 보이지 않는 데스크톱에만 뜬다.
"""
from __future__ import annotations

import argparse
import sys
import tempfile
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import run_hidden  # noqa: E402
from map_shots import WINDOW_ARGS, cmd_sheet, isolated_env  # noqa: E402


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("job")
    ap.add_argument("out")
    ap.add_argument("--size", default="1280x720")
    ap.add_argument("--sheet", default="")
    ap.add_argument("--cols", type=int, default=3)
    ap.add_argument("--width", type=int, default=640)
    ap.add_argument("--timeout", type=int, default=240)
    a = ap.parse_args()
    out = Path(a.out).resolve()
    out.mkdir(parents=True, exist_ok=True)
    for f in out.glob("*.png"):
        f.unlink()
    with tempfile.TemporaryDirectory(prefix="finalpose_", ignore_cleanup_errors=True) as td:
        env = isolated_env(Path(td), {"POSE_JOB": str(Path(a.job).resolve()).replace("\\", "/"), "POSE_OUT": str(out).replace("\\", "/")})
        window = [a.size if x == "1280x720" else x for x in WINDOW_ARGS]
        rc, log = run_hidden(window + ["tools/final_pose.tscn"], env, a.timeout)
    bad = [ln for ln in log.splitlines() if "SCRIPT ERROR" in ln or "SHADER ERROR" in ln or "Parse Error" in ln or "ERROR:" in ln or "at: " in ln]
    print("\n".join(dict.fromkeys(bad[:40])))
    print("\n".join(ln for ln in log.splitlines() if ln.startswith("[METER]")))
    done = "[POSE] DONE" in log
    print(f"[pose] {len(list(out.glob('*.png')))}장, {'끝' if done else f'끝나지 않음 rc={rc}'}")
    if not done and not bad:
        print(log[-1500:])
    if a.sheet:
        cmd_sheet(argparse.Namespace(dir=str(out), path=a.sheet, cols=a.cols, width=a.width, match=""))
    return 0 if done and not any("SCRIPT ERROR" in x for x in bad) else 1


if __name__ == "__main__":
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main())
