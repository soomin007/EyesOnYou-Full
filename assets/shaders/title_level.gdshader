shader_type canvas_item;
render_mode unshaded, blend_add;

// 난이도를 고르는 벽의 불빛(TitleBaked.gd). 몸 없이 구운 흰빛 한 장에 난이도마다 다른 그림자와 색을 입혀 벽에 더한다.
// 넘길 때는 앞의 것과 다음 것이 함께 보이다가 바뀐다. 두 몫의 합이 늘 1 이라 어두워졌다 밝아지지 않는다.

uniform vec2 size = vec2(1280.0, 720.0);      // 그림의 크기(px)
uniform vec4 soft = vec4(0.0);                // 왼쪽, 위, 오른쪽, 아래 가장자리를 이만큼(px) 부드럽게 지운다
uniform vec4 box = vec4(0.0, 0.0, 1.0, 1.0);  // 그림자를 담은 네모. 이 그림의 왼쪽 위에서 잰 (x, y, 너비, 높이)
uniform vec4 who = vec4(0.0);                 // 난이도마다 보이는 몫. 다 0 이면 불이 꺼진 벽이다(가려 둔 난이도)
uniform float last = 0.0;                     // 다섯째 난이도의 몫
uniform vec3 tint[5];                         // 난이도마다의 빛 색
uniform sampler2D cast0 : repeat_disable, filter_linear, hint_default_white;
uniform sampler2D cast1 : repeat_disable, filter_linear, hint_default_white;
uniform sampler2D cast2 : repeat_disable, filter_linear, hint_default_white;
uniform sampler2D cast3 : repeat_disable, filter_linear, hint_default_white;
uniform sampler2D cast4 : repeat_disable, filter_linear, hint_default_white;

varying vec4 tone;                             // modulate 는 꼭짓점의 색에 곱해져 들어온다

void vertex() { tone = COLOR; }

void fragment() {
	vec2 p = UV * size;
	vec3 c = texture(TEXTURE, UV).rgb;
	vec4 k = smoothstep(vec4(0.0), max(soft, vec4(0.01)), vec4(p, size - p));
	vec2 q = (p - box.xy) / box.zw;
	vec3 lit = tint[0] * (who.x * texture(cast0, q).r) + tint[1] * (who.y * texture(cast1, q).r)
		+ tint[2] * (who.z * texture(cast2, q).r) + tint[3] * (who.w * texture(cast3, q).r)
		+ tint[4] * (last * texture(cast4, q).r);
	COLOR = vec4(c * c * lit * (k.x * k.y * k.z * k.w) * tone.rgb, tone.a);
}
