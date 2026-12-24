extends RefCounted

# 보스 감사 둘(SentinelAudit, RivalAudit)이 회피 봇의 판을 여럿 모을 때 함께 쓴다.
#
# 회피 봇의 판은 출발이 조금만 달라도 갈라져서, 위협과 상관없는 변경에도 한 판의 숫자는 크게 흔들린다. 그래서 출발을 달리한
# 여러 판을 모아 판정한다. 판 하나는 번호로 정해진다. 번호가 같으면 난수 씨앗과 봇이 움직이기 전의 기다림이 같아서, 어느 프로세스에서
# 언제 돌려도 같은 판이 나온다. tools/qa.py 는 이 점을 써서 판마다 프로세스를 따로 띄워 동시에 돌리고, 마지막에 한 번 모아 판정한다.
#
#   AUDIT_STARTS=8        모을 판의 수
#   AUDIT_RUNS=<폴더>      돌려 둔 판을 이 폴더에서 읽어 판정만 한다
#   AUDIT_START=3         위와 함께 주면 3번 판만 돌려 폴더에 적고 끝낸다
#   AUDIT_SEED=0          모든 판의 씨앗을 옮긴다. 판정이 씨앗 하나에 기대고 있지 않은지 볼 때 바꿔 돌린다

const STARTS: int = 8      # 라이벌 1페이즈 가동률의 판마다 편차가 0.06 이라, 여덟 판이면 평균의 오차가 0.02 로 준다
const STEP: int = 14       # 판마다 봇이 이만큼의 물리 틱을 더 기다렸다가 움직인다
const SEED: int = 20261223

var starts: int = STARTS
var only: int = -1         # 이 번호의 판만 돌려 적는다
var dir: String = ""

func _init() -> void:
	starts = clampi(_env("AUDIT_STARTS", STARTS), 1, 64)
	dir = OS.get_environment("AUDIT_RUNS")
	if dir != "":
		only = _env("AUDIT_START", -1)

func _env(key: String, fallback: int) -> int:
	var v: String = OS.get_environment(key)
	return int(v) if v.is_valid_int() else fallback

# 판이나 항목 하나를 시작할 때마다 부른다. 앞에서 무엇을 돌렸든 같은 난수에서 시작한다.
func reseed(start: int = 0) -> void:
	seed(SEED + _env("AUDIT_SEED", 0) * 104729 + start * 7919)

func path_of(label: String, start: int) -> String:
	return dir.path_join("%s_%d.run" % [label, start])

# 판 상태의 변수를 모두 적는다. 판 상태에는 노드를 두지 않는다(판이 끝나면 사라진다).
func write(label: String, start: int, st: RefCounted) -> void:
	var d: Dictionary = {}
	for pr in st.get_property_list():
		var info: Dictionary = pr
		if int(info["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			d[str(info["name"])] = st.get(str(info["name"]))
	var f := FileAccess.open(path_of(label, start), FileAccess.WRITE)
	f.store_var(d)

func read(label: String, start: int, st: RefCounted) -> bool:
	var f := FileAccess.open(path_of(label, start), FileAccess.READ)
	if f == null:
		return false
	var d: Dictionary = f.get_var()
	for k in d:
		st.set(str(k), d[k])
	return true

# 요원이 쓰러져도 판을 이어 가게, 쓰러짐을 듣는 쪽을 모두 뗀다(사망 박자와 사망 화면).
# 방의 "쓰러지는 중" 표시(_death_beat_active)를 켜서 막으면 안 된다. 보스전은 그 표시를 보고 단계를 넘기지 않으므로, 라이벌의 감사가
# 2026-12-23 부터 하루 동안 셋째 단계를 한 번도 보지 못하고도 통과로 적혔다.
static func outlive_death(p: Node) -> void:
	for c in p.get_signal_connection_list("died"):
		p.disconnect("died", (c as Dictionary)["callable"] as Callable)

# 판마다 잰 수가 lo 에서 hi 사이인 판이 절반을 넘는가. 패턴을 몇 번 보았는가처럼 판마다 따로 세는 것에 쓴다.
static func most(vals: Array, lo: int, hi: int = 1 << 30) -> bool:
	var n: int = 0
	for v in vals:
		if int(v) >= lo and int(v) <= hi:
			n += 1
	return n * 2 > vals.size()

static func add_into(sum: Dictionary, more: Dictionary) -> void:
	for k in more:
		sum[k] = sum.get(k, 0) + more[k]

# 모은 판에서 요원이 무엇에 얼마나 맞았는지 한 줄로 적는다. 상한은 없다.
# 상한을 모두 통과해도 맞는 까닭이 뒤바뀌면 싸움의 성격이 달라진 것이니, 고치기 전의 줄과 견줘 본다.
static func hits_line(dmg: int, deaths: int, src: Dictionary, sec: float) -> String:
	var per: float = 60.0 / maxf(sec, 1.0)
	var keys: Array = src.keys().filter(func(k: Variant) -> bool: return int(src[k]) > 0)
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return int(src[a]) > int(src[b]) if src[a] != src[b] else str(a) < str(b))
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%s %.1f" % [str(k), float(src[k]) * per])
	return "맞은 피해는 분당 %.1f, 쓰러진 것은 %.1f. 맞은 횟수의 출처(분당) %s" % [dmg * per, deaths * per, ", ".join(parts)]

# 판마다 -1(못 봄), 0(어긋남), 1(맞음)인 값을 모은다. 한 판이라도 어긋났으면 어긋난 것이다.
static func worst_of(a: int, b: int) -> int:
	return 0 if a == 0 or b == 0 else maxi(a, b)
