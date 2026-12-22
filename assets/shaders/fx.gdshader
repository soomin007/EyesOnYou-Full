shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

// 노드가 제 _draw 에서 그리는 이펙트(Fx.material()). 몸통과 설명은 fx_shapes.gdshaderinc 에 있다.
#define FX_HELD
#include "res://assets/shaders/fx_shapes.gdshaderinc"
