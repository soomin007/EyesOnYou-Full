extends Node

# 밝은 방에서 난 소리를 하나하나 적으며 봇을 놀게 하는 껍데기(tools/day_mix.py 가 부른다). 방과 봇은 tools/FunProbe.gd 가 맡는다.
#   [시작] <프레임>              방이 서고 요원이 생긴 순간
#   [낸 소리] <프레임> <이름>     다른 소리를 빌려 쓴 자리에서는 자막에 쓰는 이름이 나온다

func _ready() -> void:
	SfxPlayer._dice.seed = 20261225      # 몸이 쓰러지는 소리처럼 제 주사위로 고르는 것도 판마다 같게 한다
	var swap: Variant = SfxPlayer.get("swap")      # 갈아 끼우는 자리가 없던 때의 코드로도 녹음할 수 있게 이름으로 묻는다
	if swap is Callable and (swap as Callable).is_valid():
		(swap as Callable).get_object()._dice.seed = 20261225
	SfxPlayer.sfx_played.connect(func(id: String) -> void: print("[낸 소리] %d %s" % [Engine.get_process_frames(), id]))
	get_tree().node_added.connect(_on_node_added)
	add_child((load("res://tools/fun_probe.tscn") as PackedScene).instantiate())

func _on_node_added(n: Node) -> void:
	if n is Player:
		print("[시작] %d" % Engine.get_process_frames())
	if n is NightSound:                      # 어두운 방의 소리는 판마다 제 주사위를 새로 섞으므로, 서고 난 바로 뒤에 다시 맞춘다
		n.ready.connect(func() -> void: n._dice.seed = 20261225, CONNECT_ONE_SHOT)
