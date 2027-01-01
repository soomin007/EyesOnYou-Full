shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 최종 보스가 첫째 장과 둘째 장에 뒤집어쓴 큰 두건(scripts/gfx/actors/BigHood.gd)과, 그것이 흘러내린 뒤의 작은 두건(BareHood.gd).
// 대화 창에 나오는 옛 VEIL 의 얼굴(scripts/ui/OldVeilFace.gd)도 큰 두건이라 이것으로 그린다.
// 머리는 납작한 그림이 아니라 겉면의 삼각형이고 꼭짓점을 여기서 돌린다. 천이 여러 폭이라 폭마다 매달린 자리를 축으로 벌어지고 흘러내린다(pin, loose, slid).
// 보는 눈이 방의 눈(화면 앞 1300px)이라 방과 정비 팔과 같은 원근으로 보인다(seat).
//   VERTEX  = 머리의 한가운데에서 잰 자리(px)
//   CUSTOM0 = x 앞뒤 자리, y 바깥을 보는 쪽(올에서는 올이 가는 쪽), zw 양옆에 붙은 두 면이 보는 쪽. 방향은 수 하나에 접혀 있다(unfold)
//   CUSTOM1 = x 올의 반너비, y 매달린 자리에서 먼 정도(0~1), z 눈의 판에서 세로 자리, w 갈래 + 16 * 폭의 번호
//             갈래는 0 속의 어둠, 1 발판에 지는 그늘, 2 두 눈이 놓인 판, 3 천, 4 천을 얽은 케이블, 5 흘러내린 올, 7 천장으로 오르는 케이블이다
//             어둠에서는 UV.x 가(UV.y 가 1 이면 또렷하게 끊지 않고 그대로 스러진다), 눈의 판에서는 x 와 z 가 판 위의 자리이고 UV.x 가, 가장자리로 가며 옅어지는 몫이다
//   천장으로 오르는 케이블은 다르게 적는다: VERTEX.x 는 천에서 천장까지의 몫, CUSTOM0 은 꽂힌 자리와 거기서 뻗어 나온 쪽,
//             CUSTOM1 은 x 가운데에서 옆으로 벌린 거리, y 뻗어 나온 길이 + 1000 * 줄의 번호, z 천장에서 옆으로 비켜난 거리다
//             줄의 번호는 1~3 이고, 머리를 천장에 매단 굵은 다발이다. 머리의 뒤에 그린다
//   천에서는 CUSTOM1.z 가 1 이면 천의 속이다. 등을 돌린 면만 그린다. 벌어진 두건과 속이 빈 두건에서 먼 쪽의 천이 이것으로 보인다.
//             3 이면 바닥에 누운 뒤쪽 자락이다. 몸의 뒤에 있으므로 속의 어둠보다 먼저 그린다
//             2 이면 밑에 받친 천이다. 겉과 같은 그림을 조금 작고 어둡게 먼저 깔아, 주름과 주름 사이의 가는 틈이 접힌 그늘로 보이게 한다
//   어둠에서는 CUSTOM1.x 가 1 이면 고개를 돌려도 보는 쪽을 향해 있는 속기둥이다
//   그늘에서는 VERTEX 가 발판 위의 자리(x, 깊이)이고 UV.x 가 짙기다
//   COLOR   = 흰색으로 둔다. 노드와 부모의 modulate 가 여기로 온다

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

float hash(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }

