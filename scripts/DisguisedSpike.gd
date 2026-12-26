extends Node2D
class_name DisguisedSpike
# ─── §4 거짓 렌더(라이벌 VEIL) · 가시 함정을 "안전한 바닥"으로 위장 ───
# 가짜 VEIL이 렌더를 강탈해 진짜 가시를 숨긴다(플레이어에겐 평범한 바닥으로 보임).
# 위장한 적(Enemy.disguise_as)의 함정 버전 · 같은 §4.1 공정 규칙을 따른다:
#   ① 항상 tell(바닥 위 붉은 지직거림 _FloorGlitch, 원거리 가독) · 주의 깊으면 항상 알아챔.
#   ② 신뢰가 지각을 산다 · register_band=="warm"이면 리빌 반경이 넓어져 더 일찍 드러남.
#   ③ 드물어야 무섭다 · 맵당 소수(MapData deceit_spikes).
#   ④ 하드하되 fair · 데미지 zone은 처음부터 활성(밟으면 실제 피해). 단 위 tell이 항상 있으니
#      "속았다"는 내 부주의 탓이지 운빨이 아니다. 밟는 순간에도 정체가 드러난다(거짓이 노출됨).
#
# 보이는 차례(2026-12-26): 구멍 난 철판은 숨길 수 없어 처음부터 끝까지 보인다. 그 위에 숨긴 가시의 윤곽이 붉게 비치고(_FloorGlitch),
#   드러나기 조금 전에 끝이 먼저 홈 밖으로 나오고, 드러나면 단숨에 솟는다. 표시가 꺼져 있는 틈은 없다.
#
# 사용법(Stage): _build_spike로 진짜 가시(시각+데미지 zone)를 만든 뒤 시각 노드만 넘겨 숨기고,
#   이 노드를 가시 중심(center_x, base_y)에 add_child. 근접/밟기 시 reveal()로 진짜 모습 복원.

const REVEAL_RANGE: float = 150.0        # 근접 리빌 기본 반경(적 70보다 큼 · 밟기 전 알 기회)
const REVEAL_RANGE_WARM_BONUS: float = 60.0   # 신뢰 warm이면 더 일찍 드러남(§4.1 "신뢰가 지각을 산다")
const PEEK_AHEAD: float = 140.0          # 드러나는 거리보다 이만큼 먼저 끝이 나온다. 달려오면 반 초 앞이다
const PEEK_RISE: float = 0.30            # 그때 나와 있는 몫

var _revealed: bool = false
var _visuals: Array = []          # 숨겨둘 진짜 가시 시각(CanvasItem) · 리빌 시 노출
var _tell: Node2D = null          # 항상 켜진 지직거림 tell
var _player: Node2D = null
var _rise: float = 0.0            # 가시가 솟은 몫
var band_w: float = 120.0         # 위장 바닥 폭(tell 밴드 폭)

# Stage가 만든 진짜 가시 시각 노드들을 넘겨받아 숨기고, tell을 켠다.
func setup(visual_nodes: Array, w: float) -> void:
	band_w = w
	_visuals = visual_nodes
	_raise(0.0)
	_tell = _FloorGlitch.new()
	_tell.owner_ref = self
	_tell.band_w = band_w
	add_child(_tell)

func _raise(v: float) -> void:
	_rise = v
	for n in _visuals:
		if is_instance_valid(n) and n is Node2D:
			DeviceArt.raise(n as Node2D, v)

func reach() -> float:
	return REVEAL_RANGE + (REVEAL_RANGE_WARM_BONUS if GameState.veil_register_band() == "warm" else 0.0)

func _find_player() -> Node2D:
	if _player != null and is_instance_valid(_player):
		return _player
	var arr: Array = get_tree().get_nodes_in_group("player")
	if arr.size() > 0:
		_player = arr[0]
	return _player

