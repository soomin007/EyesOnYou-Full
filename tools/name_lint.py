# -*- coding: utf-8 -*-
# 이름 린트(2026-12-23 신설). 프로젝트 루트에서: python tools/name_lint.py
# 임포트도, 모든 스크립트를 불러오는 것(tools/load_all.tscn)도 알려 주지 않는 것 여섯 가지를 찾는다.
#   1. 오토로드나 class_name 뒤에 붙은 이름이 그 스크립트에 없다. 그 줄이 실행될 때에야 오류가 난다.
#   2. has_method("x"), call("x"), get("x")처럼 글자로 부르는 이름이 어디에도 정의돼 있지 않다. 오류 없이 조용히 넘어간다.
#   3. 바깥 브라우저를 여는 코드가 GameState.open_page 밖에 있다. 시험이 그 단추를 누르면 사용자의 화면에 탭이 열린다.
#   4. 요원을 때리는 곳이 무엇에 맞았는지 대지 않는다. 그러면 쓰러진 화면(Death)에 사망 원인이 비어 있게 된다.
#   5. 글쇠 이름이 박힌 안내를 UiHint.of 로 만든다. 패드를 쥔 사람에게도 글쇠가 보인다(2026-12-27 사용자 지적). UiHint.two 로 만든다.
#   6. 누구인지 모르는 것에게 get("x") == true 로 묻는데, 무리(add_to_group)에 드는 다른 스크립트의 x 가 참거짓이 아니다.
#      숫자와 참거짓은 견줄 수 없어 그 자리에서 오류가 난다. 총알이 적과 최종 보스에게 lit 을 묻다가 그랬다(2026-12-27).
# 변수나 함수를 다른 파일로 옮겼거나 브랜치를 합쳤으면 반드시 돌린다(qa.py 의 lint 에 들어 있다).
import glob
import os
import re
import sys

# 엔진이 가진 이름. 글자로 훑는 검사라 엔진 쪽 이름은 여기 적어 둔 것만 안다. 엔진 이름이 걸리면 여기에 더한다.
NATIVE = set("""new get set call get_node get_tree connect emit_signal has_method has_signal process_mode name is_inside_tree
queue_free add_child visible position size modulate global_position get_viewport set_process call_deferred add_to_group
get_child_count get_children set_script resource_path get_script instantiate reload free emit disconnect is_connected set_block_signals
set_deferred has_meta get_meta set_meta PRESET_FULL_RECT remove_child tree_exited ready bind z_index get_parent get_class
can_instantiate source_code notification has_node get_node_or_null find_child layer collision_layer collision_mask grab_focus
disabled monitoring rotation scale self_modulate material text value color texture playing frame offset zoom volume_db
button_pressed velocity is_on_floor is_on_wall get_property_list is_processing""".split())
# 없어진 것이 정말 없는지 묻는 검사(RuleSmoke)와, 이름을 이어 붙여 부르는 자리(EnemyScenarios).
ON_PURPOSE = {"dome_cap", "_decoy", "_sc_"}
MEMBER = re.compile(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?(?:@\w+(?:\([^)]*\))?\s+)*(?:var|const|func|signal|enum|class)\s+(\w+)", re.M)


def read(path: str) -> str:
    with open(path, "rb") as fh:
        return fh.read().decode("utf-8", "replace").replace("\r\n", "\n")


def bare(line: str) -> str:
    """글자열과 주석을 지운 줄."""
    return re.sub(r"#.*$", "", re.sub(r'"(?:[^"\\]|\\.)*"', '""', line))


def args_of(text: str) -> list[str]:
    """여는 괄호 다음부터 닫는 괄호까지의 인자들."""
    depth, out, cur, quoted = 0, [], "", False
    for ch in text:
        if ch == '"':
            quoted = not quoted
        if not quoted:
            if ch in "([{":
                depth += 1
            elif ch in ")]}":
                if depth == 0:
                    break
                depth -= 1
            elif ch == "," and depth == 0:
                out.append(cur.strip())
                cur = ""
                continue
        cur += ch
    return out + [cur.strip()]


# 시험판은 저마다의 방법으로 다시 시작하므로 사망 화면이 뜨지 않는다.
TRIALS = ("scripts/drill/", "scripts/decoy/", "scripts/aim/")


