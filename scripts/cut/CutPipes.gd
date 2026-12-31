class_name CutPipes
extends Node2D

# 배전함 하나가 거느린 배관. 배전함에서 케이블이 두 쪽으로 뻗어 여러 끝(분출구나 관)을 차례로 지난다. 끝을 어떻게 쓰는지는 물려받은 쪽이 적는다
# (바닥의 증기는 CutSteam, 천장의 뜨거운 물은 CutDrip, 레일에 매달린 추는 CutWeight). 여기서는 박자와 케이블의 빛과 이어받는 물결만 돌본다.
#
#   빼앗기 전: 끝을 두 패로 나누어 번갈아 부른다. 부를 때마다 보랏빛이 배전함에서 바깥으로 몰려간다.
#   이어받는 순간: 하늘빛이 빠진 케이블의 끝으로 들어가 바깥으로 나아가고, 그 빛이 닿은 끝부터 차례로 크게 일한다. 어디까지 VEIL 의 것이 되었는지가 빛으로 보인다.
#   그다음: 끝마다 저 혼자 적을 기다린다.

const QUIET: float = 0.9                 # 요원에게서 이만큼(화면의 배) 넘게 떨어진 끝은 소리를 내지 않는다

var stage: CutStage = null
var box: CutBox = null                   # 맡긴 장치에는 없다
var guest: bool = false                  # 다른 장치의 배전함을 함께 쓴다. 기둥과 신호등은 그 장치의 것이다
var lines: Array[CutCable] = []          # 배전함에서 왼쪽과 오른쪽으로 뻗은 케이블
var ours: bool = false
var spent: bool = false                  # 요원이 끊기로 한 장치라 VEIL 이 잇지 않고, 합선으로 한 번 크게 터지고 멎는다
var hum: float = 0.0                     # 이어받은 순간의 빛(0~1)
var beat: float = 1.6                    # 두 패가 번갈아 일하는 사이(초)
var call_k: float = 0.7                  # 그 가운데 보랏빛이 몰려가는 동안
var _ends: Array[Node2D] = []            # 왼쪽부터
var _far: PackedFloat32Array = PackedFloat32Array()      # 끊긴 자리에서 케이블을 따라 잰 거리
var _of: PackedInt32Array = PackedInt32Array()           # 어느 케이블에 달렸는가
var _due: PackedByteArray = PackedByteArray()            # 아직 하늘빛이 닿지 않았는가
var _mute: PackedByteArray = PackedByteArray()           # 재머가 막고 있어 VEIL 이 쓰지 못하는가
var _held_back: PackedByteArray = PackedByteArray()           # 이어받는 순간에 막혀 있어서 크게 한 번 일하는 것을 미뤘는가
var _t: float = 0.0
var _turn: int = 0                      # 처음에는 둘째 끝의 패부터 부른다. 들어서자마자 달려 나간 요원이 첫 구멍에서 막히지 않는다
var _waving: bool = false
var _light: Node2D = null
var _head: MeshInstance2D = null         # 배전함과 같은 기둥에 달린 신호등. 누가 쥐었는지 보인다
var _head_at := Vector2.INF
var _lit: int = -1

# ─── 물려받은 쪽이 채우는 것 ───

# 옛 VEIL 이 부른다. 조금 뒤에 일한다.
func _call(_end: Node2D) -> void:
	pass

# 케이블이 끊겼다. 하던 일을 멈춘다.
func _halt(_end: Node2D) -> void:
	pass

# 하늘빛이 막 닿았다. 크게 한 번 일하고 VEIL 의 것이 된다.
func _greet(_end: Node2D) -> void:
	pass

# 빼앗기 전과 이어받은 다음에 매 틱.
func _work(_delta: float) -> void:
	pass

# 장치의 종류(GameState.held 의 열쇠).
func _kind() -> String:
	return ""

# 맡긴 배관의 끝 하나를 끈다.
func _quench(_end: Node2D) -> void:
	pass

# 끝 하나의 임자가 싸움 없이 바뀐다. on 이면 VEIL 의 것이 되고, 아니면 옛 VEIL 의 것으로 돌아간다(lend, lose).
func _dye(_end: Node2D, _on: bool) -> void:
	pass

# 합선이 닿은 끝. 이어받을 때와 똑같이 크게 한 번 일하되 곧 꺼진다.
func _blast_out(end: Node2D) -> void:
	_greet(end)
	if await stage.rest(0.9) and is_inside_tree():
		_quench(end)

