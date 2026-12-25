shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

// 셔터를 길게 열고 찍은 몸(scripts/gfx/BodySmear.gd). TEXTURE 는 몸을 따로 한 번 더 그린 작은 그림이다.
// 몸을 몇 번 겹쳐 세우면 마디가 보여 지네처럼 되므로, 점마다 몸이 지나온 길을 따라 읽어 평균을 낸다.
// 몸에 달린 등(바이저, 가슴 장치)은 밝아서 사진에서도 꼬리가 더 길게 남는다. 그 몫만 따로 더 멀리까지 읽는다.

uniform vec2 tail = vec2(0.0);                     // 셔터가 열려 있는 동안 지나온 거리(게임 픽셀). 몸에서 뒤를 향한다
uniform vec2 span = vec2(96.0, 64.0);              // 그림에 담긴 넓이(게임 픽셀)
uniform vec2 mid = vec2(0.0, -26.0);               // 그림의 가운데. 발밑이 원점이다
uniform float amount = 1.0;
uniform float lamps = 1.6;                         // 등불이 남기는 꼬리의 세기

const int TAPS = 32;

varying vec2 v_at;

void vertex() {
	// 그릴 넓이를 꼬리가 뻗는 쪽으로만 늘인다
	vec2 far = tail * 2.0;
	VERTEX += far * step(vec2(0.0), far * (VERTEX - mid));
	v_at = VERTEX;
}

// 그림에서 읽을 자리(xy)와 그 자리가 그림 안인지(z). TEXTURE 를 함수에 넘기면 엔진의 셰이더 번역기가 오류를 내므로 자리만 셈한다.
vec3 spot(vec2 p) {
	vec2 at = (p - mid) / span + 0.5;
	vec2 in_it = step(vec2(0.0), at) * step(at, vec2(1.0));
	return vec3(at, in_it.x * in_it.y);
}

void fragment() {
	float grain = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	vec4 sum = vec4(0.0);
	vec3 lamp = vec3(0.0);
	float all = 0.0;
	for (int i = 0; i < TAPS; i++) {
		float f = (float(i) + 0.35 + 0.3 * grain) / float(TAPS);
		float w = 1.0 - f * f;
		vec2 p = v_at - tail * f;
		p.y = mid.y + (p.y - mid.y) * (1.0 + 0.45 * f * f);     // 뒤로 갈수록 가늘어진다
		vec3 s = spot(p);
		sum += texture(TEXTURE, s.xy) * s.z * w;
		all += w;
		vec3 l = spot(v_at - tail * f * 2.0);
		vec4 g = texture(TEXTURE, l.xy) * l.z;
		lamp += g.rgb * smoothstep(0.18, 0.55, g.b - g.r) * (1.0 - f) * (1.0 - f);
	}
	sum /= all;
	// 셈대로면 가는 팔다리는 거의 보이지 않는다. 옅은 데를 끌어올린다.
	sum *= (1.0 - (1.0 - sum.a) * (1.0 - sum.a)) / max(sum.a, 0.001);
	COLOR = (sum + vec4(lamp / all * lamps, 0.0)) * amount;
}
