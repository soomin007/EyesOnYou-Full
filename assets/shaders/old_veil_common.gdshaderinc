// 옛 VEIL 의 두건(old_veil)과 늘어진 천(old_veil_rag)이 함께 쓰는 것. 둘은 같은 천이라 같은 빛을 받고, 같은 발판 뒤에 걸린다.
#include "res://assets/shaders/fx_light.gdshaderinc"

const vec3 BONE = vec3(0.96, 0.925, 0.885);
const vec3 TONE = vec3(0.62, 0.30, 1.0);                 // 보라는 빛에만 쓴다

const vec3 CAM = vec3(0.0, 45.0, 390.0);                 // 구울 때의 눈. 얼굴보다 조금 아래에서 올려다본다

uniform vec4 pose = vec4(0.0);                           // 고개를 옆으로, 위로 돌린 각, 갸웃한 각, 부푼 정도
uniform vec4 axis = vec4(0.0, 0.0, 48.0, 0.85);          // 얼굴의 한가운데와, 고개를 돌려도 그 자리를 지키는 정도

// 옆으로 먼저 돌리고 그다음 끄덕인다
vec3 turned(vec3 p, vec2 a) {
	float c = cos(a.x), s = sin(a.x);
	p = vec3(c * p.x + s * p.z, p.y, c * p.z - s * p.x);
	c = cos(a.y);
	s = sin(a.y);
	return vec3(p.x, c * p.y + s * p.z, c * p.z - s * p.y);
}

// 고개를 돌렸을 때 이 높이가 함께 도는 각. 목 아래의 자락은 어깨에 걸려 있어 덜 따라 돈다. 그래서 돌릴수록 주름이 비스듬히 꼬인다
vec2 swing(float y) {
	return pose.xy * (1.0 - 0.60 * smoothstep(34.0, 112.0, y));
}

// 머리의 한 점이 고개를 따라 옮겨 간 자리
vec3 carried(vec3 p, vec2 a) {
	return turned(p, a) - vec3((turned(axis.xyz, pose.xy) - axis.xyz).xy * axis.w, 0.0);
}

vec2 through(vec3 q) {
	return CAM.xy + (q.xy - CAM.xy) * CAM.z / (CAM.z - q.z);
}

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
