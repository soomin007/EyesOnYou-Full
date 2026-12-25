shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 최종 보스가 첫째 장과 둘째 장에 뒤집어쓴 큰 두건(scripts/gfx/actors/BigHood.gd). 옛 VEIL 의 두건(old_veil.gdshader)과 같은 천이고, 꼭짓점을 여기서 돌리는 것도 같다.
// 다른 점은 둘이다. 천이 한 장이 아니라 여러 폭이라 폭마다 매달린 자리를 축으로 벌어지고 흘러내린다(pin, loose, slid).
// 또 보는 눈이 방의 눈(화면 앞 1300px)이라 방과 정비 팔과 같은 원근으로 보인다(seat).
//   VERTEX  = 머리의 한가운데에서 잰 자리(px)
//   CUSTOM0 = x 앞뒤 자리, y 바깥을 보는 쪽(올에서는 올이 가는 쪽), zw 양옆에 붙은 두 면이 보는 쪽. 방향은 수 하나에 접혀 있다(unfold)
//   CUSTOM1 = x 올의 반너비, y 매달린 자리에서 먼 정도(0~1), z 눈의 판에서 세로 자리, w 갈래 + 16 * 폭의 번호
//             갈래는 0 속의 어둠, 1 발판에 지는 그늘, 2 두 눈이 놓인 판, 3 천, 4 천을 얽은 케이블, 5 흘러내린 올, 7 천장으로 오르는 케이블이다
//             어둠에서는 UV.x 가, 눈의 판에서는 x 와 z 가 판 위의 자리이고 UV.x 가, 가장자리로 가며 옅어지는 몫이다
//   천장으로 오르는 케이블은 다르게 적는다: VERTEX.x 는 천에서 천장까지의 몫, CUSTOM0 은 꽂힌 자리와 거기서 뻗어 나온 쪽,
//             CUSTOM1 은 x 가운데에서 옆으로 벌린 거리, y 뻗어 나온 길이, z 천장에서 옆으로 비켜난 거리다
//   천에서는 CUSTOM1.z 가 1 이면 안감이다. 등을 돌린 면만 어둡게 그려, 돌아간 두건의 먼 쪽 틈으로 방이 비치지 않게 막는다.
//             2 이면 밑에 받친 천이다. 겉과 같은 그림을 조금 작고 어둡게 먼저 깔아, 주름과 주름 사이의 가는 틈이 접힌 그늘로 보이게 한다
//   어둠에서는 CUSTOM1.x 가 1 이면 고개를 돌려도 보는 쪽을 향해 있는 속기둥이다
//   그늘에서는 VERTEX 가 발판 위의 자리(x, 깊이)이고 UV.x 가 짙기다
//   COLOR   = 흰색으로 둔다. 노드와 부모의 modulate 가 여기로 온다

#include "res://assets/shaders/old_veil_common.gdshaderinc"
#include "res://assets/shaders/old_veil_eye.gdshaderinc"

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
uniform vec4 flow = vec4(0.3, -1.0, 0.0, 1.0);           // 다발의 속에서 새는 빛, 다발을 타고 내려오는 빛의 자리와 세기, 속의 어둠과 눈이 남아 있는 정도
uniform vec3 air = vec3(1.0);                            // 천과 케이블에 곱하는 색. 무대 뒤에 있을 때는 어둡고 차갑다. 눈의 빛에는 곱하지 않는다
uniform vec3 pale = vec3(640.0, 150.0, 118.0);           // 배경에서 밝은 원판의 가운데(월드)와 반지름. 이 밖은 어두운 벽이다
uniform float rest = 0.0;                                // 발판에 얹힌 정도. 밑에 그늘이 진다
uniform float clock = 0.0;

