// 등을 돌린 요원의 부품. 출구로 걸어 들어가 계단을 오를 때만 쓴다(scripts/gfx/actors/AgentAway.gd).
// 새로 빚은 것이 아니라 agent_parts 의 입체를 다른 쪽에서 본 것이다. 화면의 점을 인물의 점으로 돌려놓고(own) 같은 모양 함수에 넘긴다.
//
//   opt.x  인물이 향한 쪽. 0 이면 화면의 오른쪽, PI/2 이면 화면 안쪽(등이 보인다)
//   opt.yzw  부품의 변형. agent_parts 의 opt.xyz 와 같다
//   bend   마디가 앞으로 들린 각도. 두 마디를 한 장에 굽지 않고 마디마다 따로 굽는다. 등 뒤에서 보면 다리가 앞뒤로 흔들리는 것이
//          깊이로 숨으므로, 들린 각도마다 짧아 보이는 그림이 따로 있어야 한다. 원점은 그 마디의 위쪽 관절이다
//
// agent_parts 는 부품마다 옆에서 보기 좋게 조금씩 돌려 앉혀 두었다(TURN, toward). 여기서는 정말로 향한 쪽대로 보아야 하므로 그 돌림을 지운다.

#include "res://tools/bake/human_parts.gdshaderinc"

const float DOWN = 0.25;                // 눈이 내려다보는 각도. 화면 아래쪽에 있는 문의 바닥이 보이는 만큼이다

float raise_() {
	return bend;
}

vec4 kit() {
	return vec4(opt.yzw, 0.0);
}

// 화면의 점을 인물의 점으로 옮긴다. x 앞, y 아래, z 인물의 오른쪽
vec3 own(vec3 p) {
	float c = cos(DOWN);
	float s = sin(DOWN);
	p = vec3(p.x, p.y * c - p.z * s, p.y * s + p.z * c);
	return toward(p, -opt.x);
}

// 아래로 늘어진 마디를 앞으로 a 만큼 들었을 때, 인물의 점을 그 마디의 점으로 옮긴다
vec3 limbs(vec3 p, float a) {
	return vec3(r2(a) * p.xy, p.z);
}

// bend 만큼 들린 마디가 화면에서 누운 각도. 그림에서는 이만큼 되돌려 늘 아래로 세워 굽는다. 그래야 여러 각도의 그림이 좁은 네모에 들어간다.
// 보는 쪽으로 곧장 뻗어 거의 점으로 보이는 마디는 누운 각도를 말할 수 없으므로 돌리지 않는다. 게임에서는 AgentAway.lying 이 같은 값을 센다.
float lying() {
	vec2 way = vec2(sin(bend) * cos(opt.x), cos(bend) * cos(DOWN) - sin(bend) * sin(opt.x) * sin(DOWN));
	return atan(-way.x, way.y) * smoothstep(0.15, 0.40, length(way));
}

vec3 stood(vec3 p) {
	return limbs(own(vec3(r2(lying()) * p.xy, p.z)), bend);
}

// 관절 너머를 잘라 낸다. side 가 1 이면 관절 위쪽(y < 0)을 남기고, 관절에는 반지름 r 인 공을 남겨 이음매를 둥글린다
float joint(float d, vec3 q, float side, float r) {
	return q.y * side > 0.0 ? smax(d, length(q) - r, 0.3) : d;
}

#define toward(q, a) (q)
#define bend 0.0
#define opt kit()

const float LEAN = 0.20;                // 걸을 때 윗몸이 앞으로 기운 각도. 몸통과 배낭과 띠를 이 각도로 구웠다

vec3 chest(vec3 p) {
	return limbs(own(p), -LEAN);
}

// ── 몸통, 허리띠, 깃을 한 장으로 ──
#ifdef BACK_TRUNK
#define AGENT_TORSO
#define shape torso_shape
#define paint torso_paint
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef AGENT_TORSO
#undef TURN
#undef shape
#undef paint
#define AGENT_BELT
#define TURN TURN_BELT
#define shape belt_shape
#define paint belt_paint
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef AGENT_BELT
#undef TURN
#undef shape
#undef paint
#define AGENT_COWL
#define TURN TURN_COWL
#define shape cowl_shape
#define paint cowl_paint
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef AGENT_COWL
#undef TURN
#undef shape
#undef paint

vec3 waist(vec3 p) {
	return limbs(own(p), -LEAN * 0.35);
}

vec2 shape(vec3 p) {
	vec2 r = torso_shape(chest(p));
	vec2 b = belt_shape(waist(p));
	r = both(r, vec2(b.x, b.y + 10.0));
	b = cowl_shape(chest(p));
	return both(r, vec2(b.x, b.y + 20.0));
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	if (id < 9.5) torso_paint(chest(p), n, id, worn, pit, col, shine, glow);
	else if (id < 19.5) belt_paint(waist(p), waist(n), id - 10.0, worn, pit, col, shine, glow);
	else cowl_paint(chest(p), n, id - 20.0, worn, pit, col, shine, glow);
}
#endif

