// 옛 VEIL 의 작은 두건(old_veil, 대화의 얼굴)과 큰 두건(big_hood, 최종 보스의 몸)이 함께 쓰는 것. 둘은 같은 천이라 같은 빛깔을 띤다.
#include "res://assets/shaders/fx_light.gdshaderinc"

const vec3 BONE = vec3(0.96, 0.925, 0.885);
const vec3 TONE = vec3(0.62, 0.30, 1.0);                 // 보라는 빛에만 쓴다

uniform vec4 pose = vec4(0.0);                           // 고개를 옆으로, 위로 돌린 각, 갸웃한 각, 부푼 정도
global uniform float lights_out;                         // 방의 불이 꺼진 정도. 천만 어두워지고 스스로 내는 빛은 남는다

// 옆으로 먼저 돌리고 그다음 끄덕인다
vec3 turned(vec3 p, vec2 a) {
	float c = cos(a.x), s = sin(a.x);
	p = vec3(c * p.x + s * p.z, p.y, c * p.z - s * p.x);
	c = cos(a.y);
	s = sin(a.y);
	return vec3(p.x, c * p.y + s * p.z, c * p.z - s * p.y);
}

// 바랜 뼈 빛깔의 천. l 은 투명도를 곱한 밝기와 투명도다. 그늘에는 방의 푸른 기가 든다
vec3 cloth(vec4 l) {
	return BONE * mix(vec3(0.74, 0.80, 1.0), vec3(1.0), smoothstep(0.10, 0.62, l.r)) * (l.r * 0.95 + l.a * 0.035);
}