varying vec2 v_p;                                        // 다 돌린 뒤의 자리(px)
varying vec2 v_w;
varying vec2 v_uv;
varying vec3 v_at;                                       // 눈의 판에서는 판 위의 자리와 옅어지는 몫, 다발에서는 x 가 천장까지의 몫이다
varying float v_face;                                    // 보는 쪽으로 향한 정도. 0 이 윤곽이다
varying float v_open;
varying vec3 v_fx;
varying flat float v_kind;
varying flat float v_keep;
varying flat vec3 v_mix;                                 // 세 빛을 섞는 몫
varying vec2 v_near;                                     // 두 눈에 가까운 정도. 눈의 빛은 가까운 천에만 번진다. 테두리를 다 물들이면 커다란 눈알로 보인다
varying vec2 v_lie;                                      // 발판에 누운 자락인가와, 구겨져 접힌 자리의 그늘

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
	return vec3(body, body * smoothstep(0.0, -0.60 * min(r.x, r.y), d), (0.42 * exp(-far / 3.6) + 0.26 * exp(-far / 14.0)) * l.z * open);
}

void vertex() {
	v_kind = mod(CUSTOM1.w, 16.0);
	int id = int(CUSTOM1.w * 0.0625 + 0.001);
	v_uv = UV;
	v_face = 1.0;
	v_open = 0.0;
	v_keep = 1.0;
	v_near = vec2(0.0);
	v_lie = vec2(0.0);
	vec3 n = vec3(0.0, 0.0, 1.0);
	vec2 a = pose.xy;
	if (v_kind > 6.5) {
		float t = VERTEX.x;
		vec3 r = loose[id].xyz, from = pin[id] + spun(CUSTOM0.xyz - pin[id], r) + slid[id].xyz, out_ = spun(unfold(CUSTOM0.w), r);
		from = rolled(turned(from, a));
		out_ = rolled(turned(out_, a));
		vec3 q = rope(t, from, out_, CUSTOM1.y, CUSTOM1.z);
		vec2 at = on_glass(q), way = on_glass(rope(t + 0.02, from, out_, CUSTOM1.y, CUSTOM1.z)) - at;
		way = normalize(way + vec2(0.0, -0.0001));
		at += vec2(-way.y, way.x) * CUSTOM1.x * FAR / (seat.z - q.z);
		v_at = vec3(t, sign(CUSTOM1.x), 0.0);
		v_keep = 1.0 - step(1.5, slid[id].w);              // 폭이 떨어져 나가면 거기 꽂힌 케이블도 끊긴다
		VERTEX = at;
	} else if (v_kind > 0.5 && v_kind < 1.5) {
		v_at = vec3(0.0);
		VERTEX = on_glass(vec3(VERTEX.x, lying.x, VERTEX.y));
	} else {
		vec3 p = vec3(VERTEX, CUSTOM0.x), way = unfold(CUSTOM0.y), near = unfold(CUSTOM0.z), past = unfold(CUSTOM0.w);
		v_at = vec3(CUSTOM1.x, CUSTOM1.z, UV.x);
		vec3 big = normalize(vec3(p.x, 0.0, p.z * 1.18));    // 주름을 뺀 두건의 겉이 보는 쪽
		if (v_kind > 2.5) {
			vec4 l = loose[id], s = slid[id];
			vec3 r = l.xyz * mix(0.25 + 0.75 * CUSTOM1.y, 1.0, step(1.5, s.w));      // 매달린 데서 멀수록 더 벌어져 천이 휜다. 떨어져 나가면 통째로 돈다
			p = pin[id] + spun(p - pin[id], r) + s.xyz;
			way = spun(way, r);
			near = spun(near, r);
			past = spun(past, r);
			big = spun(big, r);
			v_open = min(s.w, 1.0);
			v_keep = l.w;
			vec2 d0 = p.xy - at0.xy, d1 = p.xy - at1.xy;
			v_near = vec2(exp(-dot(d0, d0) / 1900.0), exp(-dot(d1, d1) / 1900.0));
		}
		a *= 1.0 - 0.40 * smoothstep(60.0, 170.0, p.y);      // 목 아래의 자락은 덜 따라 돌아, 돌릴수록 주름이 비스듬히 꼬인다
		vec3 q = rolled(turned(p, a)) * (1.0 + pose.w);
		n = rolled(turned(way, a));
		if (v_kind < 0.5) q = rolled(turned(p, a * (1.0 - CUSTOM1.x))) * (1.0 + pose.w);
		q.xy += smoothstep(86.0, 170.0, p.y) * vec2(2.2 * sin(clock * 0.9 + p.x * 0.03), 0.0);
		q.y = mix(q.y, lying.x, lying.y * step(-900.0, -lying.x));
		float over = max(q.y - lying.x, 0.0);                // 발판에 닿은 자락은 둘레로 퍼져 눕고, 겹겹이 구겨진다
		if (over > 0.0) {
			float fold = 0.5 + 0.5 * sin(over * 0.17 + p.x * 0.045 + p.z * 0.06);
			q.xz += normalize(q.xz + vec2(0.001, 0.0)) * 50.0 * (1.0 - exp(-over / 62.0));
			float far = abs(q.x) - lying.z + 34.0;           // 발판의 끝에서는 더 나가지 않고 겹쳐 쌓인다
			if (far > 0.0) q.x -= sign(q.x) * (far - 32.0 * (1.0 - exp(-far / 32.0)));
			q.y = lying.x - (1.0 + 4.0 * fold) * smoothstep(0.0, 14.0, over);
			v_lie = vec2(smoothstep(0.0, 9.0, over), fold);
		}
		if (v_kind > 4.5) {                                  // 올은 언제나 보는 쪽으로 넓적하다
			q.xy += normalize(vec2(-n.y, n.x) + vec2(0.0001, 0.0)) * CUSTOM1.x;
			n = vec3(0.0, 0.0, 1.0);
		} else if (v_kind > 0.5 && (v_kind < 1.5 || v_kind > 2.5)) {
			vec3 see = normalize(vec3(-seat.xy, seat.z) - q);
			if (v_kind < 3.5) q.xz -= normalize(q.xz + vec2(0.001, 0.0)) * 1.6 * step(0.5, v_at.y);      // 안감과 받친 천은 겉의 윤곽 밖으로 나오지 않는다
			near = rolled(turned(near, a));
			float a0 = dot(near, see), a1 = dot(rolled(turned(past, a)), see);
			v_face = a0 * a1 <= 0.0 ? 0.0 : (a0 > 0.0 ? min(a0, a1) : max(a0, a1));
			// 윤곽의 가까이에서만 주름마다 가린다. 앞쪽의 깊은 골까지 가리면 그 틈으로 뒤가 점점이 비친다
			float wide = dot(rolled(turned(big, a)), see);
			if (v_kind < 3.5) v_face = mix(v_face, wide, smoothstep(0.20, 0.42, abs(wide)));
			// 누운 자락은 위를 보고 있어 보인다. 머리의 뒤로 돌아간 것은 몸에 가려 있어야 하므로 그대로 둔다
			v_face = mix(v_face, 0.5, v_lie.x * smoothstep(-0.12, 0.16, near.z));
			if (v_kind < 3.5 && v_at.y > 1.5) v_face = wide + 0.12;
		}
		VERTEX = on_glass(q);
	}
	v_p = VERTEX;
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_fx = fx_light(v_w, normalize(vec3(n.xy, max(n.z, 0.0) + 0.15)), 0.3);
	float side = clamp(a.x / 0.698, -1.0, 1.0);
	v_mix = vec3(max(-side, 0.0), 1.0 - abs(side), max(side, 0.0));
}

