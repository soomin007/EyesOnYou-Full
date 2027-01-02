class_name TextUtil
extends RefCounted

# 표시용 텍스트 유틸.
#
# keep_all · 한글 어절 단위 줄바꿈(2026-08-21 사용자 "'조여옵니/다'처럼 음절이 꺾인다"):
# Godot(ICU) 줄바꿈은 한글 음절 사이를 전부 줄바꿈 후보로 봐서 AUTOWRAP_WORD_SMART로도
# 어절이 깨진다. 로케일 태그(ko-u-lw-keepall)는 4.6에서 무시됨(실측) → WORD JOINER(U+2060)를
# 공백/개행이 아닌 인접 문자 사이에 삽입해 줄바꿈 후보를 어절 경계(공백)로 한정한다.
# ⚠ 표시 직전의 라벨 텍스트에만 쓸 것 · 비교·검색·저장 문자열에 쓰면 원문과 달라진다.
# 일본어는 띄어 쓰지 않으므로, 번역 파일에 넣어 둔 폭 없는 빈칸(U+200B, tools/i18n.py)만 남기고 묶는다.
# 웹에는 일본어 줄바꿈 사전이 없어 어차피 그 자리에서만 꺾인다. PC 에서도 같은 자리에서 꺾이게 하려는 것이다.
# 중국어는 어느 글자 뒤에서 꺾여도 되므로 묶지 않는다.
static func keep_all(raw: String) -> String:
	var s: String = Loc.t(raw)
	var wj: String = char(0x2060)
	var out: String = ""
	if Loc.lang == "ja":
		for i in s.length():
			out += s[i]
			if i + 1 < s.length() and not " \n\u200b".contains(s[i]) and not " \n\u200b".contains(s[i + 1]):
				out += wj
		return out
	if Loc.lang != "ko":
		return s   # 다른 말은 엔진의 줄바꿈이 맞다
	for i in s.length():
		var c: String = s[i]
		out += c
		if i + 1 < s.length():
			var n: String = s[i + 1]
			if c != " " and c != "\n" and n != " " and n != "\n" and not _is_kana_or_han(c) and not _is_kana_or_han(n):
				out += wj
	return out

static func _is_kana_or_han(ch: String) -> bool:
	var u: int = ch.unicode_at(0)
	return (u >= 0x3000 and u <= 0x30FF) or (u >= 0x3400 and u <= 0x9FFF) or (u >= 0xFF00 and u <= 0xFFEF)

# ── 줄바꿈 ────────────────────────────────────────────────
# 폭에 맞춰 그냥 꺾으면 "도울 수 / 없습니다"나 "대부분의 / 방은"처럼 한 덩어리가 갈라진다. 되도록 적은 줄을 쓰면서 문장이 끝나는 곳, 쉼표, 띄어 쓴 곳의
# 차례로 고르고, 붙어 다니는 낱말은 떼지 않는다. 떼지 않고는 앉힐 수 없을 때만 한 줄을 더 쓴다. 폰의 자막은 한 줄이 스무 글자쯤이라 세 줄이 되는 말도 많다.
# 글에 미리 적어 둔 줄바꿈도 지킨다. 전에는 줄 수를 아끼느라 "제가 / 맡습니다. 끊으시면 아무도 조종하지 못합니다."처럼 두 문장을 이어 붙였다.
const TORN: float = 100.0                # 떼면 안 되는 자리를 떼거나 적어 둔 줄바꿈을 지나칠 때마다 더하는 값. 나머지 값을 모두 더한 것보다 훨씬 크다
const LEAN: Array = ["수도", "수가", "수는", "수밖에", "때", "것", "겁", "거예", "거죠", "거면", "거라", "거고", "쪽", "줄", "뿐", "만큼", "곳", "칸", "채", "듯", "번", "전에", "뒤에", "안에", "앞에",
	"위에", "위까지", "위로", "뒤로", "밑에", "만에", "사이", "동안", "있", "없", "않", "말고", "두고", "두면", "하지", "하고", "하는", "합니다", "해요", "됩니다", "돼요", "주세", "주시", "주십"]      # 앞말에 기대는 낱말의 첫머리
const LEAD: Array = ["안", "못", "잘", "더", "덜", "한", "두", "세", "네", "제", "그", "이", "저", "다", "꼭", "첫", "새", "몇", "맨", "좀", "숨은", "금색", "하늘색", "등", "우리", "노란", "파란", "빨간", "하얀", "마지막", "방해", "정체", "마우스"]      # 뒷말에 기대는 낱말
# 뒤에 오는 말을 꾸미는 끝. 되도록 그 뒤에서 나누지 않는다
const LOOSE: Array = ["의", "하는", "되는", "오는", "가는", "있는", "없는", "않는", "보는", "쏘는", "르는", "막는", "잡는", "맞는", "걷는", "던", "할", "될", "갈", "올", "볼", "쏠", "있을", "없을", "된", "한", "큰", "작은",
	"많은", "높은", "낮은", "남은", "맞은", "모든", "다른", "어떤", "무슨", "아무", "전부", "모두", "거의", "아직", "다시", "바로", "계속", "먼저", "함께", "따로", "아주", "너무", "훨씬", "가장", "방금", "이미", "직접", "잠깐",
	"어디", "어디부터", "누가", "뭘", "몇이나", "신입", "현장", "베테랑", "전설", "같은", "어진", "나온", "빼앗은", "찾은", "맡은", "끊은", "놓은"]
