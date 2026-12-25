shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 소각로의 불길(BakedSheet.gd 의 flame). 판에는 초당 24장으로 도는 불길의 빛의 세기만 담겨 있고, 높이와 색은 여기서 정한다.
// 판을 만드는 도구는 tools/bake/burn.py 이고, 그 파일의 paint 가 아래와 같은 셈이다. 한쪽을 고치면 다른 쪽도 고친다.
// 색은 게임 속 폭발의 불꽃(fx_shapes.gdshaderinc 의 fire_ramp)과 같은 차례다. 붉은 가장자리에서 주황, 노랑을 지나 밑동이 희다.

uniform vec2 cells = vec2(1.0);               // 판에 든 칸의 열과 행
uniform vec3 pick = vec3(0.0);                // 앞의 장, 뒤의 장, 뒤의 장으로 넘어간 몫
uniform float climb = 0.07;                   // 한 장이 지나는 동안 불길이 솟는 높이(그림 높이에 대한 몫). 두 장을 이만큼 밀어 맞춘 뒤 섞는다
uniform float climb_top = 0.11;               // 위로 갈수록 빠르다
uniform float rise = 1.0;                     // 타오른 정도. 0 이면 불이 없고 1 이면 다 타오른 것이다
uniform float flip = 0.0;                     // 1 이면 좌우를 뒤집는다
uniform float gain = 1.15;
uniform float cool = 0.45;                    // 오르면서 식는 몫
uniform float low = 0.34;                     // 불이 낮을 때 눌러 담는 높이
uniform float spare = 0.0;                    // 드라이브 앞에서 덜어 낼 몫과 그 가운데와 반 너비
uniform float spare_x = 0.5;
uniform float spare_w = 0.2;

const float TOP = 1.6;                        // 그림에 담은 가장 밝은 값

varying vec4 tone;                            // modulate 는 꼭짓점의 색에 곱해져 들어온다

void vertex() { tone = COLOR; }

// 몇째 장이 놓인 칸. 정확히 나누어떨어지는 수도 그래픽 카드에 따라 조금 모자라게 나올 수 있어 반을 더해 내린다
vec2 cell(float n) {
	float row = floor((n + 0.5) / cells.x);
	return vec2(n - row * cells.x, row);
}

vec3 fire_ramp(float h) {
	vec3 c = mix(vec3(0.10, 0.018, 0.012), vec3(0.23, 0.050, 0.030), smoothstep(0.00, 0.28, h));
	c = mix(c, vec3(0.80, 0.19, 0.055), smoothstep(0.24, 0.48, h));
	c = mix(c, vec3(1.00, 0.47, 0.10), smoothstep(0.44, 0.68, h));
	c = mix(c, vec3(1.00, 0.80, 0.34), smoothstep(0.66, 0.92, h));
	return mix(c, vec3(1.00, 0.97, 0.86), smoothstep(0.95, 1.25, h));
}

void fragment() {
	float up = 1.0 - UV.y;
	float k = mix(low, 1.0, rise);            // 불이 낮을 때는 납작하게 눌러 담는다
	float y = up / k;
	vec4 c = vec4(0.0);
	if (y < 1.0) {
		vec2 uv = vec2(flip > 0.5 ? 1.0 - UV.x : UV.x, 1.0 - y);
		vec2 in_ = 0.5 * TEXTURE_PIXEL_SIZE * cells;       // 이웃 칸이 배어들지 않게 반 화소 안에서 읽는다
		float go = mix(climb, climb_top, y);
		float a = texture(TEXTURE, (clamp(uv + vec2(0.0, go * pick.z), in_, 1.0 - in_) + cell(pick.x)) / cells).g;
		float b = texture(TEXTURE, (clamp(uv - vec2(0.0, go * (1.0 - pick.z)), in_, 1.0 - in_) + cell(pick.y)) / cells).g;
		float e = mix(a * a, b * b, pick.z) * TOP;
		e = e * gain * (1.0 - cool * y) - (1.0 - rise) * (0.10 + 0.55 * y);
		float d = (UV.x - spare_x) / spare_w;
		e -= spare * exp(-d * d) * (0.35 + 0.65 * y);
		e = max(e, 0.0) * smoothstep(0.0, 0.10, up);       // 밑동은 숯 사이에서 스르르 나온다
		// 옅은 가장자리는 빛을 더하기만 한다. 뒤를 가리면 겹친 자리에 검은 줄이 선다
		c = vec4(fire_ramp(e) * smoothstep(0.02, 0.42, e), 0.85 * smoothstep(0.35, 0.95, e));
	}
	COLOR = c * vec4(tone.rgb * tone.a, tone.a);
}