float soft_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i.x + i.y * 57.0), b = hash(i.x + 1.0 + i.y * 57.0), c = hash(i.x + (i.y + 1.0) * 57.0), d = hash(i.x + 1.0 + (i.y + 1.0) * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 수 하나에 접어 둔 방향을 편다. 접는 쪽은 Shroud.Pile._fold 다
vec3 unfold(float f) {
	float up = floor(f / 4096.0);
	vec2 e = vec2(f - up * 4096.0, up) / 4095.0 * 2.0 - 1.0;
	vec3 n = vec3(e, 1.0 - abs(e.x) - abs(e.y));
	float t = clamp(-n.z, 0.0, 1.0);
	return normalize(n + vec3(n.x >= 0.0 ? -t : t, n.y >= 0.0 ? -t : t, 0.0));
}

float lump(vec2 q, vec2 r) {
	vec2 u = pow(abs(q) / r, vec2(2.35));
	return (pow(u.x + u.y, 1.0 / 2.35) - 1.0) * min(r.x, r.y);
}

const int MANY = 8;
const float FAR = 1300.0;                                // 방의 눈에서 요원의 줄까지. Depth.EYE_D 와 같다

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec2 dim = vec2(0.6666667, 0.0);                 // 눈의 빛과 폭 하나만 놓았을 때의 빛이 담긴 절반 크기의 칸이 놓인 자리
uniform vec3 pin[MANY];                                  // 폭이 매달린 자리
uniform vec4 loose[MANY];                                // 폭이 돌아간 각(축과 크기를 한데 적은 것)과 남아 있는 정도
uniform vec4 slid[MANY];                                 // 폭이 제자리에서 벗어난 거리와, 벌어진 정도
uniform vec3 seat = vec3(0.0, 18.0, 1470.0);             // 방의 눈에서 잰 머리의 자리. z 는 눈에서 머리까지의 깊이다
uniform vec3 roof = vec3(0.0, -230.0, -230.0);           // 다발이 모이는 천장의 자리. 머리에서 잰다
uniform vec3 lying = vec3(10000.0, 0.0, 1.0e6);          // 머리의 한가운데에서 발판까지의 높이와, 눌려 납작해진 몫과, 발판의 반너비. 발판보다 아래의 천은 그 위에 펼쳐진다
uniform vec4 at0 = vec4(-30.0, 4.0, 12.6, 20.5);         // 타는 눈: 가운데, 반너비, 반높이
uniform vec4 at1 = vec4(30.0, 4.0, 12.6, 20.5);          // 꺼져 있다가 되살아나는 눈
uniform vec4 lid0 = vec4(0.10, 0.12, 1.0, 1.0);
uniform vec4 lid1 = vec4(0.40, -0.10, 0.0, -4.5);
uniform vec4 lit = vec4(1.0, 1.0, 0.0, 0.0);             // 천에 닿는 방의 빛, 왼쪽 눈과 오른쪽 눈이 천에 던지는 빛, 맞은 순간
uniform vec2 flow = vec2(0.3, 1.0);                       // 다발의 속에서 새는 빛, 속의 어둠과 눈이 남아 있는 정도
uniform vec3 air = vec3(1.0);                            // 천과 케이블에 곱하는 색. 무대 뒤에 있을 때는 어둡고 차갑다. 눈의 빛에는 곱하지 않는다
uniform vec3 pale = vec3(640.0, 150.0, 118.0);           // 배경에서 밝은 원판의 가운데(월드)와 반지름. 이 밖은 어두운 벽이다
uniform float rest = 0.0;                                // 발판에 얹힌 정도. 밑에 그늘이 진다
uniform vec2 neck = vec2(60.0, 170.0);                   // 목과 자락의 끝. 이 사이에서 천이 고개를 덜 따라 돈다
uniform float spill = 1900.0;                            // 눈의 빛이 번지는 거리의 제곱
uniform float deep = 1.0;                                // 천의 주름이 윤곽을 가릴 만큼 깊은가. 작은 두건의 골은 얕아서 0 이다
uniform float swell = 1.0;                               // 부푼 크기
uniform float drawn = 0.0;                               // 정수리가 케이블에 끌려 올라가 고깔처럼 좁아진 정도
uniform vec2 ripple = vec2(0.0);                         // 맞은 천이 출렁이는 폭(px)과 물결의 자리
uniform vec2 trail = vec2(0.0);                          // 날아갈 때 자락이 뒤로 끌린 거리(px)
uniform vec2 slump = vec2(0.0, 1.0);                     // 속이 비어 내려앉은 정도와, 정수리가 넘어간 쪽
uniform vec3 spread = vec3(50.0, 1.0e6, 1.0e6);          // 바닥에 닿은 자락이 둘레로 퍼지는 거리와, 바닥의 앞쪽 끝(머리에서 잰 깊이)과, 자락이 넘지 않는 반지름
uniform vec4 inner = vec4(0.0);                          // 속천의 그림이 담긴 칸. 내려앉은 두건의 열린 자리에 비친다
uniform vec4 soak = vec4(0.0);                           // 정수리의 소켓으로 흘러드는 남의 빛. 빛깔과 세기
uniform vec3 crown = vec3(0.0, -84.0, -21.0);            // 소켓의 자리
uniform float cut = 0.0;                                 // 천장으로 오르던 다발이 끊겨 말려 올라간 정도
uniform vec4 hang[3];                                    // 다발마다 끊어진 끝이 매달려 있는 자리(머리에서 잰다)와 끊긴 정도. 0 이면 제자리에 이어져 있다
uniform float clock = 0.0;
uniform float shut = 0.0;                                // 다발이 지나가던 정수리를 둥글게 오므려 닫은 정도. 다발 없이 그리는 얼굴에만 쓴다
uniform float ring = 0.0;                                // 뒤에서 오는 빛. 모습을 드러내지 않은 얼굴에만 쓴다
uniform vec4 window = vec4(-20000.0, -10000.0, 10000.0, 20000.0);      // 보이는 높이(머리에서 잰 px). 위의 둘과 아래의 둘 사이에서 스러진다

// 꼭짓점에서 화소로 넘기는 값은 넷씩 묶는다. 오래된 그래픽 칩은 15줄까지만 넘길 수 있고 엔진이 그중 9줄을 쓴다(tools/shader_rows.py)
varying vec4 v_pw;
#define v_p v_pw.xy                                        // 다 돌린 뒤의 자리(px)
#define v_w v_pw.zw
varying vec4 v_un;
#define v_uv v_un.xy
varying vec4 v_af;
#define v_at v_af.xyz                                       // 눈의 판에서는 판 위의 자리와 옅어지는 몫, 다발에서는 x 가 천장까지의 몫이다
#define v_face v_af.w                                    // 보는 쪽으로 향한 정도. 0 이 윤곽이다
varying vec4 v_fo;
#define v_fx v_fo.xyz
#define v_open v_fo.w
varying flat vec4 v_km;
#define v_kind v_km.w
#define v_mix v_km.xyz                                 // 세 빛을 섞는 몫
#define v_near v_un.zw                                     // 두 눈에 가까운 정도. 눈의 빛은 가까운 천에만 번진다. 테두리를 다 물들이면 커다란 눈알로 보인다.
varying vec4 v_lk;
#define v_keep v_lk.w                                    // 천의 폭이 붙어 있는 정도. 한 폭의 꼭짓점은 모두 같은 값이다
#define v_lie v_lk.xyz                                      // 바닥에 누운 자락인가와, 구겨져 접힌 자리의 그늘과, 정수리의 소켓에 가까운 정도(속천에서는 얼굴에서 먼 정도). 줄에서는 끊어진 끝의 무늬와 가닥의 수와 해진 길이다

// r 은 도는 축이고 그 길이가 각이다
vec3 spun(vec3 v, vec3 r) {
	float a = length(r);
	if (a < 0.0001) return v;
	vec3 k = r / a;
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}

vec3 rolled(vec3 p) {
	float c = cos(pose.z), s = sin(pose.z);
	return vec3(c * p.x - s * p.y, s * p.x + c * p.y, p.z);
}

// 머리에서 잰 자리가 화면의 어디에 오는가. 머리의 한가운데가 원점이다
vec2 on_glass(vec3 q) {
	return (seat.xy + q.xy) * FAR / (seat.z - q.z) - seat.xy * FAR / seat.z;
}

// 정수리가 케이블에 매달린 모양. 어깨 위가 고깔처럼 좁아지고, 뒤로 물러나 있던 꼭대기가 몸의 한가운데로 온다
vec3 hung(vec3 p) {
	float up = p.y / min(crown.y, -1.0), thin = 1.0 - drawn * (0.32 * smoothstep(-0.05, 0.55, up) + 0.30 * smoothstep(0.45, 0.95, up));
	return vec3(p.x * thin, p.y, p.z * thin - crown.z * thin * drawn * smoothstep(0.25, 1.0, up));
}

// 다발이 지나가던 정수리를 둥글게 오므린다. 눈썹 위(-84)로 h 만큼 올라간 천을 몇 배로 오므리는가
float drawn_in(float h) {
	float wide = 30.0 + 38.0 * (1.0 - smoothstep(-6.0, 44.0, h));        // 그 높이에서 다발을 감싼 천의 반너비(Shroud 의 shape)
	return 66.5 * (1.0 - min(h / 50.0, 1.0)) / wide;
}

// 오므린 다음의 자리. 머리 꼭대기의 한 점으로 모인다. lap 은 두 폭이 솔기에서 겹친 거리다
vec3 gathered(vec3 p, float lap) {
	float h = max(-84.0 - p.y, 0.0), left = 1.0 - min(h / 50.0, 1.0), m = drawn_in(h), back = 14.0 * (left - 1.0);
	return mix(p, vec3((p.x - lap) * m + lap, -124.0 + 40.0 * left * left, back + (p.z - back) * m), shut * step(0.001, h));
}

// 그 자리(p 는 오므리기 전이다)에서 겉이 보는 쪽
vec3 crowned(vec3 n, vec3 p) {
	float h = max(-84.0 - p.y, 0.0), rise = 1.6 * (1.0 - min(h / 50.0, 1.0));
	vec3 up = vec3(n.x * rise, n.y * drawn_in(h) + dot(p.xz, n.xz) * (drawn_in(h + 0.5) - drawn_in(h - 0.5)), n.z * rise);
	return normalize(mix(n, normalize(up + vec3(0.0, -0.0001, 0.0)), shut * smoothstep(0.0, 6.0, h)));
}

// 속이 빈 천이 제 무게로 내려앉은 모양. 옆은 접혀 겹겹이 불룩해지고, 이마는 처지고, 정수리는 한쪽으로 넘어간다.
// az 는 머리를 두른 자리(라디안)이고, w 로 접힌 자리의 밝기를 돌려준다
vec4 fallen(vec3 q, float az) {
	float h = max(lying.x - q.y, 0.0), t = min(h / 118.0, 1.2);
	float turn = h * 0.150 + 1.3 * sin(2.0 * az + 0.7) + 0.6 * sin(5.0 * az + 2.0);
	float body = smoothstep(0.0, 0.16, t) * (1.0 - smoothstep(0.72, 1.0, t));
	float brow = smoothstep(4.0, 34.0, q.z) * (1.0 - smoothstep(22.0, 56.0, abs(q.x)));
	h *= 1.0 - slump.x * (0.47 + 0.22 * brow);
	h += slump.x * (1.6 * cos(turn) * body - 10.0 * t * t);
	q.xz *= 1.0 + slump.x * 0.14 * (1.0 - t);
	q.xz += normalize(q.xz + vec2(0.001, 0.0)) * slump.x * body * 5.4 * sin(turn);
	q.x += slump.x * slump.y * 30.0 * t * t;
	return vec4(q.x, lying.x - max(h, 0.0), q.z, 0.5 - 0.5 * cos(turn));
}

// 천에 꽂힌 자리 a 에서 way 쪽으로 arm 만큼 뻗어 나와 천장으로 휘어 오르는 줄의 한 점
vec3 rope(float t, vec3 a, vec3 way, float arm, float aside) {
	vec3 d = roof + vec3(aside, 0.0, 0.0), b = a + way * arm, c = d + vec3(0.0, 0.35 * length(d - a), 0.0);
	float u = 1.0 - t;
	return a * u * u * u + b * 3.0 * u * u * t + c * 3.0 * u * t * t + d * t * t * t;
}

// 큰 두건의 눈. 지금의 VEIL 의 눈(veil_eyes)과 같은 꼴이고, 타는 눈은 위쪽 끝이 느리게 일렁인다.
// 돌려주는 값은 x 몸, y 가운데의 흰빛, z 번진 빛이다. l 은 위 눈꺼풀이 내려온 몫과 그 기울기와 밝기와, 일렁이는 정도(음수면 식은 눈이 번진 정도)다
vec3 burning(vec2 p, vec4 e, vec4 l, float px) {
	vec2 q = p - e.xy, r = max(e.zw, vec2(0.25));
	float up = clamp(-q.y / r.y, 0.0, 1.3);
	q.x += max(l.w, 0.0) * up * up * 2.6 * (soft_noise(vec2(p.y * 0.05 + clock * 0.9, 3.0)) - 0.5);
	q.y += max(l.w, 0.0) * up * up * 3.0 * soft_noise(vec2(q.x * 0.05 + 5.0, clock * 1.1));
	float d = lump(q, r), R = r.x * 3.2;
	d = max(d, length(vec2(q.x, q.y - l.y * q.x + r.y * (1.0 - 2.0 * l.x) - R)) - R);
	float open = clamp(r.y / 4.0, 0.0, 1.0), soft = max(0.6 * px, -l.w);
	float body = smoothstep(soft, -soft, d) * l.z * open, far = max(d, 0.0);
	far *= 12.6 / max(e.z, 1.0);                         // 번지는 거리는 눈의 크기를 따른다
	return vec3(body, body * smoothstep(0.0, -0.60 * min(r.x, r.y), d), (0.42 * exp(-far / 3.6) + 0.26 * exp(-far / 14.0)) * l.z * open);
}

void vertex() {
	float kind = mod(CUSTOM1.w, 16.0);
	int id = int(CUSTOM1.w * 0.0625 + 0.001);
	v_uv = UV;
	v_face = 1.0;
	v_open = 0.0;
	v_keep = 1.0;
	v_near = vec2(0.0);
	v_lie = vec3(0.0);
	vec3 n = vec3(0.0, 0.0, 1.0);
	vec2 a = pose.xy;
	if (kind > 6.5) {
		float t = mix(cut, 1.0, VERTEX.x);
		vec3 r = loose[id].xyz, from = pin[id] + spun(CUSTOM0.xyz - pin[id], r) + slid[id].xyz, out_ = spun(unfold(CUSTOM0.w), r);
		from = rolled(turned(from, a));
		out_ = rolled(turned(out_, a));
		float arm = mod(CUSTOM1.y, 1000.0), half_ = CUSTOM1.x;
		int one = int(CUSTOM1.y * 0.001) - 1;
		vec4 off = hang[one];
		// 끊긴 다발은 천장에서 곧게 늘어지고, 속의 가닥마다 끊어진 길이가 다르다
		from = mix(from, off.xyz, off.w);
		out_ = normalize(mix(out_, vec3(0.0, -1.0, 0.0), off.w));
		half_ *= mix(1.0, 0.70 + 0.30 * smoothstep(0.0, 0.10, t), off.w);
		v_lie = vec3(float(one) * 11.0, 9.0, 0.20 * off.w);
		vec3 q = rope(t, from, out_, arm, CUSTOM1.z);
		vec2 at = on_glass(q), way = on_glass(rope(t + 0.02, from, out_, arm, CUSTOM1.z)) - at;
		way = normalize(way + vec2(0.0, -0.0001));
		at += vec2(-way.y, way.x) * half_ * FAR / (seat.z - q.z);
		v_at = vec3(t, sign(CUSTOM1.x), off.w);
		v_keep = 1.0 - max(step(1.5, slid[id].w) * step(cut, 0.0), step(0.99, cut));      // 폭이 떨어져 나가면 거기 꽂힌 케이블도 끊긴다
		VERTEX = at;
	} else if (kind > 0.5 && kind < 1.5) {
		v_at = vec3(0.0);
		VERTEX = on_glass(vec3(VERTEX.x, lying.x, VERTEX.y));
	} else {
		vec3 p = vec3(VERTEX, CUSTOM0.x), way = unfold(CUSTOM0.y), near = unfold(CUSTOM0.z), past = unfold(CUSTOM0.w);
		v_at = vec3(CUSTOM1.x, CUSTOM1.z, UV.x);
		vec3 big = normalize(vec3(p.x, 0.0, p.z * 1.18));    // 주름을 뺀 두건의 겉이 보는 쪽
		if (kind > 2.5) {
			vec4 l = loose[id], s = slid[id];
			vec3 r = l.xyz * mix(0.25 + 0.75 * CUSTOM1.y, 1.0, step(1.5, s.w));      // 매달린 데서 멀수록 더 벌어져 천이 휜다. 떨어져 나가면 통째로 돈다
			p = pin[id] + spun(p - pin[id], r) + s.xyz;
			way = spun(way, r);
			near = spun(near, r);
			past = spun(past, r);
			big = spun(big, r);
			if (shut > 0.0) {
				near = crowned(near, p);
				past = crowned(past, p);
				big = crowned(big, p);
				p = gathered(p, id == 4 || id == 5 ? 3.5 : (id == 3 || id == 6 ? -3.5 : 0.0));
			}
			v_open = s.w;
			v_keep = l.w;
			vec2 d0 = p.xy - at0.xy, d1 = p.xy - at1.xy;
			float far = mix(spill, 24000.0, step(1.5, s.w));      // 떨어져 나가며 펼쳐진 폭은 속이 눈빛을 멀리까지 받는다
			v_near = vec2(exp(-dot(d0, d0) / far), exp(-dot(d1, d1) / far));
			d0 = (p - crown).xy;
			v_lie.z = exp(-dot(d0, d0) / 1500.0);
			if (kind < 3.5 && v_at.y > 0.5 && v_at.y < 1.5) v_lie.z = smoothstep(58.0, 112.0, length(p.xy - vec2(0.0, 6.0)));      // 깊은 속일수록 어둡다
		}
		float low = smoothstep(neck.x, neck.y, p.y), iron = step(3.5, kind) * step(kind, 4.5) * step(0.5, -crown.y) * (1.0 - deep), az = atan(p.z, p.x);
		p = (iron > 0.5 ? hung(crown) + p - crown : hung(p)) * swell;      // 쇠 소켓은 찌그러지지 않는다
		a *= 1.0 - 0.40 * low;                               // 목 아래의 자락은 덜 따라 돌아, 돌릴수록 주름이 비스듬히 꼬인다
		vec3 q = rolled(turned(p, a)) * (1.0 + pose.w);
		n = rolled(turned(way, a));
		if (kind < 0.5) q = rolled(turned(p, a * (1.0 - CUSTOM1.x))) * (1.0 + pose.w);
		q.xy += low * vec2(2.2 * sin(clock * 0.9 + p.x * 0.03), 0.0) + trail * low * (0.55 + 0.45 * low + 0.20 * sin(p.x * 0.11 + p.z * 0.09 + clock * 9.0));
		q.x += ripple.x * sin(p.y * 0.075 + ripple.y) * (1.0 - smoothstep(0.35, 0.95, p.y / min(crown.y, -1.0)));
		if (slump.x > 0.0) {
			vec3 top = rolled(turned(hung(crown) * swell, a));
			vec4 f = iron > 0.5 ? fallen(top, 0.0) : fallen(q, az);
			if (iron > 0.5) {                                // 소켓은 통째로 옆으로 눕는다
				float r = slump.x * slump.y * 1.05, c0 = cos(r), s0 = sin(r);
				vec3 d = q - top;
				f.xyz += vec3(c0 * d.x - s0 * d.y, s0 * d.x + c0 * d.y, d.z);
			} else {
				v_lie.xy = vec2(0.62 * slump.x * smoothstep(0.0, 12.0, lying.x - q.y), f.w);
			}
			q = f.xyz;
		}
		q.y = mix(q.y, lying.x, lying.y * step(-900.0, -lying.x));
		float over = max(q.y - lying.x, 0.0);                // 발판에 닿은 자락은 둘레로 퍼져 눕고, 겹겹이 구겨진다
		if (over > 0.0) {
			float fold = 0.5 + 0.5 * sin(over * 0.17 + p.x * 0.045 + p.z * 0.06);
			float wide = length(q.xz) + 0.001;
			q.xz *= (min(wide, spread.z) + 0.15 * max(wide - spread.z, 0.0) + spread.x * (1.0 - exp(-over / 62.0))) / wide;
			q.z -= max(q.z - spread.y, 0.0) * 0.8;
			float far = abs(q.x) - lying.z + 34.0;           // 발판의 끝에서는 더 나가지 않고 겹쳐 쌓인다
			if (far > 0.0) q.x -= sign(q.x) * (far - 32.0 * (1.0 - exp(-far / 32.0)));
			q.y = lying.x - (1.0 + 4.0 * fold) * smoothstep(0.0, 14.0, over);
			v_lie.xy = vec2(smoothstep(0.0, 9.0, over), fold);
		}
		if (kind > 4.5) {                                  // 올은 언제나 보는 쪽으로 넓적하다
			q.xy += normalize(vec2(-n.y, n.x) + vec2(0.0001, 0.0)) * CUSTOM1.x;
			n = vec3(0.0, 0.0, 1.0);
		} else if (kind > 0.5 && (kind < 1.5 || kind > 2.5)) {
			vec3 see = normalize(vec3(-seat.xy, seat.z) - q);
			if (kind < 3.5) q -= (vec3(normalize(q.xz + vec2(0.001, 0.0)), 0.0).xzy * 1.2 + n * 1.3) * step(0.5, v_at.y);      // 안감과 받친 천은 겉의 윤곽 밖으로 나오지 않는다. 비탈진 정수리에서는 옆으로만 옮겨서는 모자란다
			near = rolled(turned(near, a));
			float a0 = dot(near, see), a1 = dot(rolled(turned(past, a)), see);
			v_face = a0 * a1 <= 0.0 ? 0.0 : (a0 > 0.0 ? min(a0, a1) : max(a0, a1));
			// 윤곽의 가까이에서만 주름마다 가린다. 앞쪽의 깊은 골까지 가리면 그 틈으로 뒤가 점점이 비친다
			float wide = dot(rolled(turned(big, a)), see);
			if (kind < 3.5) v_face = mix(v_face, wide, deep * smoothstep(0.20, 0.42, abs(wide)));
			// 누운 자락은 위를 보고 있어 보인다. 머리의 뒤로 돌아간 것은 몸에 가려 있어야 하므로 그대로 둔다
			float lain = step(0.001, over) * v_lie.x, fore = smoothstep(-0.12, 0.16, near.z);
			v_face = kind < 3.5 && v_at.y > 2.5 ? mix(-1.0, 0.5, lain * (1.0 - fore)) : mix(v_face, 0.5, lain * fore);
			if (kind < 3.5 && v_at.y > 1.5 && v_at.y < 2.5) v_face = mix(v_face, wide, deep) + 0.12;
		}
		VERTEX = on_glass(q);
	}
	v_p = VERTEX;
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_fx = fx_light(v_w, normalize(vec3(n.xy, max(n.z, 0.0) + 0.15)), 0.3);
	float side = clamp(a.x / 0.698, -1.0, 1.0);
	v_km = vec4(max(-side, 0.0), 1.0 - abs(side), max(side, 0.0), kind);
}

void fragment() {
	float edge = clamp(v_face / max(fwidth(v_face), 0.0001), 0.0, 1.0);      // 윤곽을 한 화소에 걸쳐 고르게 스러뜨린다
	float inside = step(1.5, v_open) * clamp(-v_face / max(fwidth(v_face), 0.0001), 0.0, 1.0);      // 떨어져 나가 뒤집힌 폭은 속도 보인다
	vec4 pic = texture(sheet, v_uv);
	vec3 off = texture(sheet, v_uv * 0.5 + dim).rgb;
	// 눈의 빛은 둘레보다 도드라진 주름과 솔기에만 걸린다. 고르게 두르면 어둠이 파인 자리가 아니라 볼록한 유리공으로 보인다
	vec2 crest = smoothstep(vec2(0.92), vec2(1.45), off.rg / max(texture(sheet, v_uv * 0.5 + dim, 3.4).rg, vec2(0.012)));
	float room = lit.x * (1.0 - 0.82 * lights_out);
	vec3 c;
	float a;
	if (v_kind < 0.5) {                                   // 속의 어둠
		a = (v_uv.y > 0.5 ? smoothstep(0.0, 1.0, v_uv.x) : clamp(v_uv.x / max(fwidth(v_uv.x), 0.0001), 0.0, 1.0)) * flow.y;
		c = vec3(0.010, 0.008, 0.017);
		if (slump.x > 0.0) {                              // 눈이 꺼지고 내려앉으면 구멍이 아니라 구겨진 속천이 보인다
			vec4 q = texture(sheet, mix(inner.xy, inner.zw, clamp(vec2(0.5 + v_p.x / 230.0, 0.40 + v_p.y / 190.0), 0.02, 0.98)));
			float crimp = 0.5 + 0.5 * sin(v_p.y * 0.42 + 2.2 * sin(v_p.x * 0.052 + 0.8) + 0.9 * sin(v_p.x * 0.13));
			c = mix(c, cloth(vec4(vec3(0.05 + 0.10 * crimp) * (0.55 + 3.0 * dot(q.rgb, v_mix)), 1.0)) * room * smoothstep(2.0, 26.0, v_p.y), slump.x * slump.x);
		}
		c *= a;
	} else if (v_kind < 1.5) {                            // 발판에 지는 그늘
		a = v_uv.x * v_uv.x * rest;
		c = vec3(0.0);
	} else if (v_kind > 1.5 && v_kind < 2.5) {            // 두 눈. 속의 어둠 위에 빛만 얹는다
		float px = max(length(vec2(dFdx(v_at.x), dFdy(v_at.x))), 0.02);
		vec3 a0 = burning(v_at.xy, at0, lid0, px), a1 = burning(v_at.xy, at1, lid1, px);
		float body = max(a0.x, a1.x), core = max(a0.y, a1.y), glow = a0.z + a1.z;
		c = (TONE * (body * 1.12 + glow * 0.75 * (1.0 - body)) + core * vec3(0.34, 0.52, 0.02)) * v_at.z * flow.y;
		a = body * v_at.z * flow.y;
	} else if (v_kind > 6.5) {                            // 다발. 케이블 사이로 보랏빛이 샌다
		vec3 three = min(pic.rgb, pic.aaa);
		float fade = smoothstep(1.0, 0.80, v_at.x), l = dot(three, v_mix);
		float dark = smoothstep(pale.z - 8.0, pale.z + 14.0, distance(v_w, pale.xy));      // 어두운 벽 앞에 놓인 토막은 가장자리의 빛을 돋운다
		l += dark * (1.5 * max(l - 0.09, 0.0) + 0.035 * pic.a);
		c = vec3(0.94, 0.97, 1.06) * l * (room * air + v_fx * 0.10);
		c += TONE * off.r * flow.x * (1.0 - 0.9 * v_at.z);      // 끊긴 다발에는 빛이 흐르지 않는다
		float wide = (v_at.y * 0.5 + 0.5) * v_lie.y * 0.999, strand = floor(wide), tip = fract(wide) * 2.0 - 1.0;
		float worn = v_lie.z * (0.25 + 0.75 * fract(sin((strand + v_lie.x) * 12.9898) * 43758.5453) + 0.20 * tip * tip);
		float left = v_lie.z > 0.0 ? smoothstep(worn, worn + 0.012, v_at.x) : 1.0;      // 끊어진 끝은 가닥마다 들쭉날쭉하고 끝이 둥글다
		a = pic.a * v_keep * left;
		c *= mix(0.45, 1.0, fade) * v_keep * left;        // 천장으로 갈수록 방의 그늘에 잠긴다
	} else if (v_kind < 3.5 && v_at.y > 0.5 && v_at.y < 1.5) {      // 먼 쪽 천의 속
		float on = clamp(-v_face / max(fwidth(v_face), 0.0001), 0.0, 1.0) * v_keep * step(v_open, 1.5);
		vec4 q = vec4(vec3(dot(min(pic.rgb, pic.aaa), v_mix) * 0.62 + 0.22 * slump.x), pic.a);      // 내려앉은 두건은 머리의 뒤쪽이 앞쪽 위로 넘겨다보인다
		a = pic.a * on;
		c = cloth(q) * (room * air) * mix(1.0, 0.55 + 0.45 * v_lie.y, v_lie.x) * mix(1.0, 0.18 + 0.82 * v_lie.z, deep);
		c += TONE * dot(off.rg * lit.yz * (0.25 + 0.75 * v_near), 0.02 + 0.17 * crest);
		c *= on;
	} else {
		vec3 lamp = min(pic.rgb, pic.aaa);
		float l = dot(lamp, v_mix);
		l = mix(l, max(l, off.b), min(v_open, 1.0));          // 다른 폭에 덮여 있던 데가 드러나면 제 빛을 받는다
		float cover = max(edge, inside);
		vec4 q = vec4(vec3(l * (edge + 0.42 * inside)), pic.a * cover);
		q.rgb *= mix(1.0, 0.50 + 0.50 * v_lie.y, v_lie.x) * (v_kind < 3.5 && v_at.y > 1.5 && v_at.y < 2.5 ? 0.72 : 1.0);      // 접힌 자리
		c = (v_kind > 3.5 && v_kind < 4.5 ? vec3(0.95, 0.97, 1.04) * q.r : cloth(q)) * (room * air + v_fx * 0.10);
		c += TONE * dot(off.rg * lit.yz * v_near, 0.10 + 0.90 * crest) * edge;
		c += TONE * dot(lit.yz * v_near, vec2(0.16)) * (0.25 + l) * inside * pic.a;
		c += soak.rgb * soak.a * v_lie.z * (0.06 * pic.a + 1.1 * l) * cover;
		float brink = 1.0 - clamp(v_face, 0.0, 1.0);
		c += TONE * ring * brink * brink * brink * (0.10 * pic.a + 1.6 * max(lamp.r, lamp.b)) * edge;
		c += vec3(1.0, 0.90, 1.0) * lit.w * (0.10 + 0.55 * l) * q.a;
		a = q.a * v_keep;
		c *= v_keep;
	}
	COLOR = vec4(c * COLOR.rgb, a) * COLOR.a * smoothstep(window.x, window.y, v_p.y) * smoothstep(window.w, window.z, v_p.y);
}
