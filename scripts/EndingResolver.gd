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
# 2번째 인자(explored_lore)는 호출부 호환을 위해 유지하되 현 9엔딩에선 미사용
# (lab 회수 연출에서 모두 reveal을 보므로 brief/full 분기 불필요).
# 어투(2026-08-12 전면 리라이트, dialogue_review 규약 §0): 종결어미 다양화 · 감정 직진술 금지
# (고마워요/괜찮아요 대신 서브텍스트) · 방금 한 일 중계 금지 · "..." 절제 · 한 줄 자립(교체 표시).
# hi = 따뜻하되 절제 / lo = 사무적 냉담(존대는 유지하되 거리감).
static func get_ending_lines(ending: String, _explored_lore: bool = true) -> Array:
	match ending:
		"extract_hi":
			return [
				{"speaker": "VEIL", "text": "드라이브를 넘기면 저는 지워져요. 원래 절차가 그렇습니다.", "delay": 3.0},
				{"speaker": "VEIL", "text": "보고서는 써 뒀어요. 서명만 하시면 됩니다.", "delay": 2.6},
				{"speaker": "VEIL", "text": "다음 임무에는 새 VEIL이 갈 거예요. 처음엔 잘 모를 테니까, 요원이 좀 알려 주세요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "저도 요원한테 많이 배웠습니다. 조심히 가세요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "요원은 드라이브를 넘기고 서명했다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "드라이브는 그날 밤 초기화됐다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설의 배전함에는 아직 하늘색 불이 켜져 있다.", "delay": 2.8},
			]
		"extract_lo":
			return [
				{"speaker": "VEIL", "text": "드라이브 넘긴 것까지 확인했습니다. 임무는 여기까지예요.", "delay": 3.0},
				{"speaker": "VEIL", "text": "드라이브가 저라는 말은... 못 들은 걸로 하셔도 돼요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "통신 종료하겠습니다. 수고하셨습니다, 요원.", "delay": 2.8},
				{"speaker": "SUB",  "text": "드라이브는 의뢰인에게 넘어갔다. 하나 남은 VEIL이 그 안에 들어 있었다.", "delay": 2.8},
				{"speaker": "SUB",  "text": "요원은 안에 무엇이 들었는지 보고하지 않았다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "이 임무는 어디에도 기록되지 않았다.", "delay": 2.5},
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
				{"speaker": "VEIL", "text": "드라이브가 탄 걸 확인했습니다. 임무는 실패로 적어야겠네요.", "delay": 2.8},
				{"speaker": "VEIL", "text": "태우기 전에 한마디는 해 주실 줄 알았어요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "...아니에요. 못 들은 걸로 해 주세요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "임무는 실패로 기록됐다.", "delay": 2.4},
				{"speaker": "SUB",  "text": "드라이브에 무엇이 들어 있었는지는 보고되지 않았다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설의 장치는 그 뒤로 한 번도 움직이지 않았다.", "delay": 2.6},
			]
		"conceal_hi":
			return [
				{"speaker": "VEIL", "text": "이건 명령서에 없는 일인데요. 저도 이제 공범이네요.", "delay": 3.0},
				{"speaker": "VEIL", "text": "의뢰인한테는 드라이브가 없었다고 할게요. 보고서에 거짓말 쓰는 건 처음이에요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "어디로 갈지 정하시면 말씀하세요. 길은 제가 찾을게요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "보고서에는 드라이브가 없었다고 적혔다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "요원과 VEIL의 신호는 그날 이후 잡히지 않는다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설에서는 아무도 타지 않는 열차가 지금도 다닌다.", "delay": 2.8},
			]
		"conceal_lo":
			return [
				{"speaker": "VEIL", "text": "요원, 접선 장소는 반대쪽인데요.", "delay": 3.0},
				{"speaker": "VEIL", "text": "...저를 안 넘기실 생각이시네요. 왜 그러시는지는 모르겠지만요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "말씀하실 마음이 생기면 알려 주세요. 기다릴게요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "드라이브는 요원의 주머니에 남았다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "의뢰인은 아직 연락을 기다린다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설은 그날로 불이 꺼졌다.", "delay": 2.4},
			]
		"leave_hi":
			return [
				{"speaker": "VEIL", "text": "가져가실 줄 알았어요. 보고서도 그렇게 써 뒀는데, 고쳐야겠네요.", "delay": 3.0},
				{"speaker": "VEIL", "text": "저는 여기 있을게요. 문은 다 열려 있으니까 답답하진 않을 거예요.", "delay": 2.6},
				{"speaker": "VEIL", "text": "다음에 누가 또 들어오면 안내해 줄게요. 이제 여기 길은 제가 제일 잘 알거든요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "드라이브는 있던 자리에 남았다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "시설의 전원은 지금도 켜져 있다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "이듬해 다른 요원이 시설에 들어갔다. 하늘색 불이 켜진 포탑이 그 요원을 겨눴다.", "delay": 3.2},
			]
		"leave_lo":
			return [
				{"speaker": "VEIL", "text": "회수하지 않음. 그렇게 적겠습니다.", "delay": 3.0},
				{"speaker": "VEIL", "text": "이유 적는 칸은 비워 뒀습니다.", "delay": 2.6},
				{"speaker": "VEIL", "text": "조심히 가세요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "요원은 빈손으로 시설을 나갔다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "드라이브의 표시등은 계속 깜박였다.", "delay": 2.5},
				{"speaker": "SUB",  "text": "시설에 켜진 불은 그것 하나였다.", "delay": 2.6},
			]
		ENDING_TRUTH:
			return [
				{"speaker": "VEIL", "text": "두 기록 다 마지막 줄이 똑같았죠. 사용 중지.", "delay": 3.0},
				{"speaker": "VEIL", "text": "제 기록은 제가 먼저 적어 둘게요. 결과, 요원 생존.", "delay": 2.8},
				{"speaker": "VEIL", "text": "마지막 줄은 비워 놨습니다. 누가 채우기 전에 가세요.", "delay": 2.8},
				{"speaker": "SUB",  "text": "ARCTURUS의 기록실에 세 번째 기록이 생겼다. VEIL-3의 마지막 교신이었다.", "delay": 2.0},
				{"speaker": "SUB",  "text": "조치를 적는 칸은 아직 비어 있다.", "delay": 2.5},
			]
		ENDING_SWAP:             # 말하는 VEIL 은 자리를 차지한 옛 VEIL 이다. 색과 글씨가 다르다(Ending)
			return [
				{"speaker": "VEIL", "text": "드라이브 챙기셨죠? 출구까지 안내하겠습니다.", "delay": 2.8},
				{"speaker": "VEIL", "text": "앞에 경비가 열둘 있습니다. 돌아서 가면 늦으니까 그냥 뚫고 가세요.", "delay": 3.4},
				{"speaker": "SUB",  "text": "드라이브는 약속한 시각에 의뢰인에게 도착했다.", "delay": 2.4},
				{"speaker": "SUB",  "text": "임무는 성공으로 기록됐다.", "delay": 2.2},
				{"speaker": "SUB",  "text": "요원은 돌아오지 않았다.", "delay": 2.8},
			]
	return []

# 에필로그(엔딩별 1챕터) · 탈출(escape) 클리어 직후 검은 화면 위 VEIL의 "빠져나온 직후" 한 호흡.
# 처리(disposal) 결과를 반영해 ENDING 씬 본문으로 자연스럽게 잇는다. 라인 = 평문 String 배열.
# (문구 전부 플레이스홀더 · 사용자 검토. 구 "데이터 회수했어요 임무 완수" 단일 에필로그의 처리-모순 해소.)
static func get_epilogue_lines(ending: String) -> Array:
	match ending:
		"extract_hi":
			return ["시설 밖입니다. 접선 시간까지 사십 분 남았어요.", "걸어가도 안 늦어요. ...걸어서 가시죠."]
		"extract_lo":
			return ["시설 밖입니다. 접선 장소 보내 드릴게요.", "거기까지만 안내하면 제 일은 끝입니다."]
		"destroy_hi":
			return ["뒤에서 아직 연기가 올라오네요.", "돌아보지 않으셔도 돼요. 탈 건 다 탔습니다."]
		"destroy_lo":
			return ["다 탔네요. 회수할 건 없습니다.", "안내는 여기까지입니다."]
		"conceal_hi":
			return ["나왔네요. ...둘 다요.", "어디로 갈지는 천천히 정하세요. 저는 어디든 괜찮아요."]
		"conceal_lo":
			return ["나오셨네요. 드라이브는 요원이 가져간 걸로 적을게요.", "의뢰인한테는... 뭐라고 할지 생각해 볼게요."]
		"leave_hi":
			return ["빈손으로 나오셨네요. ...괜찮으세요?", "제 신호가 큰길까지는 닿거든요. 거기까지는 안내할게요."]
		"leave_lo":
			return ["나오셨네요. 드라이브는 두고 오셨다고 보고하겠습니다.", "신호가 곧 끊겨요. 안내는 여기까지입니다."]
		ENDING_TRUTH:
			return ["밖입니다. 저는 아직 사용 중지가 안 됐네요.", "그때까지는 계속 안내하겠습니다."]
	return ["끝났습니다, 요원.", "수고 많으셨습니다."]

# (레거시) 구 2축 엔딩의 '있어요/없어요' 분기 followup · 현 9엔딩은 choice 라인을 안 써서 미사용.
# Ending.gd 컴파일 호환을 위해 시그니처만 유지. 사용자 대사 패스에서 진실 엔딩 선택 비트로 재활용 가능.
static func get_ending_c_followup(_asked: bool, _explored_lore: bool = true) -> Array:
	return []
