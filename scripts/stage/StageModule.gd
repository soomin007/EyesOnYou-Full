class_name StageModule
extends Node
# Stage 의 기능을 나눠 담은 모듈(scripts/stage/Stage*.gd)의 바탕 클래스. host 가 Stage 다.
#
# 모듈을 고치거나 새로 만들 때 지킬 것:
# - 만든 노드는 host.add_child 로 Stage 의 자식에 붙인다. 모듈은 화면에 자리가 없는 Node 라서, 모듈 밑에 붙이면
#   좌표와 그리는 순서가 끊기고 Stage 의 자식에서 찾는 코드(보스, 하니스)도 못 찾는다.
# - 여러 모듈이 함께 쓰는 상태(요원, 카메라, 맵 데이터, 골 도달 여부)는 Stage 에 두고 host.player 처럼 쓴다.
#   다른 모듈의 것은 host.waves._spawn_enemy(...) 처럼 그 모듈을 거친다.
# - _process 와 _input 을 두지 않는다. 매 프레임 할 일은 Stage._process 가 정해진 순서로 부른다.
# - 이름 앞의 밑줄은 Stage 한 파일이던 때의 것이다. 검색이 끊기지 않게 그대로 뒀고, 모듈끼리 불러도 된다.
# - 바깥(보스 디렉터, 적, 하니스)이 Stage 의 이름으로 불러야 하면 Stage.gd 끝의 전달 목록에 한 줄을 더한다.
# - host 뒤의 이름이 틀려도 컴파일은 통과하고, 그 줄이 실행될 때에야 오류가 난다. 이름을 옮기거나 바꿨으면
#   docs/design/known_issues.md 의 "큰 파일을 나눌 때"에 적힌 경고 검사로 확인한다.

var host: Stage

func _init(stage: Stage) -> void:
	host = stage
	name = (get_script() as Script).get_global_name()

# secs 초를 기다린다. 그사이에 방을 떠났으면 false 를 준다. 기다린 뒤에 할 일이 있으면 if not await rest(…): return 으로 쓴다.
# 장면이 바뀌는 바로 그 프레임에 깨어나면 host 는 아직 살아 있어도 트리에 없어서 get_tree() 가 비어 있다.
func rest(secs: float) -> bool:
	await host.get_tree().create_timer(secs, false).timeout
	return host.is_inside_tree()

# 레벨업 창과 멈춤 메뉴가 닫힐 때까지 기다린다. 그사이에 방을 떠났으면 false 를 준다.
func until_calm() -> bool:
	while host.is_inside_tree() and (host.pending_levelup or host.get_tree().paused):
		await host.get_tree().process_frame
	return host.is_inside_tree()