// ── 뼈 하나에 붙는 부품들. 모양 함수를 그대로 부르고 보는 쪽만 바꾼다 ──
#ifdef BACK_HEAD
#define AGENT_HEAD
#define TURN TURN_HEAD
#define PLACE(p) limbs(own(p), -0.05)
#endif
#ifdef BACK_PACK
#define AGENT_PACK
#define PLACE(p) chest(p)
#endif
#ifdef BACK_REVIVE
#define AGENT_REVIVE
#define PLACE(p) chest(p)
#endif
#ifdef BACK_FRAG
#define AGENT_FRAG
#define PLACE(p) own(p)
#endif
#ifdef BACK_PAULDRON
#define AGENT_PAULDRON
#define PLACE(p) own(p)
#endif
#ifdef BACK_GUN
// 총구를 비스듬히 내려 든 총. 원점은 손잡이다
#define AGENT_GUN
#define PLACE(p) limbs(own(p), -0.62)
#endif
#ifdef BACK_TAIL
// 옷자락은 등 뒤에 늘어진 천이라 넓은 면이 뒤를 본다
#define AGENT_TAIL
vec3 hung(vec3 q) {
	return vec3(q.z, q.y, -q.x);
}
#define PLACE(p) hung(own(p))
#endif

#ifdef PLACE
#define shape form
#define paint skin
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef shape
#undef paint
vec2 shape(vec3 p) {
	return form(PLACE(p));
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	skin(PLACE(p), n, id, worn, pit, col, shine, glow);
}
#undef PLACE
#endif

// ── 몸에 덧댄 부품들. 몸은 가림막(재질 99)으로만 넣는다. 그래야 몸에 가려 보이지 않을 안쪽까지 그려지지 않는다 ──
#ifdef BACK_CASQUE
#define PLACE(p) limbs(own(p), -0.05)
#define AGENT_HEAD
#endif
#ifdef BACK_SASH
#define PLACE(p) chest(p)
#define AGENT_TORSO
#endif
#ifdef BACK_CUIRASS
#define PLACE(p) chest(p)
#define AGENT_TORSO
#endif
#ifdef BACK_CUISSE
// 앞을 덮은 판을 바깥으로 더 돌려 앉힌다. 그대로 두면 등 뒤에서는 보이지 않는다
vec3 around(vec3 q) {
	float c = cos(1.2);
	float s = sin(1.2);
	return vec3(q.x * c + q.z * s, q.y, -q.x * s + q.z * c);
}
#define PLACE(p) around(stood(p))
#define AGENT_LEG
#endif
#ifdef BACK_JET
#define PLACE(p) stood(p)
#define AGENT_LEG
#endif
#ifdef BACK_BRACER
#define PLACE(p) stood(p)
#define AGENT_SLEEVE
#endif

#ifdef PLACE
#define TURN TURN_UNDER
#ifdef AGENT_TORSO
#undef TURN
#endif
#define shape under
#define paint under_skin
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef shape
#undef paint
#ifdef TURN
#undef TURN
#endif
#undef AGENT_HEAD
#undef AGENT_TORSO
#undef AGENT_LEG
#undef AGENT_SLEEVE

#ifdef BACK_SASH
#define AGENT_SASH
#endif
#ifdef BACK_JET
#define AGENT_JET
#endif
#ifndef BACK_SASH
#ifndef BACK_JET
#define AGENT_PLATE
#endif
#endif
#define shape form
#define paint skin
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef shape
#undef paint

float body(vec3 p) {
#ifdef BACK_CUISSE
	return under(stood(p) - vec3(0.0, 12.4, 0.0)).x;
#endif
#ifndef BACK_CUISSE
	return under(PLACE(p)).x;
#endif
}
#ifdef BACK_CASQUE
// 옆에서는 보이지 않아 뚫어 두었던 투구의 뒤통수를 막는다. 그대로 두면 등 뒤에서 둥근 구멍이 외눈처럼 보인다
float nape(vec3 q) {
	float h = egg(q, vec3(-0.4, -5.7, 0.0), vec3(5.2, 5.75, 4.95));
	float d = smax(smax(max(h, -(h + 0.75)), q.x + 1.4, 0.3), abs(q.y + 5.2) - 3.1, 0.3);
	return groove(d, abs(q.z) - 1.9, 0.20, 0.25);
}
#endif
vec2 shape(vec3 p) {
	vec2 r = both(form(PLACE(p)), vec2(body(p) + 0.7, 99.0));        // 덮개는 옷에 조금 파묻혀 있다. 가림막을 그만큼 얇게 해야 군데군데 끊기지 않는다
#ifdef BACK_CASQUE
	r = both(r, vec2(nape(PLACE(p)), 1.0));
#endif
	return r;
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	skin(PLACE(p), n, id, worn, pit, col, shine, glow);
}
#undef PLACE
#endif

