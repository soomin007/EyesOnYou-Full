shader_type canvas_item;
render_mode blend_premul_alpha, unshaded, skip_vertex_transform;

// 한 번 터지고 끝나는 이펙트(Fx.burst_material(), FxLayer). 몸통과 설명은 fx_shapes.gdshaderinc 에 있다.
#define FX_BURST
#include "res://assets/shaders/fx_shapes.gdshaderinc"
