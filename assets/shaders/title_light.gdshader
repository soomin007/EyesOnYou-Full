shader_type canvas_item;
render_mode unshaded, blend_add;

// 구운 빛 한 장(TitleBaked.gd). 아래 그림에 더하면 그 등을 켜고 구운 것과 같아진다. 세기는 modulate 로 줄인다.

uniform vec2 at;                              // 그림의 왼쪽 위(벽 좌표)
uniform vec2 size = vec2(1280.0, 720.0);
uniform vec4 soft = vec4(0.0);
// 탐조등이 닿은 자리. 줄기마다 (밑의 x, y, 기운 각도, 켜졌는가)이고 줄기가 지나는 데만 남긴다
uniform vec4 beam_a = vec4(0.0);
uniform vec4 beam_b = vec4(0.0);
// VEIL 의 눈(lens)이 고른 글(spot.xy)을 내려다보는 빛. 모두 벽 좌표이고 spot.z 는 글이 있는 데서 빛이 옆으로 퍼진 만큼이다.
// 눈에서 부채꼴로 내려오다가 글의 둘레에서 가장 밝고, 어디에도 금이 서지 않게 서서히 스러진다. 테두리가 보이면 단추처럼 읽힌다.
uniform vec4 spot = vec4(0.0);
uniform vec2 lens = vec2(0.0);

float pool(vec2 p) {
	vec2 to = spot.xy - lens, d = p - lens;
	float far = max(length(to), 1.0), r = length(d);
	vec2 ax = to / far;
	float along = dot(d, ax), side = abs(dot(d, vec2(-ax.y, ax.x)));
	float wide = spot.z * (0.20 + 0.80 * max(along, 0.0) / far);      // 눈에서 멀수록 넓다
	float cone = exp(-pow(side / max(wide, 6.0), 2.0) * 0.9) * smoothstep(-6.0, 34.0, along);
	float q = (along - far) / (along < far ? far * 0.46 + 34.0 : far * 0.30 + 58.0);
	float foot = exp(-q * q);
	float hot = exp(-pow(side / (wide * 0.46), 2.0) - q * q * 3.6);
	float way = (1.0 - smoothstep(far * 0.7, far * 1.5, along)) * (1.0 - 0.72 * smoothstep(0.0, far * 0.8, along));
	return cone * (0.50 * foot + 0.62 * way) + 0.42 * hot * smoothstep(0.0, 30.0, along);
}

// 메뉴에서 고른 줄(spot.w 가 높이의 반). 빛은 눈 밑에서 짧게 보이고 고른 줄에만 네모나게 떨어진다. 그 사이의 줄에는 닿지 않는다.
float plate(vec2 p) {
	vec2 d = abs(p - spot.xy);
	float box = (1.0 - smoothstep(spot.z - 12.0, spot.z + 12.0, d.x)) * (1.0 - smoothstep(spot.w - 5.0, spot.w + 6.0, d.y));
	vec2 to = spot.xy - lens, q = p - lens;
	vec2 ax = to / max(length(to), 1.0);
	float along = dot(q, ax), side = abs(dot(q, vec2(-ax.y, ax.x)));
	float cone = exp(-pow(side / (16.0 + max(along, 0.0) * 0.40), 2.0)) * smoothstep(-6.0, 20.0, along) * (1.0 - smoothstep(10.0, 118.0, along));
	return box + cone * 0.55;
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
