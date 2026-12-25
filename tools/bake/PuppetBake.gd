extends "res://tools/bake/SkinBake.gd"

# 최종 보스의 새 몸을 굽는 하니스. tools/bake/puppet.py 가 띄운다. 그림의 목록은 SkinBake 와 같다.

const PuppetTracer: GDScript = preload("res://tools/bake/PuppetTracer.gd")

func _tracer() -> RefCounted:
	return PuppetTracer.new()
