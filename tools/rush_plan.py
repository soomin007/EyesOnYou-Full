# 떼로 몰려오는 경비가 내려올 자리를 골라 scripts/maps/MapsRush.gd 의 표를 새로 쓴다.
#   python tools/rush_plan.py          방의 발판이나 장치를 옮긴 다음에 돌린다. 자리를 고르는 규칙은 tools/RushPlan.gd 에 있다
import io, json, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "scripts", "maps", "MapsRush.gd")
HEAD = '''class_name MapsRush

# 방마다 떼로 몰려오는 경비(scripts/stage/StageRush.gd). 이 표는 python tools/rush_plan.py 가 쓴다. 손으로 고치지 않는다.
# x 는 요원이 지나면 무리가 오는 선이고, men 은 한 사람씩 내려오는 자리다. 웨이브가 있는 방은 wave(첫 웨이브가 0)와 after(초)로 적는다.
# 방에 직접 "rush" 를 적으면 이 표보다 먼저 쓴다(MapData.room).

const ROWS: Dictionary = {
'''


def num(v):
    return "%.1f" % float(v)


def man(m):
    if isinstance(m, dict):
        return '{"kind": "%s", "x": %s%s}' % (m["kind"], num(m["x"]), ', "tough": true' if m.get("tough") else "")
    return num(m)


def main():
    done = subprocess.run([sys.executable, os.path.join(ROOT, "tools", "hidden_desktop.py"), "--timeout", "90", "--",
                           "--headless", "--path", ROOT, "tools/rush_plan.tscn"], capture_output=True, text=True, encoding="utf-8", errors="replace")
    rows = [l.split("\t") for l in done.stdout.splitlines() if l.startswith("RUSH\t")]
    if not rows:
        print(done.stdout[-2000:], done.stderr[-1000:])
        return 1
    text = HEAD
    men = groups = 0
    for _, key, data in rows:
        got = json.loads(data)
        if not got:
            print("빈 방:", key)
            continue
        text += '\t"%s": [\n' % key
        for r in got:
            where = '"wave": %d, "after": %s' % (r["wave"], num(r["after"])) if "wave" in r else '"x": %s' % num(r["x"])
            text += "\t\t{%s, \"men\": [%s]%s},\n" % (where, ", ".join(man(m) for m in r["men"]), ', "next": true' if r.get("next") else "")
            men += len(r["men"])
            groups += 1
        text += "\t],\n"
    text += "}\n"
    with io.open(OUT, "w", encoding="utf-8", newline="\n") as f:
        f.write(text)
    print("방 %d곳, 무리 %d번, 경비 %d명 -> %s" % (len(rows), groups, men, os.path.relpath(OUT, ROOT)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
