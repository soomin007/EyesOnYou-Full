extends Node2D

# VEIL 의 얼굴을 표정마다, 크기마다 한 장에 찍는다. 얼굴(scripts/ui/VeilFace.gd)을 고친 뒤 눈으로 확인할 때 쓴다.
#     python tools/hidden_desktop.py --timeout 60 -- --path . --fixed-fps 60 res://tools/veil_sheet.tscn -- <그림.png>

const SIZE: Vector2 = Vector2(1280.0, 720.0)

func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.058, 0.075)
	bg.size = SIZE
	add_child(bg)
	_put(Vector2(20.0, 20.0), 460.0, "calm", Vector2(0.62, 0.05), 150)
	var x: float = 500.0
	for e in [["calm", Vector2.ZERO], ["soft", Vector2.ZERO], ["spot", Vector2(0.95, -0.2)], ["alarm", Vector2(0.7, 0.0)], ["glad", Vector2(-0.2, -0.1)], ["worry", Vector2(0.0, 0.3)]]:
		_put(Vector2(x, 20.0), 126.0, str(e[0]), e[1], 74)
		_put(Vector2(x + 30.0, 200.0), 66.0, str(e[0]), e[1], 34, true)
		x += 128.0
	x = 500.0
	for i in 9:
		_put(Vector2(x, 300.0), 80.0, "calm", Vector2(-1.0 + 0.25 * float(i), 0.0), 40)
		_put(Vector2(x, 390.0), 80.0, "calm", Vector2(0.0, -1.0 + 0.25 * float(i)), 40)
		x += 84.0
	var args: PackedStringArray = OS.get_cmdline_user_args()
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not args.is_empty():
		get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()

func _put(at: Vector2, wide: float, mood: String, to: Vector2, threads: int, framed: bool = false) -> void:
	var f := VeilFace.new()
	f.position = at
	f.size = Vector2(wide, wide)
	f.custom_minimum_size = f.size
	f.watch = false
	f.pose = to
	f.mood = mood
	f.threads = threads
	f.framed = framed
	f.wide_eyed = 1.18 if wide < 90.0 else 1.0
	f.scale_to = 0.335 if framed else 0.29
	f.lift = 0.50 if framed else 0.47
	add_child(f)
