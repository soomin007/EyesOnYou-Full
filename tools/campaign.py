"""한 판을 타이틀에서 결말까지 실제 장면 전환으로 끝내 본다(그림 없이, 막마다 나누어 동시에).

    python tools/campaign.py                          결말 아홉 가지, 스토리 모드 둘, 그리고 갈림길에 나오는 모든 맵(tour)
    python tools/campaign.py --cases destroy_lo,tour0  일부만
    python tools/campaign.py --lang en                다른 언어로 돌며 한국어가 남은 글을 찾는다

통과하면 종료 코드 0. 무엇을 하는지는 tools/CampaignSmoke.gd 의 머리말에 있다.
"""

import argparse
import re
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from hidden_desktop import ROOT, isolated_env, run_headless  # noqa: E402

TOURS = 5       # 맵 전부를 이만큼으로 나누어 동시에 돈다
# 갈래마다 타이틀에서 시작해 한 판을 끝낸다. 이름이 곧 보러 갈 결말이다. tour 는 갈림길에서 맵을 차례로 골라 모두 지나간다.
CASES = [f"{d}_{t}" for d in ("extract", "destroy", "conceal", "leave") for t in ("hi", "lo")] + ["truth", "story_hi", "story_lo"] + [f"tour{k}" for k in range(TOURS)]


def tours() -> list[str]:
    """갈림길에 나올 수 있는 맵 전부. 끝맺음으로 이어지는 핵심부와 탈출로는 결말 갈래가 지나간다."""
    ids = re.findall(r'"id":\s*"(route_\w+)"', (ROOT / "scripts" / "RouteData.gd").read_text(encoding="utf-8"))
    ids = [i for i in dict.fromkeys(ids) if not i.startswith("route_escape") and i != "route_core_recovery"]
    return [",".join(ids[k::TOURS]) for k in range(TOURS)]


def env_of(case: str, timeout: int) -> dict:
    """갈래 하나를 도는 데 필요한 환경. 전체 검사(tools/qa.py)도 이것으로 띄운다."""
    tour = case.startswith("tour")
    return {"CAMP_CASE": "tour" if tour else case, "CAMP_TOUR": tours()[int(case[4:])] if tour else "", "CAMP_WALL": str(timeout - 10)}


def one(case: str, a: argparse.Namespace, tmp: Path) -> tuple[bool, str]:
    env = isolated_env(tmp / case, {**env_of(case, a.timeout), **({"EOY_LANG": a.lang} if a.lang else {})})
    try:
        rc, log = run_headless(["--path", str(ROOT), "--audio-driver", "Dummy", "--fixed-fps", "60", "tools/campaign_smoke.tscn"], env, a.timeout)
    except Exception as e:  # 시간 초과
        return False, f"[CAMP] FAIL {case} {type(e).__name__}"
    keep = [ln for ln in log.splitlines() if ln.startswith("[CAMP]") or "[LEAK]" in ln]
    errs = [ln.strip() for ln in log.splitlines() if "SCRIPT ERROR" in ln or "Parse Error" in ln]
    where = [ln.strip() for ln in log.splitlines() if ln.strip().startswith("at: ") and ".gd:" in ln]
    if errs:
        keep += [f"[CAMP] 오류 {len(errs)}개"] + errs[:4] + where[:4]
    return rc == 0 and not errs, "\n".join(keep) or f"[CAMP] FAIL {case} (종료 코드 {rc})\n" + "\n".join(log.splitlines()[-6:])


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--cases", default=",".join(CASES))
    ap.add_argument("--lang", default="")
    ap.add_argument("--timeout", type=int, default=100)
    a = ap.parse_args()
    t0, bad = time.time(), 0
    want = [c for c in a.cases.split(",") if c]
    rooms: set[str] = set()
    with tempfile.TemporaryDirectory(prefix="camp_", ignore_cleanup_errors=True) as td, ThreadPoolExecutor(5) as ex:
        for ok, text in ex.map(lambda c: one(c, a, Path(td)), want):
            bad += 0 if ok else 1
            print(text, flush=True)
            for m in re.finditer(r"지나온 방\(\d+\)=([^|\n]*)", text):
                rooms.update(m.group(1).split())
    print(f"[campaign] {len(want) - bad}/{len(want)} 통과, 지나온 방 {len(rooms)}곳(맵 {len({r.split(':')[0] for r in rooms})}곳), {time.time() - t0:.0f}초")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
