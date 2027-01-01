shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 버려진 옛 VEIL 의 두건(scripts/gfx/OldVeil.gd). 대화와 브리핑과 지도의 얼굴이 쓴다. 최종 보스의 몸은 big_hood.gdshader 이다.
// 납작한 그림이 아니라 겉면의 삼각형이다. 꼭짓점을 여기서 돌리므로 천과 얼굴의 단과 속의 어둠과 눈이 한 물건으로 함께 돈다.
// 그림자는 고개를 왼쪽, 앞, 오른쪽으로 돌렸을 때를 저마다 구워 두었고(sheet 의 RGB), 고개의 각에 맞춰 섞는다.
//   VERTEX  = 머리의 한가운데에서 잰 자리(px). 머리의 반지름이 60 이다
//   CUSTOM0 = x 앞뒤 자리, y 바깥을 보는 쪽(올에서는 올이 가는 쪽), zw 양옆에 붙은 두 면이 보는 쪽. 방향은 하나씩 수 하나에 접혀 있다(unfold)
//             두 면이 하나는 앞을, 하나는 뒤를 보면 그 꼭짓점이 윤곽이다. 부드럽게 편 쪽만 보면 성긴 주름의 윤곽에서 0 이 되지 않아 톱니가 보인다
//   CUSTOM1 = x 옆으로 벌린 거리(올), y 고개와 함께 돌지 않는 몫(천장에 걸린 타래), w 갈래
//             갈래는 0 속의 어둠, 1 속의 벽, 2 두 눈이 놓인 판, 3 천, 4 얼굴의 단, 5 올이다
//             눈의 판에서는 x 와 z 가 판 위의 자리(px)이고, UV.x 가 가장자리로 가며 옅어지는 몫이다
//             천에서 z 가 1 이면 밑에 한 겹 더 깐 것이다. 주름이 겹치는 자리에서 윤곽 둘이 함께 옅어져 뒤가 비치는 틈을 메우고,
//             뒤집혀 보이는 데는 새카만 안쪽이 되어 뜯긴 구멍으로 들여다보인다
//   COLOR   = 흰색으로 둔다. 노드와 부모의 modulate 가 여기로 온다

#include "res://assets/shaders/old_veil_common.gdshaderinc"
#include "res://assets/shaders/old_veil_eye.gdshaderinc"

const vec3 CAM = vec3(0.0, 45.0, 390.0);                 // 구울 때의 눈. 얼굴보다 조금 아래에서 올려다본다

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec2 dim = vec2(0.6666667, 0.0);                 // 눈의 빛과 뒤에서 오는 빛이 담긴 절반 크기의 칸이 놓인 자리
uniform vec4 axis = vec4(0.0, 0.0, 48.0, 0.85);          // 얼굴의 한가운데와, 고개를 돌려도 그 자리를 지키는 정도
uniform vec4 at0 = vec4(-17.0, -5.0, 9.4, 19.5);         // 타는 눈: 가운데, 반너비, 반높이
uniform vec4 at1 = vec4(21.0, 0.0, 8.9, 12.9);           // 꺼져 가는 눈
uniform vec4 lid0 = vec4(0.10, 0.12, 1.0, 1.0);          // 위 눈꺼풀이 내려온 몫, 그 기울기, 밝기, 일렁이는 정도
uniform vec4 lid1 = vec4(0.58, -0.10, 0.35, -4.5);       // 일렁임이 음수면 그만큼(px) 흐릿하다
uniform vec3 lit = vec3(1.0, 1.0, 0.0);                  // 천에 닿는 빛, 눈이 천에 던지는 빛, 뒤에서 오는 빛
uniform float brow = -1000.0;                            // 이보다 위는 그리지 않는다. 작은 칸에서 타래를 덜어 낸다
uniform float clock = 0.0;

varying vec2 v_p;                                        // 다 돌린 뒤의 자리(px)
varying vec2 v_uv;
varying vec3 v_at;                                       // 눈의 판에서는 판 위의 자리와 옅어지는 몫, 천에서는 y 가 밑에 깐 겹인가이다
varying float v_face;                                    // 보는 쪽으로 향한 정도. 0 이 윤곽이다
varying flat float v_kind;
varying flat vec3 v_mix;                                 // 세 빛을 섞는 몫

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