func _process(delta: float) -> void:
	var want: float = 1.0
	if not _revealed:
		var p: Node2D = _find_player()
		if p == null:
			return
		var far: float = global_position.distance_to(p.global_position)
		if far < reach():
			reveal()
		else:
			want = PEEK_RISE if far < reach() + PEEK_AHEAD else 0.0
	if _rise != want:
		_raise(move_toward(_rise, want, delta * (9.0 if _revealed else 3.0)))
	elif _revealed:
		set_process(false)

# 진짜 가시 노출 · 근접(위) 또는 밟는 순간(StageTerrain._on_spike_touched)에 호출.
func reveal() -> void:
	if _revealed:
		return
	_revealed = true
	for n in _visuals:
		if is_instance_valid(n) and n is CanvasItem:
			var ci: CanvasItem = n
			# 언마스크 · 짧은 바이올렛 글리치 플래시(위장 적 _reveal_disguise와 동형 톤).
			ci.modulate = Color(1.8, 1.4, 1.9)
			ci.create_tween().tween_property(ci, "modulate", Color(1, 1, 1), 0.25)
	SfxPlayer.play_at("bestiary_first_seen", global_position)
	if _tell != null:
		_tell.queue_free()
		_tell = null

# ─── 숨긴 가시가 붉게 비쳐 나오는 지직거림 tell ───
# 지우다 만 그림처럼 가시의 윤곽이 세 토막으로 어긋나 떨린다. 붉은 네모와 세로줄로 그렸을 때는 무엇이 있다는 말인지 읽히지 않았다.
# 1.4초마다 한 번 짙어지는 것은 위장한 적의 지직거림(EnemyGlitchTell)과 같은 박자이고, 그 사이에도 꺼지지 않는다. 다가갈수록 짙어진다.
class _FloorGlitch extends Node2D:
	const TOP: Array[float] = [0.0, 0.38, 0.72, 1.0]      # 토막의 높이
	var owner_ref: DisguisedSpike = null
	var band_w: float = 120.0
	var t: float = 0.0
	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
	func _draw() -> void:
		var low: float = 0.34
		var p: Node2D = owner_ref._find_player()
		if p != null:
			var far: float = owner_ref.global_position.distance_to(p.global_position)
			low = lerpf(0.30, 0.66, smoothstep(900.0, owner_ref.reach(), far))
			if GameState.veil_register_band() == "warm":
				low = minf(0.80, low + 0.16)
		var beat: float = fmod(t, 1.4)
		var a: float = lerpf(low, 1.0, 1.0 - beat / 0.5) if beat < 0.5 else low
		var red := Color(1.0, 0.18, 0.30, a)
		var from: Vector2 = Depth.eye(self)
		var pts := PackedVector2Array()
		var tri := PackedVector2Array()
		var kind: float = floorf(t * 10.0)
		var cells: int = maxi(2, int((band_w - 14.0) / DeviceBaked.SPIKE_PITCH) + 1)
		for s in DeviceBaked.spike_spots(cells):
			var foot: Vector2 = Depth.seen(global_position + Vector2(s.x, 6.0), -s.z, from) - global_position
			for k in 3:
				var off: float = roundf(sin(kind * 2.4 + float(k) * 2.1 + s.x * 0.05) * (0.9 + 0.8 * float(k)))
				var y0: float = foot.y - DeviceBaked.SPIKE_TALL * TOP[k]
				var y1: float = foot.y - DeviceBaked.SPIKE_TALL * TOP[k + 1]
				var h0: float = 4.2 * (1.0 - TOP[k])
				var h1: float = 4.2 * (1.0 - TOP[k + 1])
				var x: float = foot.x + off
				pts.append_array(PackedVector2Array([Vector2(x - h0, y0), Vector2(x - h1, y1), Vector2(x + h0, y0), Vector2(x + h1, y1)]))
				tri.append_array(PackedVector2Array([Vector2(x - h0, y0), Vector2(x - h1, y1), Vector2(x + h1, y1), Vector2(x - h0, y0), Vector2(x + h1, y1), Vector2(x + h0, y0)]))
		var idx := PackedInt32Array(range(tri.size()))
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, tri, PackedColorArray([Color(red, a * 0.30)]))
		draw_multiline(pts, red, 1.4)
