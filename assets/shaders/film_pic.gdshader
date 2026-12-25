shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 여러 장이 든 판에서 이웃한 두 장을 골라 섞어 보이는 구운 그림(BakedSheet.gd). 뜨거운 공기 너머처럼 아른거리게도 한다.
// title_pic 처럼 제곱근으로 저장했으므로 제곱해서 되돌린다. 투명도는 이미 색에 곱해져 있다.

uniform vec2 size = vec2(1280.0, 720.0);      // 화면에서의 크기(px)
uniform vec2 cells = vec2(1.0);               // 판에 든 칸의 열과 행
uniform vec3 pick = vec3(0.0);                // 앞의 장, 뒤의 장, 뒤의 장을 섞는 몫
uniform vec4 haze = vec4(0.0);                // 아지랑이. 흔들리는 폭(px), 흔들리지 않는 높이, 다 흔들리는 높이, 오르는 빠르기(px/s)

varying vec4 tone;                             // modulate 는 꼭짓점의 색에 곱해져 들어온다

void vertex() { tone = COLOR; }

// 몇째 장이 놓인 칸. 정확히 나누어떨어지는 수도 그래픽 카드에 따라 조금 모자라게 나올 수 있어 반을 더해 내린다
vec2 cell(float n) {
	float row = floor((n + 0.5) / cells.x);
	return vec2(n - row * cells.x, row);
}

void fragment() {
	vec2 uv = UV;
	if (haze.x > 0.0) {
		vec2 p = UV * size;
		float up = p.y + TIME * haze.w;
		float k = haze.x * smoothstep(haze.y, haze.z, p.y);
		uv += k * vec2(sin(up * 0.082 + sin(p.x * 0.023) * 1.7) + 0.6 * sin(up * 0.211 + p.x * 0.047), 0.5 * sin(up * 0.137 + p.x * 0.061)) / size;
	}
	vec2 in_ = 0.5 * TEXTURE_PIXEL_SIZE * cells;           // 이웃 칸이 배어들지 않게 반 화소 안에서 읽는다
	uv = clamp(uv, in_, 1.0 - in_);
	vec4 c = texture(TEXTURE, (uv + cell(pick.x)) / cells);
	c.rgb *= c.rgb;
	if (pick.z > 0.0) {
		vec4 d = texture(TEXTURE, (uv + cell(pick.y)) / cells);
		d.rgb *= d.rgb;
		c = mix(c, d, pick.z);
	}
	// 어두운 데의 넓은 그늘이 띠로 갈라지지 않게 한 단계보다 작은 알갱이를 섞는다
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	COLOR = vec4(c.rgb + grain * c.a / 255.0, c.a) * vec4(tone.rgb * tone.a, tone.a);
}