# 옛 VEIL 이 쥔 동안 매 틱. 두 패를 번갈아 부른다. 박자가 아니라 밑으로 들어온 것을 보고 움직이는 장치(CutWeight)는 이것을 바꾼다.
func _beat(delta: float) -> void:
	_t += delta
	if _t >= beat:
		_t -= beat
		_turn = 1 - _turn
		for i in _ends.size():
			if i % 2 == _turn:
				_call(_ends[i])
	var hot: float = 1.0 if _t < call_k else 0.0
	for c in lines:
		c.rush = move_toward(c.rush, hot, delta * 6.0)

# 케이블이 이 끝에 물리는 x.
func _tap(end: Node2D) -> float:
	return end.global_position.x

# ─── 세우기 ───

# 끝들을 케이블로 잇는다. run_y 는 케이블이 지나는 높이, tip_y 는 맨 끝에서 장치로 꽂히는 높이, turn_y 는 배전함 쪽에서 마지막으로 붙들린 높이, apart 는 거기에서 배전함의 가운데까지 떨어진 거리다.
func _wire(at: Vector2, run_y: float, tip_y: float, turn_y: float, apart: float, ends: Array[Node2D]) -> void:
	position = at
	z_index = -1
	_ends = ends
	_ends.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.x < b.global_position.x)
	if not guest:
		box = CutBox.of(at)
		box.plugs = []
	for e in _ends:
		_far.append(0.0)
		_of.append(0)
		_due.append(1)
	for side: float in [-1.0, 1.0]:
		var mine: Array[int] = []
		for i in _ends.size():
			if signf(_ends[i].global_position.x - at.x) == side:
				mine.append(i)
		if mine.is_empty():
			continue
		mine.sort_custom(func(a: int, b: int) -> bool: return absf(_tap(_ends[a]) - at.x) > absf(_tap(_ends[b]) - at.x))
		var pts: Array = [] if is_equal_approx(tip_y, run_y) else [Vector2(_tap(_ends[mine[0]]), tip_y)]
		var lead: int = pts.size()
		var grips: Array = []
		for i in mine:
			grips.append(pts.size())
			pts.append(Vector2(_tap(_ends[i]), run_y))
		var lane: float = CutCable.lane(stage.host, at, side)            # 함을 함께 쓰는 다른 장치의 케이블이 이쪽으로 왔으면 반대쪽으로 돌아간다
		var off: float = lane * (apart if CutCable.taken(stage.host, at, lane) else maxf(apart, 27.0))
		pts.append_array([Vector2(at.x + off, run_y), Vector2(at.x + off, turn_y), Vector2(at.x + 9.0 * lane, at.y - CutBox.SIZE.y * 0.5)])
		box.plugs.append(9.0 * lane)
		var c: CutCable = CutCable.of(pts, pts.size() - 2)
		c.outward = true
		c.grips = grips
		c.z_index = 0                      # 바닥판의 앞면을 지난다. 사람은 이 앞에 선다
		c.hum_at = at
		c.poles = [at.x]
		stage.host.add_child(c)
		var end: float = c._far[c.hook]
		for k in mine.size():
			_far[mine[k]] = minf(end - c._far[k + lead], end - 30.0)      # 그림에서는 굽은 데가 둥글려져 조금 짧다
			_of[mine[k]] = lines.size()
		lines.append(c)
	if not box.is_inside_tree():
		stage.host.add_child(box)
	box.cut.connect(_on_cut)
	box.broken.connect(_on_broken)
	stage.host.add_child(self)

func _ready() -> void:
	_light = Fx.canvas(self, _draw_light, 1)

# ─── 매 틱 ───

func _physics_process(delta: float) -> void:
	hum = maxf(0.0, hum - delta * 0.8)
	if stage.falling:
		return
	if box != null and not ours and not box.done:
		_beat(delta)
	elif _waving:
		_wave()
	elif ours:
		_watch_jam()
	for c in lines:
		if c.fed >= 0.0:
			c.rush = move_toward(c.rush, hum, delta * 2.0)
	_work(delta)

# 하늘빛이 지나간 끝부터 이어받는다.
func _wave() -> void:
	var left: bool = false
	for i in _ends.size():
		if _due[i] == 0:
			continue
		var c: CutCable = lines[_of[i]]
		if c.fed < minf(_far[i], c._kept() - 1.0):
			left = true
			continue
		_due[i] = 0
		if spent:
			_blast_out(_ends[i])
		elif not stage.linked(_ends[i].global_position):
			_held_back.resize(_ends.size())
			_held_back[i] = 1
		else:
			_greet(_ends[i])
	if not left:
		_waving = false
		if spent:
			_go_dark()
		else:
			stage.on_taken(self)

# 터진 다음에는 아무도 움직이지 못한다. 케이블의 빛도 꺼진다.
func _go_dark() -> void:
	if not await stage.rest(0.9) or not is_inside_tree():
		return
	ours = false
	for i in _ends.size():
		_due[i] = 1
	for c in lines:
		c.paint(Color(0.0, 0.0, 0.0))
	stage.on_burnt(self)

