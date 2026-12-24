shader_type canvas_item;
render_mode unshaded, blend_add;

// 구운 빛 한 장(TitleBaked.gd). 아래 그림에 더하면 그 등을 켜고 구운 것과 같아진다. 세기는 modulate 로 줄인다.

uniform vec2 at;                              // 그림의 왼쪽 위(벽 좌표)
uniform vec2 size = vec2(1280.0, 720.0);
uniform vec4 soft = vec4(0.0);
// 탐조등이 닿은 자리. 줄기마다 (밑의 x, y, 기운 각도, 켜졌는가)이고 줄기가 지나는 데만 남긴다
uniform vec4 beam_a = vec4(0.0);
uniform vec4 beam_b = vec4(0.0);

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
	COLOR = vec4(c * c * w * tone.rgb, tone.a);
}