void vertex() {
	vec3 p = vec3(VERTEX, CUSTOM0.x), way = unfold(CUSTOM0.y);
	v_kind = CUSTOM1.w;
	v_at = vec3(CUSTOM1.x, CUSTOM1.z, UV.x);
	v_uv = UV;
	if (v_kind > 2.5 && v_kind < 3.5) p -= way * CUSTOM1.z * 1.2 / max(length(MODEL_MATRIX[0].xy), 0.1);
	vec2 a = swing(p.y);
	vec3 q = mix(carried(p, a), p, CUSTOM1.y), n = turned(way, a);
	q *= 1.0 + pose.w;
	q.x += smoothstep(46.0, 96.0, p.y) * 1.4 * sin(clock * 0.83 + p.x * 0.045);
	v_face = 1.0;
	if (v_kind > 4.5) {                                   // 올은 언제나 보는 쪽으로 넓적하다
		q.xy += normalize(vec2(-n.y, n.x) + vec2(0.0001, 0.0)) * CUSTOM1.x;
	} else if (v_kind > 0.5 && (v_kind < 1.5 || v_kind > 2.5)) {
		vec3 see = normalize(CAM - q);
		float a0 = dot(turned(unfold(CUSTOM0.z), a), see), a1 = dot(turned(unfold(CUSTOM0.w), a), see);
		v_face = a0 * a1 <= 0.0 ? 0.0 : (a0 > 0.0 ? min(a0, a1) : max(a0, a1));
	}
	q.xy = through(q);
	v_p = q.xy;
	float c = cos(pose.z), s = sin(pose.z);
	VERTEX = vec2(c * q.x - s * q.y, s * q.x + c * q.y);
	float side = clamp(a.x / 0.698, -1.0, 1.0);
	v_mix = vec3(max(-side, 0.0), 1.0 - abs(side), max(side, 0.0));
}

void fragment() {
	float edge = clamp(v_face / max(fwidth(v_face), 0.0001), 0.0, 1.0);      // 윤곽을 한 화소에 걸쳐 고르게 스러뜨린다
	bool under = v_kind > 2.5 && v_kind < 3.5 && v_at.y > 0.5;
	if (under) edge = clamp(abs(v_face) / max(fwidth(v_face), 0.0001), 0.0, 1.0);      // 뒤집힌 면도 남기되 바깥 윤곽에서는 함께 스러진다
	vec4 pic = texture(sheet, v_uv);
	vec2 off = texture(sheet, v_uv * 0.5 + dim).rg;
	vec4 l = vec4(vec3(dot(min(pic.rgb, pic.aaa), v_mix)) * (under ? smoothstep(-0.08, 0.08, v_face) : 1.0), pic.a) * edge;
	vec3 c;
	float a;
	if (v_kind < 0.5) {                                   // 속의 어둠
		c = vec3(0.016, 0.012, 0.026);
		a = 1.0;
	} else if (v_kind > 1.5 && v_kind < 2.5) {            // 두 눈. 속의 어둠 위에 빛만 얹는다
		vec2 fine = vec2(dFdx(v_at.x), dFdy(v_at.x));
		vec3 a0 = eye(v_at.xy, at0, lid0, max(length(fine), 0.02), clock), a1 = eye(v_at.xy, at1, lid1, max(length(fine), 0.02), clock);
		float body = max(a0.x, a1.x), core = max(a0.y, a1.y), glow = (a0.z + a1.z) * 0.22;
		c = (TONE * (body * 1.12 + glow * (1.0 - body)) + core * vec3(0.34, 0.52, 0.02)) * v_at.z;
		a = body * v_at.z;
	} else {
		c = cloth(l) * lit.x + TONE * off.r * lit.y * 0.72 * edge;
		a = l.a;
		c += mix(TONE, vec3(1.0, 0.88, 1.0), smoothstep(0.25, 0.70, off.g)) * min(off.g * 1.5, 1.05) * lit.z * edge;      // 1 을 넘기면 가장자리가 옅어지는 몫까지 하얗게 타서 톱니가 보인다
	}
	// 위의 타래와 아래의 자락과 양옆은 어둠으로 스러진다
	float keep = smoothstep(brow, brow + 14.0, v_p.y) * smoothstep(-161.0, -118.0, v_p.y) * smoothstep(111.0, 58.0, v_p.y) * smoothstep(123.0, 112.0, abs(v_p.x));
	COLOR = vec4(c * COLOR.rgb, a) * (COLOR.a * keep);
}