const STOPS: String = ".?!…。？！"

# most 는 되도록 넘기지 않을 줄 수. 0 이면 적어 둔 줄바꿈을 다 지키는 만큼 쓴다.
static func fold(body: String, f: Font, fs: int, width: float, most: int = 0) -> String:
	var words := PackedStringArray()
	var seps := PackedStringArray()          # 낱말 뒤에 있던 것. 띄어 쓴 칸이거나, 일본어와 중국어의 폭 없는 빈칸이거나, 미리 적어 둔 줄바꿈이다
	var run: String = ""
	for ch in body:
		if ch != " " and ch != "\n" and ch != "\u200b":
			run += ch
			continue
		if run != "":
			words.append(run)
			seps.append(ch)
			run = ""
		elif ch == "\n" and not seps.is_empty():
			seps[seps.size() - 1] = ch
	if run != "":
		words.append(run)
		seps.append("")
	var n: int = words.size()
	if n == 0:
		return body
	var close: bool = Loc.lang == "ja" or Loc.lang == "zh_CN"      # 낱말 사이를 띄지 않는 말
	var gap: float = 0.0 if close else f.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	# 줄이 모자라 두 문장을 한 줄에 둘 때는 사이를 넓게 띄운다. 마침표를 찍지 않으므로 한 칸만 띄면 한 문장으로 읽힌다.
	var wide_gap: String = "  " if Loc.lang in Loc.NO_STOP else " "
	var spare: float = f.get_string_size(wide_gap, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x - gap
	var to := PackedFloat32Array([0.0])      # 앞에서부터 쌓은 폭
	var kept := PackedInt32Array([0, 0])     # kept[j] = 낱말 j 의 앞까지 적어 둔 줄바꿈의 수
	for k in n:
		to.append(to[k] + f.get_string_size(words[k], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + gap)
		kept.append(kept[k + 1] + (1 if seps[k] == "\n" else 0))
	var least: int = 1                       # 넘치지 않는 가장 적은 줄 수
	var own: int = 1                         # 적어 둔 줄바꿈을 다 지키는 가장 적은 줄 수
	var head: int = 0
	var own_head: int = 0
	for k in range(1, n):
		if to[k + 1] - to[head] - gap > width:
			least += 1
			head = k
		if seps[k - 1] == "\n" or to[k + 1] - to[own_head] - gap > width:
			own += 1
			own_head = k
	var best: String = body
	var low: float = INF
	var limit: int = maxi(least + 1, own)
	for rows in range(least, (limit if most == 0 else maxi(least, mini(limit, most))) + 1):
		var wide: int = n + 1
		var cost := PackedFloat32Array()     # cost[q * wide + j] = 낱말 j 개를 q 줄에 앉힌 값. 작을수록 좋다
		cost.resize((rows + 1) * wide)
		cost.fill(INF)
		cost[0] = 0.0
		var cut := PackedInt32Array()
		cut.resize((rows + 1) * wide)
		for q in range(1, rows + 1):
			for j in range(q, n + 1):
				var seam: float = _seam(words, seps, j) if j < n else 0.0
				for i in range(j - 1, q - 2, -1):
					var x: float = to[j] - to[i] - gap + spare * float(kept[j] - kept[i + 1])
					if x > width and j - i > 1:
						break
					var slack: float = (width - x) / width
					var c: float = cost[(q - 1) * wide + i] + slack * slack + seam + TORN * (kept[j] - kept[i + 1])
					if c < cost[q * wide + j]:
						cost[q * wide + j] = c
						cut[q * wide + j] = i
		if cost[rows * wide + n] >= low:
			continue
		low = cost[rows * wide + n]
		var got: String = ""
		var end: int = n
		for q in range(rows, 0, -1):
			var from: int = cut[q * wide + end]
			var line: String = words[from]
			for k in range(from + 1, end):
				line += (seps[k - 1] if seps[k - 1] != "\n" else wide_gap) + words[k]
			got = line + ("\n" + got if got != "" else "")
			end = from
		best = got
		if low < TORN * 0.5:
			break
	return best

# 낱말 j 의 앞에서 줄을 나누는 값. 작을수록 나누기 좋은 자리이다.
static func _seam(words: PackedStringArray, seps: PackedStringArray, j: int) -> float:
	var before: String = words[j - 1]
	var after: String = words[j]
	var tail: String = before.right(1)
	if seps[j - 1] == "\n":
		return -0.45
	if STOPS.contains(tail):
		return -0.40
	var c: float = 0.0
	if ",、，".contains(tail):
		c = -0.16
	elif Loc.lang == "ko":
		if before in LEAD or after == "수" or (before == "하나" and after == "더") or LEAN.any(func(t: String) -> bool: return after.begins_with(t)):
			return TORN
		if LOOSE.any(func(t: String) -> bool: return before.ends_with(t)):
			c = 0.12
	# 문장의 첫 낱말이나 끝 낱말만 홀로 떨어지지 않게 한다
	if j == 1 or STOPS.contains(words[j - 2].right(1)):
		c += 0.22
	if STOPS.contains(after.right(1)):
		c += 0.12
	return c