// ── 접어서 등에 붙인 날개. kit.x 단계, kit.y 오른쪽 1 왼쪽 -1 ──
#ifdef BACK_WING
#define AGENT_WING
#define shape form
#define paint skin
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef shape
#undef paint
const float FOLDED = 0.62;
vec3 folded(vec3 p) {
	p = chest(p);
	p.z *= kit().y;
	vec3 x = -normalize(vec3(-0.20, 0.93, 0.30));          // 뿌리에서 끝까지. 아래로 늘어지며 조금 벌어진다
	vec3 z = vec3(-0.80, 0.0, 0.60);                        // 넓은 면이 등 뒤와 바깥 사이를 본다
	z = normalize(z - x * dot(x, z));
	vec3 y = cross(z, x);
	return vec3(dot(p, x), dot(p, y), dot(p, z)) / FOLDED;
}
vec2 shape(vec3 p) {
	vec2 r = form(folded(p));
	return vec2(r.x * FOLDED, r.y);
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	skin(folded(p), n, id, worn, pit, col, shine, glow);
}
#endif

// ── 다리. 허벅지는 엉덩이가, 정강이는 무릎이 원점이다 ──
#if defined(BACK_THIGH) || defined(BACK_KIT) || defined(BACK_SHIN)
#define AGENT_LEG
#define TURN TURN_LEG
#define shape form
#define paint skin
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef shape
#undef paint
#endif

#if defined(BACK_THIGH) || defined(BACK_KIT)
vec3 at_knee(vec3 p) {
	return stood(p) - vec3(0.0, 12.4, 0.0);
}
vec2 shape(vec3 p) {
	vec3 q = at_knee(p);
	vec2 r = form(q);
#ifdef BACK_KIT
	return r.y < 2.5 ? vec2(r.x, 99.0) : r;          // 오른쪽 허벅지에 찬 주머니와 띠만 남긴다
#endif
	return vec2(joint(r.x, q, 1.0, 2.6), r.y);
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	skin(at_knee(p), n, id, worn, pit, col, shine, glow);
}
#endif

#ifdef BACK_SHIN
const float SHIN = 11.4;
vec2 shape(vec3 p) {
	vec3 q = stood(p);
	vec2 r = form(q);
	r.x = joint(r.x, q, -1.0, 3.3);
	// 정강이를 감싼 장화의 목. 발은 발목에서 따로 꺾인다
	vec3 f = q - vec3(0.0, SHIN, 0.0);
	vec2 b = boot_bent(f, 0.0);
	return both(r, vec2(joint(b.x, f, 1.0, 2.2), b.y + 10.0));
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = stood(p);
	if (id < 9.5) {
		skin(q, n, id, worn, pit, col, shine, glow);
		return;
	}
	glow = 0.0;
	if (id < 11.5) hard(q, BOOT, 0.38, worn, pit, col, shine);
	else if (id < 13.5) hard(q, DARK * 1.15, 0.38, worn, pit, col, shine);
	else hard(q, GEAR, 0.5, worn, pit, col, shine);
}
#endif

// ── 발. 원점은 발목이고, 뒤꿈치가 들린 만큼(bend) 발끝이 아래를 본다 ──
#ifdef BACK_BOOT
#define AGENT_BOOT
#define shape form
#define paint skin
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef shape
#undef paint
vec3 stepped(vec3 p) {
	return limbs(own(p), -raise_());
}
vec2 shape(vec3 p) {
	vec3 q = stepped(p);
	vec2 r = boot_bent(q, 0.0);
	return vec2(joint(r.x, q, -1.0, 2.2), r.y);
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	skin(stepped(p), n, id, worn, pit, col, shine, glow);
}
#endif

// ── 팔. 위팔은 어깨가, 아래팔은 팔꿈치가 원점이고 주먹까지 이어져 있다 ──
#if defined(BACK_UARM) || defined(BACK_FARM)
#define AGENT_SLEEVE
#define shape form
#define paint skin
#include "res://tools/bake/agent_parts.gdshaderinc"
#undef shape
#undef paint
#endif

#ifdef BACK_UARM
vec3 at_elbow(vec3 p) {
	return stood(p) - vec3(0.0, 7.8, 0.0);
}
vec2 shape(vec3 p) {
	vec3 q = at_elbow(p);
	vec2 r = form(q);
	return vec2(joint(r.x, q, 1.0, 2.1), r.y);
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	skin(at_elbow(p), n, id, worn, pit, col, shine, glow);
}
#endif

#ifdef BACK_FARM
vec2 fist(vec3 q) {
	q -= vec3(0.0, 7.6, 0.0);
	return hand_bent(q, 0.0, 1.95);
}
vec2 shape(vec3 p) {
	vec3 q = stood(p);
	vec2 r = form(q);
	r.x = joint(r.x, q, -1.0, 2.1);
	vec2 h = fist(q);
	return both(r, vec2(h.x, h.y + 10.0));
}
void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	vec3 q = stood(p);
	glow = 0.0;
	if (id < 9.5) skin(q, n, id, worn, pit, col, shine, glow);
	else if (id < 11.5) hard(q, DARK * 1.25, 0.30, worn, pit, col, shine);
	else hard(q, GEAR * 0.75, 0.44, worn, pit, col, shine);
}
#endif

#undef toward
#undef bend
#undef opt
