class_name CutAway
extends CutRoom

# 시설을 벗어난 바깥의 마지막 방. 막는 것도 쫓는 것도 없다. 문이 없고, 요원은 화면 밖으로 걸어 나간다(방 자료의 "open_end").
# 은닉한 판은 올 때 넘은 외곽이고, 두고 나온 판은 맨 처음에 연결된 골목이다(scripts/maps/MapsEscape.gd).

func walk_out() -> ExitWalk:
	return Stroll.by(agent(), view_x().x - 24.0)

class Stroll extends ExitWalk:
	const LATE: float = 2.4
	const STEP: float = 0.29

	var past: float = 0.0
	var _pace: float = 0.0

	static func by(p: Player, x: float) -> Stroll:
		var w := Stroll.new()
		w._p = p
		w.past = x
		p.leaving = w
		p.flung = null
		return w

	func _walking() -> bool:
		return true

	func step(dt: float) -> void:
		if inside:
			_p.velocity = Vector2.ZERO
			return
		spent += dt
		_p.facing = -1
		_p.velocity.x = lerpf(minf(_p.velocity.x, 0.0), -RUN, 1.0 - exp(-dt * 8.0))
		if _p.is_on_floor():
			_p.velocity.y = 0.0
			_p.global_position.x += _p.velocity.x * dt      # 화면 끝을 막은 벽을 그대로 지나간다
			_pace += dt
			if _pace >= STEP:
				_pace -= STEP
				_sound("player_step")
		else:
			_p.fall(dt)
			_p.move_and_slide()
		if _p.global_position.x <= past or spent > LATE:
			inside = true
			gone = true
			_p.visual.visible = false