func taken(end: Node2D) -> bool:
	var i: int = _ends.find(end)
	return _due[i] == 0 and (i >= _mute.size() or _mute[i] == 0)

# 재머의 범위에 든 끝은 VEIL 이 쓰지 못하고 불이 꺼진다. 재머가 부서지면 다시 켜진다. 이어받을 때부터 막혀 있던 끝이면 그때 크게 한 번 일한다.
func _watch_jam() -> void:
	_mute.resize(_ends.size())
	_held_back.resize(_ends.size())
	for i in _ends.size():
		var off: bool = _due[i] == 0 and not stage.linked(_ends[i].global_position)
		if _due[i] != 0 or off == (_mute[i] != 0):
			continue
		_mute[i] = 1 if off else 0
		if off:
			_quench(_ends[i])
		elif _held_back[i] != 0:
			_held_back[i] = 0
			_greet(_ends[i])
		else:
			_dye(_ends[i], true)
			hum = 0.6

# 맡긴 배관이 막 4에 들어선 요원의 눈앞에서 하늘빛으로 서 있다. 곧 lose 가 온다(CutRoom).
func lend() -> void:
	ours = true
	_turn_over(CutCable.CYAN)

# 옛 VEIL 이 도로 가져간다. 보랏빛이 배전함에서 바깥으로 몰려가고, 한 박자 쉰 다음부터 다시 번갈아 일한다.
func lose() -> void:
	ours = false
	_turn_over(CutCable.VIOLET)
	_t = -0.5
	for c in lines:
		c.rush = 1.0
	SfxPlayer.play_at("line_retake", box.home)
	Fx.electric_arc(stage.host, box.home, _ends[0].global_position, CutCable.VIOLET)
	Fx.shockwave(stage.host, box.home, 110.0, CutCable.VIOLET)
	FxLight.flash(box.home, CutCable.VIOLET, 3.0, 420.0, 0.6, 70.0, 5.0)

func _turn_over(c: Color) -> void:
	box.tint = c
	box.guard(ours)
	for i in _ends.size():
		_due[i] = 0 if ours else 1
		_dye(_ends[i], ours)
	for l in lines:
		l.paint(c)

# ─── 끊고 잇기 ───

# 배전함이 부서졌다. 끝들은 하던 일을 멈추고 불이 꺼진다. 이제 아무도 움직이지 못한다.
func _on_broken() -> void:
	if stage.sworn(_kind()):
		_on_cut()
		return
	for e in _ends:
		_halt(e)
		_quench(e)
	stage.on_cut(box, lines[0])
	for c in lines.slice(1):
		stage.unplug(box, c)
	stage.on_broken(self)

func _on_cut() -> void:
	for e in _ends:
		_halt(e)
	stage.on_cut(box, lines[0])
	for c in lines.slice(1):
		stage.unplug(box, c)
	spent = stage.sworn(_kind())
	if spent:
		if not await stage.rest(0.12):
			return
		SfxPlayer.play_at("thread_burn", box.home, 0.0, 0.85)
	else:
		await stage.reach(box)
	if not is_inside_tree():
		return
	ours = true
	hum = 1.0
	_waving = true
	for c in lines:
		c.feed(CutStage.HOT if spent else CutCable.CYAN)

func _process(_delta: float) -> void:
	_light.queue_redraw()
	var lit: int = 2 if ours and not spent else (0 if box == null or box.done else 1)
	if _head != null and lit != _lit:
		_lit = lit
		BakedDevice.new().part("head", _head_at, {"own": [Color(0.05, 0.05, 0.06), CutCable.VIOLET, CutCable.CYAN][lit]}).into(_head)

# 이 x 의 소리가 요원에게 들릴 만한가.
func _near(x: float) -> bool:
	var v: Vector2 = stage.view_x()
	return absf(x - (v.x + v.y) * 0.5) < (v.y - v.x) * 0.5 * QUIET

func _draw_light(ci: Node2D) -> void:
	if _head == null or (box.done and (not ours or spent)):
		return
	var c: Color = CutCable.CYAN if ours else box.tint
	var k: float = 0.45 + 0.4 * (hum if ours else lines[0].rush)
	Fx.shape(ci, FxRecipes.K_GLOW, _head_at, Vector2(58.0, 58.0), Color(c.r, c.g, c.b, k))

# 신호등을 단다. at 은 배전함에서 잰 자리다.
func _crown(at: Vector2) -> void:
	_head_at = at
	_head = BakedDevice.blank(self, 0, "Head")
