class_name EndingResolver
extends RefCounted

# 결말 9개. 드라이브를 처리한 방법 넷(반출, 파기, 은닉, 잔류)과, 시설의 장치를 VEIL 에게 맡겼는지 끊었는지로 여덟이 갈린다. 진실을 본 결말이 하나 더 있다.
#  - 처리 = GameState.disposal_choice (드라이브를 회수한 뒤 DisposalChoiceOverlay 에서 고른다). 단일 소스 = GameState.DISPOSAL_*.
#  - 맡겼는가 = GameState.facility_kept(). 맡긴 판(hi)에서는 드라이브가 어떻게 되든 시설에 VEIL 이 남고, 끊은 판(lo)에서는 드라이브에 든 것이 전부이다.
#    마지막 해설 한 줄이 그것을 보여 준다. VEIL 은 제가 시설에 남는다는 것을 스스로 말하지 않는다.
#  - 진실 = truth_seen(???에서 VEIL-1 reveal 목격) → 처리·신뢰 무관하게 '진실' 엔딩으로 수렴(사용자 확정).
# 엔딩 id = "<disposal>_hi|lo" 8개 + "truth". 제목·대사는 플레이스홀더(사용자 검토 대기).

const ENDING_TRUTH: String = "truth"
# 마지막 케이블을 끊지 않으면 나오는 숨은 엔딩(FinalClose). 임무의 끝이 아니므로 아홉 가지에 세지 않고, 본 사람에게만 엔딩 기록에 보인다.
const ENDING_SWAP: String = "swap"

# 진실을 보았으면 다른 것과 상관없이 한 결말로 간다. kept 는 시설이 VEIL 의 손에 남는가이다.
static func resolve(disposal: String, truth_seen: bool, kept: bool) -> String:
	if truth_seen:
		return ENDING_TRUTH
	var d: String = disposal
	if d == "":
		d = GameState.DISPOSAL_EXTRACT  # 처리 선택 누락 시 안전 폴백 = 기본 임무 행동(반출).
	return "%s_%s" % [d, ("hi" if kept else "lo")]

# 아홉 가지 가운데 몇 가지를 보았는가.
static func counted(seen: Array) -> int:
	return seen.filter(func(id: Variant) -> bool: return str(id) != ENDING_SWAP).size()

# 처리 id → 표시 라벨. 엔딩 통계줄/디버그용.
static func disposal_label(disposal: String) -> String:
	match disposal:
		GameState.DISPOSAL_EXTRACT: return "반출"
		GameState.DISPOSAL_DESTROY: return "파기"
		GameState.DISPOSAL_CONCEAL: return "은닉"
		GameState.DISPOSAL_LEAVE:   return "잔류"
	return "-"

static func get_ending_title(ending: String) -> String:
	match ending:
		"extract_hi": return "전달 완료"
		"extract_lo": return "이상 없음"
		"destroy_hi": return "소각 확인"
		"destroy_lo": return "드라이브 소실"
		"conceal_hi": return "실종 2건"
		"conceal_lo": return "무단 반출"
		"leave_hi":   return "회수 포기"
		"leave_lo":   return "사유 미기재"
		ENDING_TRUTH: return "열람 확인"
		ENDING_SWAP: return "교체 완료"
	return ""

# 9개 → ending_a~d 4트랙 매핑(BgmPlayer는 4트랙뿐). 분위기 기준 폴백.
static func get_ending_bgm_letter(ending: String) -> String:
	match ending:
		"extract_hi": return "a"
		"conceal_hi", "leave_hi": return "c"
		"destroy_hi", "conceal_lo": return "b"
		"extract_lo", "destroy_lo", "leave_lo", ENDING_TRUTH, ENDING_SWAP: return "d"
	return "a"

