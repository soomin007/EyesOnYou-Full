shader_type canvas_item;
render_mode unshaded, blend_add;

// 구운 빛 한 장(TitleBaked.gd). 아래 그림에 더하면 그 등을 켜고 구운 것과 같아진다. 세기는 modulate 로 줄인다.

uniform vec2 at;                              // 그림의 왼쪽 위(벽 좌표)
uniform vec2 size = vec2(1280.0, 720.0);
uniform vec4 soft = vec4(0.0);
// 탐조등이 닿은 자리. 줄기마다 (밑의 x, y, 기운 각도, 켜졌는가)이고 줄기가 지나는 데만 남긴다
uniform vec4 beam_a = vec4(0.0);
uniform vec4 beam_b = vec4(0.0);
// 손전등이 비춘 자리. (가운데 x, y, 가로 반지름, 세로 반지름)이고 벽 좌표다. 가운데가 밝고 가장자리가 부드럽게 끊긴다
uniform vec4 spot = vec4(0.0);

float pool(vec2 p) {
	float d = length((p - spot.xy) / spot.zw);
	return 0.55 * exp(-d * d * 2.6) + 0.45 * (1.0 - smoothstep(0.72, 1.0, d));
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
		w *= pool(at + p);
	}
	COLOR = vec4(c * c * w * tone.rgb, tone.a);
}
