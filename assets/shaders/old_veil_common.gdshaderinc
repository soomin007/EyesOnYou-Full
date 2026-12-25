// 옛 VEIL 의 두건(old_veil)과 늘어진 천(old_veil_rag)이 함께 쓰는 것. 둘은 같은 천이라 같은 빛을 받고, 같은 발판 뒤에 걸린다.
#include "res://assets/shaders/fx_light.gdshaderinc"

const vec3 BONE = vec3(0.96, 0.925, 0.885);
const vec3 TONE = vec3(0.62, 0.30, 1.0);                 // 보라는 빛에만 쓴다
const float FORE = 52.0;                                 // 얼굴의 단이 머리의 축에서 앞으로 나온 거리(px)

uniform vec4 decks[12];                                  // 앞을 가리는 발판과 바닥(월드의 왼쪽, 위, 오른쪽, 아래). 몸이 아무리 커도 디딜 곳은 늘 보인다
uniform int deck_n = 0;
global uniform float lights_out;                         // 방의 불이 꺼진 정도. 천만 어두워지고 스스로 내는 빛은 남는다

// 바랜 뼈 빛깔의 천. l 은 투명도를 곱한 밝기와 투명도다. 그늘에는 방의 푸른 기가 든다
vec3 cloth(vec4 l) {
	return BONE * mix(vec3(0.74, 0.80, 1.0), vec3(1.0), smoothstep(0.10, 0.62, l.r)) * (l.r * 0.95 + l.a * 0.035);
}

uniform vec4 wave = vec4(0.0);                           // 얼굴의 단에서 밀려 나가는 빛. 가운데(월드), 반지름, 세기

// 밀려 나가는 빛이 지나는 자리의 천만 밝아진다. 앞자락은 또렷하고 뒤로 길게 스러진다
float swept(vec2 at) {
	if (wave.w <= 0.0) return 0.0;
	vec2 q = at - wave.xy;
	float a = atan(q.y, q.x), d = length(q) - wave.z;
	float ray = 0.5 + 0.5 * sin(a * 23.0 + 2.0 * sin(a * 5.0));               // FalseVeil._rays 와 같은 각도다
	return wave.w * (0.14 + 0.86 * ray * ray * ray * (0.68 + 0.32 * sin(a * 7.0 + 1.0))) * (d > 0.0 ? exp(-d * d / 18.0) : exp(d / 24.0));
}

float over_decks(vec2 at) {
	float a = 1.0;
	for (int i = 0; i < deck_n; i++) {
		vec2 d = max(decks[i].xy - at, at - decks[i].zw);
		a = min(a, clamp(max(d.x, d.y) + 0.5, 0.0, 1.0));
	}
	return a;
}

// 그려 낸 그림일 뿐일 때의 가로줄. x 밝기에, y 투명도에 곱한다. 화면이 작아 줄이 뭉개지면 고르게 옅어진다
vec2 weave(float y, float how, float px) {
	float scan = 0.5 + 0.5 * cos(y * 1.2566371);
	float thin = how * (1.0 - smoothstep(1.2, 2.6, px));
	return mix(vec2(1.0), vec2(0.34 + 0.62 * scan, 0.30 + 0.42 * scan), thin) * mix(vec2(1.0), vec2(0.62, 0.55), how - thin);
}
