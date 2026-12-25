shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 버려진 옛 VEIL 의 두건(scripts/gfx/OldVeil.gd). 최종 보스의 머리와 대화의 얼굴이 함께 쓴다.
// 납작한 그림이 아니라 겉면의 삼각형이다. 꼭짓점을 여기서 돌리므로 천과 얼굴의 단과 속의 어둠과 눈이 한 물건으로 함께 돈다.
// 그림자는 고개를 왼쪽, 앞, 오른쪽으로 돌렸을 때를 저마다 구워 두었고(sheet 의 RGB), 고개의 각에 맞춰 섞는다.
//   VERTEX  = 머리의 한가운데에서 잰 자리(px). 머리의 반지름이 60 이다
//   CUSTOM0 = x 앞뒤 자리, y 바깥을 보는 쪽(올에서는 올이 가는 쪽), zw 양옆에 붙은 두 면이 보는 쪽. 방향은 하나씩 수 하나에 접혀 있다(unfold)
//             두 면이 하나는 앞을, 하나는 뒤를 보면 그 꼭짓점이 윤곽이다. 부드럽게 편 쪽만 보면 성긴 주름의 윤곽에서 0 이 되지 않아 톱니가 보인다
//   CUSTOM1 = x 옆으로 벌린 거리(올), y 고개와 함께 돌지 않는 몫(천장에 걸린 타래), w 갈래
//             갈래는 0 속의 어둠, 1 속의 벽, 2 두 눈이 놓인 판, 3 천, 4 얼굴의 단, 5 올, 6 고리의 번짐이다
//             눈의 판에서는 x 와 z 가 판 위의 자리(px)이고, 고리의 번짐에서는 x 가 단에서 떨어진 거리다. 둘 다 UV.x 가 가장자리로 가며 옅어지는 몫이다
//             천에서 z 가 1 이면 밑에 한 겹 더 깐 것이다. 주름이 겹치는 자리에서 윤곽 둘이 함께 옅어져 뒤가 비치는 틈을 메우고,
//             뒤집혀 보이는 데는 새카만 안쪽이 되어 뜯긴 구멍으로 들여다보인다. 얼굴의 단에서 x 는 단을 감싼 자리(0~1)다
//   COLOR   = 흰색으로 둔다. 노드와 부모의 modulate 가 여기로 온다
// 메시 묶음(MultiMesh)이다. 가로로 찢길 때만 넷을 겹쳐 그리고, 저마다 다른 줄을 맡아 다른 만큼 옆으로 민다.

#include "res://assets/shaders/old_veil_common.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec2 dim = vec2(0.6666667, 0.0);                 // 눈과 고리의 빛이 담긴 절반 크기의 칸이 놓인 자리
uniform vec2 pull = vec2(0.0);                           // 자락이 늦게 따라오는 거리
uniform vec4 at0 = vec4(-17.0, -5.0, 9.4, 19.5);         // 타는 눈: 가운데, 반너비, 반높이
uniform vec4 at1 = vec4(21.0, 0.0, 8.9, 12.9);           // 꺼져 가는 눈
uniform vec4 lid0 = vec4(0.10, 0.12, 1.0, 1.0);          // 위 눈꺼풀이 내려온 몫, 그 기울기, 밝기, 일렁이는 정도
uniform vec4 lid1 = vec4(0.58, -0.10, 0.35, -4.5);       // 일렁임이 음수면 그만큼(px) 흐릿하다
uniform vec4 lit = vec4(1.0, 1.0, 0.0, 0.0);             // 천에 닿는 방의 빛, 눈이 천에 던지는 빛, 고리, 그림일 뿐인 정도
uniform float alone = 0.0;                               // 1 이면 대화의 얼굴이다. 방의 불과 빛이 닿지 않고, 고리의 자리에는 뒤에서 오는 빛이 담겨 있다
uniform float hoop = 0.0;                                // 1 이면 방의 그림이 없어 대화의 얼굴을 빌려 입은 보스다. 고리를 여기서 그린다
uniform float brow = -1000.0;                            // 이보다 위는 그리지 않는다. 작은 칸에서 타래를 덜어 낸다
uniform vec3 how = vec3(0.0, 1.0, 0.0);                  // 가로로 찢긴 정도, 남아 있는 정도, 시계