void fragment() {
	float edge = clamp(v_face / max(fwidth(v_face), 0.0001), 0.0, 1.0);      // 윤곽을 한 화소에 걸쳐 고르게 스러뜨린다
	float inside = v_open * clamp(-v_face / max(fwidth(v_face), 0.0001), 0.0, 1.0);      // 벌어진 폭은 안쪽도 보인다
	vec4 pic = texture(sheet, v_uv);
	vec3 off = texture(sheet, v_uv * 0.5 + dim).rgb;
	float room = lit.x * (1.0 - 0.82 * lights_out);
	vec3 c;
	float a;
	if (v_kind < 0.5) {                                   // 속의 어둠
		a = clamp(v_uv.x / max(fwidth(v_uv.x), 0.0001), 0.0, 1.0) * flow.w;
		c = vec3(0.010, 0.008, 0.017) * a;
	} else if (v_kind < 1.5) {                            // 발판에 지는 그늘
		a = v_uv.x * v_uv.x * rest;
		c = vec3(0.0);
	} else if (v_kind > 1.5 && v_kind < 2.5) {            // 두 눈. 속의 어둠 위에 빛만 얹는다
		float px = max(length(vec2(dFdx(v_at.x), dFdy(v_at.x))), 0.02);
		vec3 a0 = burning(v_at.xy, at0, lid0, px), a1 = burning(v_at.xy, at1, lid1, px);
		float body = max(a0.x, a1.x), core = max(a0.y, a1.y), glow = a0.z + a1.z;
		c = (TONE * (body * 1.12 + glow * 0.75 * (1.0 - body)) + core * vec3(0.34, 0.52, 0.02)) * v_at.z * flow.w;
		a = body * v_at.z * flow.w;
	} else if (v_kind > 6.5) {                            // 다발. 케이블 사이로 보랏빛이 샌다
		vec3 three = min(pic.rgb, pic.aaa);
		float fade = smoothstep(1.0, 0.80, v_at.x), l = dot(three, v_mix);
		float dark = smoothstep(pale.z - 8.0, pale.z + 14.0, distance(v_w, pale.xy));      // 어두운 벽 앞에 놓인 토막은 가장자리의 빛을 돋운다
		l += dark * (1.5 * max(l - 0.09, 0.0) + 0.035 * pic.a);
		c = vec3(0.94, 0.97, 1.06) * l * (room * air + v_fx * 0.10);
		float hot = flow.x + flow.z * exp(-pow((v_at.x - flow.y) / 0.13, 2.0));
		c += TONE * off.r * hot;
		a = pic.a * v_keep;
		c *= mix(0.45, 1.0, fade) * v_keep;               // 천장으로 갈수록 방의 그늘에 잠긴다
	} else if (v_kind < 3.5 && v_at.y > 0.5 && v_at.y < 1.5) {      // 안감
		a = pic.a * clamp(-v_face / max(fwidth(v_face), 0.0001), 0.0, 1.0) * v_keep * (1.0 - v_lie.x);
		c = vec3(0.026, 0.021, 0.038) * a * air;
	} else {
		vec3 lamp = min(pic.rgb, pic.aaa);
		float l = dot(lamp, v_mix);
		l = mix(l, max(l, off.b), v_open);                    // 다른 폭에 덮여 있던 데가 드러나면 제 빛을 받는다
		float cover = max(edge, inside);
		vec4 q = vec4(vec3(l * edge + pic.a * 0.10 * inside), pic.a * cover);
		q.rgb *= mix(1.0, 0.50 + 0.50 * v_lie.y, v_lie.x) * (v_kind < 3.5 && v_at.y > 1.5 ? 0.72 : 1.0);      // 접힌 자리
		c = (v_kind > 3.5 && v_kind < 4.5 ? vec3(0.95, 0.97, 1.04) * q.r : cloth(q)) * (room * air + v_fx * 0.10);
		// 눈의 빛은 둘레보다 도드라진 주름과 솔기에만 걸린다. 고르게 두르면 어둠이 파인 자리가 아니라 볼록한 유리공으로 보인다
		vec2 mean = texture(sheet, v_uv * 0.5 + dim, 3.4).rg;
		vec2 crest = smoothstep(vec2(0.92), vec2(1.45), off.rg / max(mean, vec2(0.012)));
		c += TONE * dot(off.rg * lit.yz * v_near, 0.10 + 0.90 * crest) * edge;
		c += vec3(1.0, 0.90, 1.0) * lit.w * (0.10 + 0.55 * l) * q.a;
		a = q.a * v_keep;
		c *= v_keep;
	}
	COLOR = vec4(c * COLOR.rgb, a) * COLOR.a;
}
