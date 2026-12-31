shader_type canvas_item;
render_mode unshaded, blend_add;

// 구운 빛 한 장(TitleBaked.gd). 아래 그림에 더하면 그 등을 켜고 구운 것과 같아진다. 세기는 modulate 로 줄인다.

uniform vec2 at;                              // 그림의 왼쪽 위(벽 좌표)
uniform vec2 size = vec2(1280.0, 720.0);
uniform vec4 soft = vec4(0.0);
// 탐조등이 닿은 자리. 줄기마다 (밑의 x, y, 기운 각도, 켜졌는가)이고 줄기가 지나는 데만 남긴다
uniform vec4 beam_a = vec4(0.0);
uniform vec4 beam_b = vec4(0.0);
// 고른 글(spot.xy)을 비추는 빛. 벽 좌표이고 spot.z 는 빛이 옆으로 퍼진 만큼이다.
uniform vec4 spot = vec4(0.0);

// 제목의 글. 글자 주변만 둥글게 밝히고 어디에도 금이 서지 않게 서서히 사라진다. 테두리가 보이면 단추처럼 읽힌다.
float pool(vec2 p) {
	vec2 d = (p - spot.xy) / vec2(max(spot.z, 6.0), 58.0);
	return 0.62 * exp(-dot(d, d)) + 0.42 * exp(-dot(d, d) * 3.6);
}

// 메뉴에서 고른 줄(spot.w 가 높이의 반). 그 줄에만 네모나게 떨어지고 이웃한 줄에는 닿지 않는다.
float plate(vec2 p) {
	vec2 d = abs(p - spot.xy);
	return (1.0 - smoothstep(spot.z - 12.0, spot.z + 12.0, d.x)) * (1.0 - smoothstep(spot.w - 5.0, spot.w + 6.0, d.y));
}

float swept(vec2 p, vec4 b) {
	vec2 d = p - b.xy;
	float off = abs(atan(d.y, d.x) - b.z);
	return b.w * exp(-off * off / 0.0085) * smoothstep(150.0, 300.0, length(d));
}

varying vec4 tone;                             // modulate 는 꼭짓점의 색에 곱해져 들어온다

void vertex() { tone = COLOR; }

void fragment() {
	vec2 p = UV * size;
	vec3 c = texture(TEXTURE, UV).rgb;
	vec4 k = smoothstep(vec4(0.0), max(soft, vec4(0.01)), vec4(p, size - p));
	float w = k.x * k.y * k.z * k.w;
	if (beam_a.w > 0.0) {
		w *= UV.x < 0.5 ? swept(at + p, beam_a) : swept(at + p, beam_b);
	}
	if (spot.z > 0.0) {
		w *= spot.w > 1.5 ? plate(at + p) : pool(at + p);
	}
	COLOR = vec4(c * c * w * tone.rgb, tone.a);
}
