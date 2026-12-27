class_name StageProps
extends RefCounted

# 플레이에 쓰이는 물건의 겉모습(출구 문 등). 판정과 동작은 Stage 가 만들고 여기서는 그림만 그린다.
# 배경 소품(BackdropProps)과 달리 눈에 먼저 띄어야 하므로 밝기와 색을 배경보다 한 단계 높게 쓴다.

const EXIT: Color = Color(1.0, 0.88, 0.46)

# 문 안에 계단이 보이는 그림인가. 구운 문에만 계단이 있고 옛 그림의 문 안은 빛뿐이다.
static func exit_has_stairs() -> bool:
	return DeviceArt.baked_in("exit") or BakedDevice.here("still")

# 출구 문. 열린 문에서 빛이 쏟아져 나오고 위에 불 켜진 표지가 걸려 있다.
# 원점은 문의 가운데, bottom 은 발을 딛는 높이다. 그림은 판정 폭(60) 안에 둔다(2026-08-18 결정).
static func exit_door(host: Node2D, bottom: float) -> void:
	if DeviceArt.baked_in("exit") and not BakedRoom.lent():      # 빌린 그림의 문은 들어온 쪽에 있다
		BakedRoom.live.exit_sign(host, bottom)
		return
	if BakedDevice.here("still"):
		DeviceBaked.exit_door(host, bottom)
		return
	var h: float = 150.0
	var top: float = bottom - h
	var p := MeshPainter.new()
	var steel: Color = Color(0.26, 0.29, 0.32)
	p.grain = MeshPainter.grain_of(MeshPainter.GRAIN_METAL, 0.12)
	p.rect_v(-39.0, top - 9.0, 78.0, h + 9.0, steel.lightened(0.10), steel.darkened(0.45))
	p.rect(-39.0, top - 9.0, 78.0, 2.0, steel.lightened(0.34))
	p.grain = 0.0
	p.rect_v(-30.0, top, 60.0, h, Color(0.62, 0.47, 0.20), Color(1.0, 0.86, 0.50))
	p.rect_v(-30.0, top, 60.0, 34.0, Color(0.20, 0.13, 0.05, 0.75), Color(0.20, 0.13, 0.05, 0.0))
	# 열린 문짝이 안쪽 왼편에 비스듬히 보인다
	p.quad(Vector2(-30.0, top), Vector2(-17.0, top + 9.0), Vector2(-17.0, bottom - 5.0), Vector2(-30.0, bottom), Color(0.17, 0.18, 0.19), Color(0.30, 0.27, 0.20), Color(0.38, 0.33, 0.22), Color(0.20, 0.20, 0.19))
	p.begin_light(MeshPainter.PULSE, 0.0)
	p.glow(Vector2(4.0, bottom - 62.0), 118.0, 128.0, Color(1.0, 0.74, 0.34, 0.30), 1.6)
	p.glow(Vector2(0.0, bottom + 3.0), 170.0, 20.0, Color(1.0, 0.80, 0.42, 0.55), 1.4)
	p.end_light()
	# 표지. 화살표는 글자가 아니라 도형으로 그린다.
	var sy: float = top - 44.0
	p.rect(-1.0, sy + 24.0, 2.0, 12.0, steel.darkened(0.3))
	var word: String = Loc.t("출구")
	var half: float = maxf(37.0, (UiKit.text_width(word, 15, 1) + 43.0) * 0.5)      # 낱말이 길면 표지가 함께 넓어진다
	p.rect_v(-half, sy, half * 2.0, 26.0, steel.darkened(0.45), steel.darkened(0.65))
	p.rect_v(-half + 3.0, sy + 3.0, half * 2.0 - 6.0, 20.0, Color(1.0, 0.90, 0.54), Color(0.95, 0.76, 0.34))
	p.text(Vector2(-half + 10.0, sy + 3.6), word, 14.5, Color(0.14, 0.10, 0.04), 0.0, 0.0, 0.45)
	p.poly(PackedVector2Array([Vector2(half - 25.0, sy + 9.0), Vector2(half - 10.0, sy + 9.0), Vector2(half - 17.5, sy + 18.5)]), Color(0.14, 0.10, 0.04), 0.7)
	p.begin_light(MeshPainter.PULSE, 0.0)
	p.glow(Vector2(0.0, sy + 13.0), 92.0, 46.0, Color(1.0, 0.76, 0.36, 0.34), 1.7)
	p.end_light()
	p.commit(host, 0, "ExitDoor")