varying vec2 v_p;                                        // 다 돌린 뒤의 자리(px)
varying vec2 v_w;
varying vec2 v_uv;
varying vec3 v_at;                                       // 눈의 판에서는 판 위의 자리와 옅어지는 몫, 고리의 번짐에서는 x 가 단에서 떨어진 거리, 천에서는 y 가 밑에 깐 겹인가이다
varying float v_face;                                    // 보는 쪽으로 향한 정도. 0 이 윤곽이다
varying vec3 v_fx;
varying flat float v_kind;
varying flat float v_band;                               // 메시 묶음의 몫마다 다른 값(-0.375, -0.125, 0.125, 0.375)
varying flat vec3 v_mix;                                 // 세 빛을 섞는 몫

float hash(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }

float soft_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i.x + i.y * 57.0), b = hash(i.x + 1.0 + i.y * 57.0), c = hash(i.x + (i.y + 1.0) * 57.0), d = hash(i.x + 1.0 + (i.y + 1.0) * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

vec3 unfold(float f) {
	float up = floor(f / 4096.0);
	vec2 e = vec2(f - up * 4096.0, up) / 4095.0 * 2.0 - 1.0;
	vec3 n = vec3(e, 1.0 - abs(e.x) - abs(e.y));
	float t = clamp(-n.z, 0.0, 1.0);
	return normalize(n + vec3(n.x >= 0.0 ? -t : t, n.y >= 0.0 ? -t : t, 0.0));
}

void vertex() {
	vec3 p = vec3(VERTEX, CUSTOM0.x), way = unfold(CUSTOM0.y);
	v_kind = CUSTOM1.w;
	v_band = INSTANCE_CUSTOM.x;
	v_at = vec3(CUSTOM1.x, CUSTOM1.z, UV.x);
	v_uv = UV;
	if (v_kind > 2.5 && v_kind < 3.5) p -= way * CUSTOM1.z * 1.2 / max(length(MODEL_MATRIX[0].xy), 0.1);
	vec2 a = swing(p.y);
	vec3 q = mix(carried(p, a), p, CUSTOM1.y), n = turned(way, a);
	q *= 1.0 + pose.w;
	q.xy += smoothstep(46.0, 96.0, p.y) * (pull + vec2(1.4 * sin(how.z * 0.83 + p.x * 0.045), 0.0));
	v_face = 1.0;
	if (v_kind > 4.5 && v_kind < 5.5) {                  // 올은 언제나 보는 쪽으로 넓적하다
		q.xy += normalize(vec2(-n.y, n.x) + vec2(0.0001, 0.0)) * CUSTOM1.x;
		n = vec3(0.0, 0.0, 1.0);
	} else if (v_kind > 0.5 && (v_kind < 1.5 || v_kind > 2.5) && v_kind < 5.5) {
		vec3 see = normalize(CAM - q);
		float a0 = dot(turned(unfold(CUSTOM0.z), a), see), a1 = dot(turned(unfold(CUSTOM0.w), a), see);
		v_face = a0 * a1 <= 0.0 ? 0.0 : (a0 > 0.0 ? min(a0, a1) : max(a0, a1));
	}
	q.xy = through(q);
	v_p = q.xy;
	q.x += how.x * 28.0 * v_band;
	float c = cos(pose.z), s = sin(pose.z);
	VERTEX = vec2(c * q.x - s * q.y, s * q.x + c * q.y);
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_fx = fx_light(v_w, normalize(vec3(c * n.x - s * n.y, s * n.x + c * n.y, max(n.z, 0.0) + 0.15)), 0.3) * (1.0 - alone);
	float side = clamp(a.x / 0.698, -1.0, 1.0);
	v_mix = vec3(max(-side, 0.0), 1.0 - abs(side), max(side, 0.0));
}

float lump(vec2 q, vec2 r) {
	vec2 u = pow(abs(q) / r, vec2(2.35));
	return (pow(u.x + u.y, 1.0 / 2.35) - 1.0) * min(r.x, r.y);
}

// x 몸, y 가운데의 흰빛, z 번진 빛
vec3 eye(vec2 p, vec4 e, vec4 l, float px) {
	vec2 q = p - e.xy, r = max(e.zw, vec2(0.25));
	float up = clamp(-q.y / 12.0, 0.0, 1.4);
	q.y += max(l.w, 0.0) * up * up * 4.5 * soft_noise(vec2(q.x * 0.15 + 9.0, p.y * 0.075 + how.z * 0.80));      // 위쪽 끝만 천천히 피어오른다
	float d = lump(q, r);
	float R = r.x * 3.2, top = length(vec2(q.x, q.y - l.y * q.x + r.y * (1.0 - 2.0 * l.x) - R)) - R;      // 위 눈꺼풀
	float near = max(3.0 - abs(d - top), 0.0);
	d = max(d, top) + near * near / 12.0;                // 눈꺼풀과 만나는 모서리를 둥글린다
	float open = clamp(r.y / 4.0, 0.0, 1.0), soft = max(0.6 * px, -l.w);
	float body = smoothstep(soft, -soft, d) * l.z * open;
	float core = body * smoothstep(0.0, -0.60 * min(r.x, r.y), d);
	float far = max(d, 0.0);
	return vec3(body, core, (0.42 * exp(-far / 3.6) + 0.30 * exp(-far / 15.0)) * l.z * open);
}

void fragment() {
	float px = max(length(vec2(dFdx(v_p.x), dFdy(v_p.x))), 0.02);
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
		vec3 a0 = eye(v_at.xy, at0, lid0, max(length(fine), 0.02)), a1 = eye(v_at.xy, at1, lid1, max(length(fine), 0.02));
		float body = max(a0.x, a1.x), core = max(a0.y, a1.y), glow = a0.z + a1.z;
		c = (TONE * (body * 1.12 + glow * (1.0 - body)) + core * vec3(0.34, 0.52, 0.02)) * v_at.z;
		a = body * v_at.z;
	} else if (v_kind > 5.5) {                            // 고리가 켜지면 둘레에 넓게 번진다
		c = TONE * exp(-abs(v_at.x) / 7.0) * v_at.z * 0.46 * lit.z * (1.0 - alone);
		a = 0.0;
	} else {
		float room = lit.x * (1.0 - 0.82 * lights_out * (1.0 - alone));
		c = cloth(l) * (vec3(room) + v_fx * 0.10);
		a = l.a;
		c += TONE * off.r * lit.y * 0.72 * edge + mix(TONE, vec3(1.0, 0.88, 1.0), 0.25) * l.r * swept(v_w);
		// 맞는 때에는 얼굴의 단이 고리로 켜진다
		float line = v_kind > 3.5 && v_kind < 4.5 ? exp(-pow((v_at.x - 0.55) / 0.10, 2.0)) : 0.0;
		float by_ring = alone > 0.5 ? off.g : max(line, hoop > 0.5 ? 0.0 : off.g);      // 대화의 얼굴에서 off.g 는 뒤에서 오는 빛이다
		c += mix(TONE, vec3(1.0, 0.88, 1.0), smoothstep(0.25, 0.70, by_ring)) * min(by_ring * 1.5, 1.05) * lit.z * edge;      // 1 을 넘기면 가장자리가 옅어지는 몫까지 하얗게 타서 톱니가 보인다
	}

	// 그려 낸 그림일 때는 가로줄로 성기고 뒤가 비친다. 실물이 되면 메워진다
	vec2 w = weave(v_w.y, lit.w, px);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * vec3(0.95, 0.72, 1.45), lit.w * 0.45) * w.x;
	a *= w.y;

	float keep = smoothstep(brow, brow + 14.0, v_p.y);
	if (alone + hoop > 0.5) {                             // 대화의 얼굴은 위의 타래와 아래의 자락과 양옆이 어둠으로 스러진다
		keep *= smoothstep(-161.0, -118.0, v_p.y) * smoothstep(111.0, 58.0, v_p.y) * smoothstep(123.0, 112.0, abs(v_p.x));
	} else {
		bool inner = v_kind < 2.5 || (under && v_face < 0.0);      // 속의 어둠은 그보다 위에서 끝나야 올 사이로 검게 비치지 않는다
		float hem = inner ? 70.0 : 92.0 - 17.0 * hash(floor(v_uv.x * 82.0));
		keep *= smoothstep(hem, hem - 9.0, v_p.y);          // 아래 끝은 올마다 다른 데서 끝나며 넓은 천으로 스며든다
	}
	if (how.x > 0.001) {                                  // 가로로 찢긴다. 줄마다 넷 가운데 하나만 그린다
		float row = hash(floor(v_w.y / 6.0) + floor(how.z * 7.0) * 17.0);
		keep *= step(abs(row - 0.5 - v_band), 0.125);
	}
	COLOR = vec4(c * COLOR.rgb, a) * (how.y * COLOR.a * keep * over_decks(v_w));
}
