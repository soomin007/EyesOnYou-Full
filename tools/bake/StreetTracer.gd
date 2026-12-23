extends "res://tools/bake/Tracer.gd"

# 야외와 지하의 재질을 쓰는 방을 굽는 추적기. 셰이더에 조각 셋(street, shape_street, matter_street)을 더 끼운다.
# 실내의 재질만 쓰는 방은 Tracer 를 그대로 써서 셰이더도 속도도 예전과 같다. 어느 쪽을 쓸지는 Bake.gd 가 Kit.street() 를 보고 정한다.

const MORE: Dictionary = {"base": "street", "shape": "shape_street", "matter": "matter_street"}      # 왼쪽 조각의 바로 뒤에 오른쪽 조각을 붙인다

func _compile(parts: Array) -> RID:
	var out: Array = []
	for p in parts:
		out.append(p)
		if parts.has("shape") and MORE.has(p):
			out.append(MORE[p])
	return super(out)
