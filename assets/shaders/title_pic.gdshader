shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 구운 타이틀 그림 한 장(TitleBaked.gd). 어두운 데의 단계를 아끼려고 제곱근으로 저장했으므로 제곱해서 되돌린다. 투명도는 이미 색에 곱해져 있다.

uniform vec2 size = vec2(1280.0, 720.0);      // 화면에서의 크기(px)
uniform vec4 soft = vec4(0.0);                // 왼쪽, 위, 오른쪽, 아래 가장자리를 이만큼(px) 부드럽게 지운다. 이웃한 그림과 이어진다
uniform vec4 breath = vec4(0.0);              // 숨. (움직이는 폭 px, 다 움직이는 높이, 움직이지 않는 높이, 빠르기)

varying vec4 tone;                             // modulate 는 꼭짓점의 색에 곱해져 들어온다

void vertex() { tone = COLOR; }

void fragment() {
	vec2 p = UV * size;
	vec2 uv = UV;
	if (breath.x > 0.0) {
		uv.y += (0.5 + 0.5 * sin(TIME * breath.w)) * breath.x * (1.0 - smoothstep(breath.y, breath.z, p.y)) / size.y;
	}
	vec4 c = texture(TEXTURE, uv);
	vec4 k = smoothstep(vec4(0.0), max(soft, vec4(0.01)), vec4(p, size - p));
	// 어두운 벽의 넓은 그늘이 띠로 갈라지지 않게 한 단계보다 작은 알갱이를 섞는다
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	// 색에 이미 투명도가 곱해져 있으므로 떠오르고 사라질 때(modulate.a)도 색에 함께 곱한다. 빠뜨리면 그림이 다 밝은 채로 뒤 그림에 더해진다
	COLOR = vec4(c.rgb * c.rgb + grain * c.a / 255.0, c.a) * (k.x * k.y * k.z * k.w) * vec4(tone.rgb * tone.a, tone.a);
}
