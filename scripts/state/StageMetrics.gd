class_name StageMetrics
extends RefCounted

# 스테이지 하나를 도는 동안의 피격, 사망, 시간, 방별 시간, 처치, 경험치를 재고 클리어 때 기록으로 마감한다.
# 재는 구간은 맵을 고른 순간(begin_stage_metrics)부터 클리어(finalize_stage_metrics)까지이고, 사망 재시도도 같은 구간에 쌓인다.
# 저장되는 결과(hits_taken, recent_stage_hits, stage_time_log 등)는 GameState 에 있고 여기에는 재는 동안의 값만 있다.

const PERFECT: int = 150              # 한 번도 맞지 않거나 경비를 모두 잡고 나올 때 더 받는 점수(난이도로 곱하기 전)

var _stage_hits_base: int = 0        # 현재 스테이지 진입 시점 hits_taken 스냅샷
var stage_deaths_base: int = 0       # 현재 스테이지 진입 시점 death_count 스냅샷
# 스테이지 타이머 · wall clock이 아니라 _process delta 누적(2026-08-20). 일시정지(ESC 메뉴·
# 레벨업 카드) 중엔 _process가 멈추므로, 멈추고 메모하는 시간이 기록을 오염시키지 않는다.
# 맵 선택·브리핑은 원래 측정 창 밖(record_route_choice ~ on_stage_clear).
var _stage_timer_on: bool = false    # 스테이지 진입~클리어 동안만 누적
var _stage_play_secs: float = 0.0    # 현재 스테이지 활동 시간(초)
var _seg_play_secs: float = 0.0      # 현재 방(세그먼트) 활동 시간 · 스테이지 타이머와 동일 누적
var _stage_seg_times: Array = []
var _stage_kills_base: int = 0
var stage_xp_gained: int = 0

# GameState._process 가 부른다. 일시정지 중에는 불리지 않으므로 활동 시간만 쌓인다.
func tick(delta: float) -> void:
	if _stage_timer_on:
		_stage_play_secs += delta
		_seg_play_secs += delta

# 맵을 고른 순간 GameState.record_route_choice 가 부른다.
func begin_stage_metrics() -> void:
	# 실력 추적 baseline · 이 스테이지에 들어가기 직전 스냅샷. 죽음 재시도엔 재호출되지
	# 않으므로 baseline..on_stage_clear 한 창에 재시도의 피격·죽음이 모두 누적된다.
	_stage_hits_base = GameState.hits_taken
	stage_deaths_base = GameState.death_count
	_stage_timer_on = true
	_stage_play_secs = 0.0
	# 상세 런 로그(2026-08-18 사용자 "방별 타이머 등 자세하게") · 방별 스플릿·처치/스폰·XP.
	_seg_play_secs = 0.0
	_stage_seg_times = []
	GameState.stage_enemies_spawned = 0
	_stage_kills_base = GameState.kills_total
	stage_xp_gained = 0

# 방 체인 전환에서 Stage가 호출 · 방별 스플릿 기록.
func note_segment_split() -> void:
	_stage_seg_times.append(_seg_play_secs)
	_seg_play_secs = 0.0

# 적도 골도 없는 방(???)은 시간만 남긴다. 무피격 점수와 실력 판정에는 넣지 않는다.
func close_quiet_stage() -> void:
	_stage_timer_on = false
	GameState.last_stage_secs = _stage_play_secs
	GameState.run_play_secs += _stage_play_secs
	GameState.stage_time_log.append("%d|%s|%.1f" % [GameState.current_stage + 1, GameState.current_route_id, _stage_play_secs])

# 방금 깬 스테이지의 실력 지표를 최근 기록에 적재 (on_stage_clear에서 호출).
func finalize_stage_metrics() -> void:
	var hits: int = max(0, GameState.hits_taken - _stage_hits_base)
	var deaths: int = max(0, GameState.death_count - stage_deaths_base)
	_stage_timer_on = false
	GameState.last_stage_secs = _stage_play_secs
	# 런 정산 · 스테이지 소요 누적 + 맵별 상세 기록(페이싱·전멸 플레이 진단).
	GameState.run_play_secs += GameState.last_stage_secs
	var segs_txt: String = ""
	if _stage_seg_times.size() > 0:
		# 마지막 방 스플릿 마감 후 "seg:a+b+c" 항 구성(체인 맵만).
		_stage_seg_times.append(_seg_play_secs)
		var parts: Array = []
		for s in _stage_seg_times:
			parts.append("%.1f" % float(s))
		segs_txt = "|seg:" + "+".join(parts)
	GameState.stage_time_log.append("%d|%s|%.1f%s|kill:%d/%d|hit:%d|xp:%d" % [
		GameState.current_stage + 1, GameState.current_route_id, GameState.last_stage_secs, segs_txt,
		GameState.kills_total - _stage_kills_base, GameState.stage_enemies_spawned, hits, stage_xp_gained])
	# 수행 보너스 판정(2026-08-23) · 무피격 / 전원 직접 처치(kills_total은 환경 처치 미포함이라
	# 열차·낙석 킬은 자동 제외). 연습장에서는 주지 않는다.
	GameState.last_clear_nohit = false
	GameState.last_clear_allkill = false
	if not GameState.playground_active:
		if hits == 0:
			GameState.last_clear_nohit = true
			GameState.earn(PERFECT)
		if GameState.stage_enemies_spawned > 0 and GameState.kills_total - _stage_kills_base >= GameState.stage_enemies_spawned:
			GameState.last_clear_allkill = true
			GameState.earn(PERFECT)
	GameState.recent_stage_hits.append(hits)
	GameState.recent_stage_deaths.append(deaths)
	if GameState.recent_stage_hits.size() > 2:
		GameState.recent_stage_hits.pop_front()
	if GameState.recent_stage_deaths.size() > 2:
		GameState.recent_stage_deaths.pop_front()

# 최근 스테이지 수행으로 능숙도 판정. 데이터 없으면(첫 선택) "steady".
# 죽음이 있었거나 평균 피격이 잦으면 "struggling", 거의 안 맞았으면 "skilled".
const PERF_SKILLED_HITS_MAX: float = 1.0   # 평균 이 이하 피격 = 능숙
const PERF_STRUGGLE_HITS_MIN: float = 4.0  # 평균 이 이상 피격 = 고전
func competence_tier() -> String:
	if GameState.recent_stage_hits.is_empty():
		return "steady"
	var hit_sum: int = 0
	for h in GameState.recent_stage_hits:
		hit_sum += int(h)
	var avg_hits: float = float(hit_sum) / float(GameState.recent_stage_hits.size())
	var death_sum: int = 0
	for d in GameState.recent_stage_deaths:
		death_sum += int(d)
	if death_sum >= 1 or avg_hits >= PERF_STRUGGLE_HITS_MIN:
		return "struggling"
	if death_sum == 0 and avg_hits <= PERF_SKILLED_HITS_MAX:
		return "skilled"
	return "steady"

# 새 런. GameState.reset 과 start_main_game 이 부른다.
func reset_perf_metrics() -> void:
	GameState.hits_taken = 0
	_stage_hits_base = 0
	stage_deaths_base = 0
	_stage_timer_on = false
	_stage_play_secs = 0.0
	_seg_play_secs = 0.0
	GameState.recent_stage_hits = []
	GameState.recent_stage_deaths = []
	GameState.last_stage_secs = 0.0
	GameState.stage_enemies_spawned = 0
	GameState.last_clear_nohit = false
	GameState.last_clear_allkill = false