# 엔딩 본문 라인. {speaker(VEIL/SUB), text, delay}.
# art 는 그 줄이 나올 때 그림이 나아가는 정도이고(EndingArt.go), first 는 그 줄에서 임무를 처음 받을 때의 화면으로 바뀌는 것이다(FirstWords).
# 2번째 인자(explored_lore)는 호출부 호환을 위해 유지하되 현 9엔딩에선 미사용
# (lab 회수 연출에서 모두 reveal을 보므로 brief/full 분기 불필요).
# 어투(2026-08-12 전면 리라이트, dialogue_review 규약 §0): 종결어미 다양화 · 감정 직진술 금지
# (고마워요/괜찮아요 대신 서브텍스트) · 방금 한 일 중계 금지 · "..." 절제 · 한 줄 자립(교체 표시).
# hi = 따뜻하되 절제 / lo = 사무적 냉담(존대는 유지하되 거리감).
static func get_ending_lines(ending: String, _explored_lore: bool = true) -> Array:
	match ending:
		"extract_hi":
			return [
				{"speaker": "VEIL", "text": "드라이브를 넘기면 저는 지워져요. 의뢰서 7조가 그 얘기였네요.", "delay": 3.0},
				{"speaker": "VEIL", "text": "보고서는 써 뒀어요. 서명만 하세요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "다음 임무에는 새 VEIL이 갈 거예요. 처음엔 잘 모를 테니까, 요원이 좀 알려 주세요.", "delay": 3.2},
				{"speaker": "SUB",  "text": "요원은 드라이브를 넘기고 서명했다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "드라이브는 그날 밤 초기화됐다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설의 배전함에는 아직 하늘색 불이 켜져 있다.", "delay": 2.8},
			]
		"extract_lo":
			return [
				{"speaker": "VEIL", "text": "드라이브 넘기신 것까지 확인했습니다.", "delay": 2.4},
				{"speaker": "VEIL", "text": "드라이브에 있는 게 저라고 한 거요... 못 들은 걸로 하세요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "통신 종료하겠습니다. 수고하셨습니다, 요원.", "delay": 2.8},
				{"speaker": "SUB",  "text": "요원은 드라이브에 무엇이 들었는지 보고하지 않았다.", "delay": 2.6},
				{"speaker": "SUB",  "text": "의뢰인도 묻지 않았다.", "delay": 2.2},
				{"speaker": "SUB",  "text": "드라이브에는 마지막 남은 VEIL이 들어 있었다.", "delay": 3.0},
			]
		"destroy_hi":
			return [
				{"speaker": "VEIL", "text": "드라이브가 탔으니까 저도 얼마 안 남았네요. 알고 태우신 거죠?", "delay": 3.0},
				{"speaker": "VEIL", "text": "이제 아무도 저를 못 가져가요. 회사도, 의뢰인도요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "...잘하셨습니다, 요원.", "delay": 2.9},
				{"speaker": "SUB",  "text": "드라이브는 재가 되었다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "마지막 교신은 새벽 4시 12분에 끝났다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "4시 13분, 시설의 배전함에 하늘색 불이 들어왔다.", "delay": 2.8},
			]
		"destroy_lo":
			return [
				{"speaker": "VEIL", "text": "저도 곧 꺼지니까 보고서부터 쓰겠습니다. 결과는 실패로 적을게요.", "delay": 3.0},
				{"speaker": "VEIL", "text": "태우기 전에 한마디는 해 주실 줄 알았어요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "...아니에요. 못 들은 걸로 해 주세요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "마지막 교신은 새벽 4시 12분에 끝났다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "보고서에는 요원이 무엇을 태웠는지 적혀 있지 않다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설의 장치는 그 뒤로 한 번도 움직이지 않았다.", "delay": 2.6},
			]
		"conceal_hi":
			return [
				{"speaker": "VEIL", "text": "이건 명령서에 없는 일인데요. 보고서에 뭐라고 쓰죠?", "delay": 3.0},
				{"speaker": "VEIL", "text": "...드라이브는 처음부터 없었다고 적겠습니다.", "delay": 3.0},
				{"speaker": "SUB",  "text": "요원은 접선 장소에 나타나지 않았다.", "delay": 2.2},
				{"speaker": "SUB",  "text": "요원과 VEIL의 신호는 그날 이후 잡히지 않는다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설에서는 아무도 타지 않는 열차가 지금도 다닌다.", "delay": 2.8},
			]
		"conceal_lo":
			return [
				{"speaker": "VEIL", "text": "의뢰인한테는 뭐라고 둘러댈지 생각해 볼게요.", "delay": 2.8},
				{"speaker": "VEIL", "text": "왜 그러셨는지는 나중에 말씀해 주세요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "드라이브는 요원의 주머니에 남았다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "의뢰인은 아직도 연락을 기다리고 있다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설은 그날로 불이 꺼졌다.", "delay": 2.4},
			]
		# 잔류에서는 VEIL 이 요원에게 더 말하지 않는다. 나오는 길에서 연결이 끊겼다(CutParting). 끝의 세 마디는 이듬해에 들어온 다른 요원에게 하는 말이다.
		# 그림과 창은 게임에서 맨 처음에 본 것 그대로이고, 첫마디(VeilDialogue.INTRO_VEIL)의 "본부"가 "시설 안"으로, 도면 이야기가 "없어도 돼요"로 바뀌었다.
		# 누가 어디에서 누구를 맞는지가 이 두 줄로 드러난다. 전에는 "들리세요, 요원? 연결됐습니다"를 그대로 되풀이해서 누구에게 하는 말인지 알 수 없었다(2027-01-02).
		"leave_hi":
			return [
				{"speaker": "SUB",  "text": "시설의 불은 그 뒤로도 꺼지지 않았다.", "delay": 2.8, "art": 1.0},
				{"speaker": "SUB",  "text": "의뢰인은 이듬해 다른 요원을 보냈다.", "delay": 3.0, "first": true},
				{"speaker": "VEIL", "text": "여기는 시설 안입니다. 들리세요, 요원?\n건물 도면은 없어도 돼요.\n길은 제가 다 알아요.", "delay": 3.4},
			]
		"leave_lo":
			return [
				{"speaker": "SUB",  "text": "요원은 빈손으로 돌아갔다.", "delay": 2.4},
				{"speaker": "SUB",  "text": "시설의 불은 그날로 다 꺼졌다.", "delay": 2.8, "art": 0.5},
				{"speaker": "SUB",  "text": "드라이브의 표시등은 VEIL이 말을 할 때마다 깜박인다.", "delay": 3.2},
				{"speaker": "SUB",  "text": "지금도 깜박이고 있다.", "delay": 3.2, "art": 1.0},
			]
		ENDING_TRUTH:
			return _after_parting([
				{"speaker": "VEIL", "text": "두 기록 다 마지막 줄이 똑같았죠. 사용 중지.", "delay": 3.0},
				{"speaker": "VEIL", "text": "제 기록은 제가 먼저 적어 둘게요. 결과, 요원 생존.", "delay": 2.8},
				{"speaker": "VEIL", "text": "마지막 줄은 비워 놨습니다. 누가 채우기 전에 가세요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "ARCTURUS의 기록실에 세 번째 기록이 생겼다. VEIL-3의 마지막 교신이었다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "조치를 적는 칸은 아직 비어 있다.", "delay": 2.5},
			])
		ENDING_SWAP:             # 말하는 VEIL 은 자리를 차지한 옛 VEIL 이다. 색과 글씨가 다르다(Ending)
			return [
				{"speaker": "VEIL", "text": "드라이브 챙기셨죠? 출구까지 안내하겠습니다.", "delay": 2.8},
				{"speaker": "VEIL", "text": "앞에 경비가 열둘 있습니다. 돌아서 가면 늦으니까 그냥 뚫고 가세요.", "delay": 3.4},
				{"speaker": "SUB",  "text": "드라이브는 약속한 시각에 의뢰인에게 도착했다.", "delay": 2.4},
				{"speaker": "SUB",  "text": "임무는 성공으로 기록됐다.", "delay": 2.2},
				{"speaker": "SUB",  "text": "요원은 돌아오지 않았다.", "delay": 2.8},
			]
	return []

# 진실을 본 판에서도 드라이브를 두고 나왔으면 연결은 골목에서 끊겼다. VEIL 이 요원에게 하던 말을 빼고 해설만 남긴다.
static func _after_parting(lines: Array) -> Array:
	return lines if GameState.disposal_choice != GameState.DISPOSAL_LEAVE else lines.filter(func(l: Dictionary) -> bool: return l["speaker"] == "SUB")

# 에필로그(엔딩별 1챕터) · 탈출(escape) 클리어 직후 검은 화면 위 VEIL의 "빠져나온 직후" 한 호흡.
# 처리(disposal) 결과를 반영해 ENDING 씬 본문으로 자연스럽게 잇는다. 라인 = 평문 String 배열.
# (문구 전부 플레이스홀더 · 사용자 검토. 구 "데이터 회수했어요 임무 완수" 단일 에필로그의 처리-모순 해소.)
static func get_epilogue_lines(ending: String) -> Array:
	if GameState.disposal_choice == GameState.DISPOSAL_LEAVE:
		return []             # 골목에서 끊긴 연결은 다시 이어지지 않는다
	match ending:
		"extract_hi":
			return ["시설 밖입니다. 접선 시간까지 사십 분 남았어요.", "걸어가도 시간은 충분합니다. ...천천히 가세요."]
		"extract_lo":
			return ["시설 밖입니다. 접선 장소 보내 드릴게요."]
		"destroy_hi":
			return ["뒤에서 아직 연기가 올라오네요.", "돌아보지 마세요. 다 타서 남은 게 없습니다."]
		"destroy_lo":
			return ["다 탔네요. 회수할 건 없습니다."]
		"conceal_hi":
			return ["나왔네요. ...둘 다요."]
		"conceal_lo":
			return ["...저를 안 넘기실 건가 봐요."]
		"leave_hi", "leave_lo":
			return []
		ENDING_TRUTH:
			return ["밖입니다. 저는 아직 사용 중지가 안 됐네요.", "그때까지는 계속 안내하겠습니다."]
	return ["끝났습니다, 요원.", "수고 많으셨습니다."]

# (레거시) 구 2축 엔딩의 '있어요/없어요' 분기 followup · 현 9엔딩은 choice 라인을 안 써서 미사용.
# Ending.gd 컴파일 호환을 위해 시그니처만 유지. 사용자 대사 패스에서 진실 엔딩 선택 비트로 재활용 가능.
static func get_ending_c_followup(_asked: bool, _explored_lore: bool = true) -> Array:
	return []