def main() -> int:
    os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    files = [f.replace("\\", "/") for d in ("scripts", "tools", "scenes", "autoload") for f in sorted(glob.glob(d + "/**/*.gd", recursive=True))]
    src = {f: read(f) for f in files}
    owner: dict[str, str] = {}
    parent: dict[str, str] = {}
    for f, s in src.items():
        m = re.search(r"^class_name\s+(\w+)", s, re.M)
        if m:
            owner[m.group(1)] = f
        b = re.search(r"^extends\s+([\w\"./:]+)", s, re.M)
        parent[f] = b.group(1) if b else ""

    def members(f: str) -> set[str]:
        out = set(MEMBER.findall(src[f]))
        for body in re.findall(r"^enum(?:\s+\w+)?\s*\{([^}]*)\}", src[f], re.M | re.S):
            out |= set(re.findall(r"\b([A-Z_][A-Z0-9_]*)\b", body))
        return out | members(owner[parent[f]]) if parent[f] in owner else out

    where = dict(owner)
    autoload = read("project.godot").split("[autoload]")[1].split("\n[")[0]
    for name, path in re.findall(r'^(\w+)="\*?res://([^"]+)"', autoload, re.M):
        if path.endswith(".tscn"):
            m = re.search(r'path="res://([^"]+\.gd)"', read(path))
            path = m.group(1) if m else ""
        if path in src:
            where[name] = path
    known = {n: members(f) for n, f in where.items()}

    defined: set[str] = set()
    for s in src.values():
        defined |= set(re.findall(r"\b(?:var|const|func|signal|class)\s+(\w+)", s))
        defined |= {n for body in re.findall(r"^enum(?:\s+\w+)?\s*\{([^}]*)\}", s, re.M | re.S) for n in re.findall(r"\b([A-Z_][A-Z0-9_]*)\b", body)}
        defined |= set(re.findall(r'"(\w+)"\s*:', s)) | set(re.findall(r'\[\s*"(\w+)"\s*\]\s*=', s))    # 사전의 열쇠도 get 으로 꺼낸다

    # 이름마다, 그 이름의 변수를 가진 스크립트와 그 자료형. 무리에 들지 않는 것은 누구인지 모르고 물을 일이 없다(여섯째 검사)
    kinds: dict[str, list[tuple[str, str]]] = {}
    for f, s in src.items():
        if "add_to_group(" not in s:
            continue
        for name, typed, val in re.findall(r"^(?:@\w+(?:\([^)]*\))?\s+)*(?:static\s+)?var\s+(\w+)[ \t]*(?::[ \t]*(\w+))?[ \t]*(?::?=[ \t]*([^\n#]*))?", s, re.M):
            kinds.setdefault(name, []).append((typed or ("bool" if val.strip() in ("true", "false") else ""), f))

    bad = 0
    for f, s in src.items():
        for i, line in enumerate(s.split("\n"), 1):
            if line.lstrip().startswith("#"):
                continue
            if ("shell_open(" in line or "window.open(" in line) and f != "scripts/GameState.gd":
                bad += 1
                print(f"[ERROR] {f}:{i} 바깥 페이지는 GameState.open_page 로만 연다")
            if re.search(r'UiHint\.of\("[^"]* : ', line) and "F11" not in line:      # F11 은 패드에 없는 일이다
                bad += 1
                print(f"[ERROR] {f}:{i} 글쇠 이름이 든 안내는 UiHint.two 로 만들어 패드의 이름도 함께 준다")
            hit = re.search(r"\.take_hit\(|call\(\"take_hit\",", line)
            if hit and f.startswith("scripts/") and not f.startswith(TRIALS):
                given = args_of(line[hit.end():])
                if len(given) < 3 or given[2] in ("", '""'):
                    bad += 1
                    print(f"[ERROR] {f}:{i} 요원이 무엇에 맞았는지 take_hit 의 셋째 값으로 댄다")
            for n, m in re.findall(r"(?<![\w.$/])([A-Z]\w+)\.(\w+)", bare(line)):
                if n in known and m not in known[n] and m not in NATIVE:
                    bad += 1
                    print(f"[ERROR] {f}:{i} {n}.{m} 이 {where[n]} 에 없다")
            for name in re.findall(r'\.get\("(\w+)"\)\s*[!=]=\s*(?:true|false)\b', line):
                for typed, other in kinds.get(name, []):
                    if typed not in ("", "bool", "Variant"):
                        bad += 1
                        print(f'[ERROR] {f}:{i} get("{name}") 을 참거짓과 견주는데 {other} 의 {name} 은 {typed} 이다. 이름을 바꾸거나 누구에게 묻는지 먼저 가린다')
            called = re.findall(r"\b(?:has_method|call|call_deferred|callv|set|set_deferred|has_signal)\(\s*\"(\w+)\"", line)
            called += re.findall(r"(?<!cf)(?<!cfg)\.get\(\s*\"(\w+)\"\s*\)", line)
            for name in called:
                if name not in defined and name not in NATIVE and name not in ON_PURPOSE:
                    bad += 1
                    print(f'[ERROR] {f}:{i} "{name}" 이라는 이름이 어디에도 정의돼 있지 않다')
    print(f"[name_lint] 스크립트 {len(files)}개, 잘못 {bad}개")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
