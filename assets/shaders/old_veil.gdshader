shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 버려진 옛 VEIL 의 두건(scripts/gfx/OldVeil.gd). 최종 보스의 머리와 대화의 얼굴이 함께 쓴다.
// 천은 3D 로 구운 그림이고, 속의 어둠과 두 눈과 얼굴 가장자리의 고리는 여기서 그린다.
//   VERTEX  = 구울 때의 자리(px). 머리의 한가운데가 0 이고 머리의 반지름이 60 이다
//   CUSTOM0 = x 앞뒤 자리(px), y 늘어져 흔들리는 몫
// 그림 한 줄이 옷 한 벌이다. 왼쪽 3분의 2 가 천(투명도를 곱한 밝기), 오른쪽 위가 타는 눈이 천에 던지는 빛, 오른쪽 아래가 고리의 빛이다.

#include "res://assets/shaders/old_veil_common.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec4 box = vec4(-90.0, -117.0, 180.0, 210.0);     // 그림이 놓이는 자리(px)
uniform vec2 row = vec2(0.0, 1.0);                       // 지금 입은 벌이 놓인 줄. 시작과 높이
uniform vec4 pose = vec4(0.0);                           // 고개를 옆으로, 위로 돌린 각, 갸웃한 각, 부푼 정도
uniform vec2 pull = vec2(0.0);                           // 자락이 늦게 따라오는 거리
uniform vec4 at0 = vec4(-19.5, 2.0, 8.2, 15.5);          // 타는 눈: 가운데, 반너비, 반높이
uniform vec4 at1 = vec4(20.0, 6.0, 7.6, 11.0);           // 꺼져 가는 눈
uniform vec4 lid0 = vec4(0.10, 0.12, 1.0, 1.0);          // 위 눈꺼풀이 내려온 몫, 그 기울기, 밝기, 일렁이는 정도
uniform vec4 lid1 = vec4(0.58, -0.10, 0.35, -4.5);       // 일렁임이 음수면 그만큼(px) 흐릿하다
uniform vec4 lit = vec4(1.0, 1.0, 0.0, 0.0);             // 천에 닿는 방의 빛, 눈이 천에 던지는 빛, 고리, 그림일 뿐인 정도
uniform float alone = 0.0;                               // 1 이면 대화의 얼굴이다. 방의 불과 빛이 닿지 않고, 고리의 자리에는 뒤에서 오는 빛이 담겨 있다
uniform float hoop = 0.0;                                // 1 이면 방의 그림이 없어 대화의 얼굴을 빌려 입은 보스다. 고리를 여기서 그린다
uniform float brow = -1000.0;                            // 이보다 위는 그리지 않는다. 작은 칸에서 타래를 덜어 낸다
uniform vec3 how = vec3(0.0, 1.0, 0.0);                  // 가로로 찢긴 정도, 남아 있는 정도, 시계

varying vec2 v_p;
varying vec2 v_w;
varying vec3 v_fx;

float hash(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }

float soft_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i.x + i.y * 57.0), b = hash(i.x + 1.0 + i.y * 57.0), c = hash(i.x + (i.y + 1.0) * 57.0), d = hash(i.x + 1.0 + (i.y + 1.0) * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	vec2 p = VERTEX;
	v_p = p;
	float z = CUSTOM0.x, low = CUSTOM0.y;
	p.x = p.x * cos(pose.x) + (z - FORE) * sin(pose.x);      // 얼굴의 한가운데를 축으로 돈다. 맞는 자리가 옆으로 달아나지 않는다
	p.y += (z - FORE) * sin(pose.y);
	p *= 1.0 + pose.w;
	p += low * (pull + vec2(1.4 * sin(how.z * 0.83 + VERTEX.x * 0.045), 0.0));
	float c = cos(pose.z), s = sin(pose.z);
	p = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	VERTEX = p;
	v_w = (MODEL_MATRIX * vec4(p, 0.0, 1.0)).xy;
	v_fx = fx_light(v_w, vec3(0.0, 0.0, 1.0), 0.3) * (1.0 - alone);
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
	vec2 p = v_p;
	float px = max(length(vec2(dFdx(v_p.x), dFdy(v_p.x))), 0.02);
	p.x += how.x * 28.0 * (hash(floor(v_w.y / 6.0) + floor(how.z * 7.0) * 17.0) - 0.5);
	vec2 uv = (p - box.xy) / box.zw;
	float edge = smoothstep(0.0, 0.03, min(uv.x, 1.0 - uv.x)) * smoothstep(brow, brow + 14.0, p.y);      // 줄여 그릴 때 옆 칸이 스며드는 것을 막는다
	uv = clamp(uv, vec2(0.003), vec2(0.997));
	vec4 l = texture(sheet, vec2(uv.x * 0.6666667, row.x + uv.y * row.y)) * smoothstep(box.y + box.w, box.y + box.w - 14.0, p.y) * edge;      // 아래 끝은 넓은 천으로 스며든다
	l.rgb = min(l.rgb, l.aaa);                            // 엔진이 다시 압축하면 투명한 데에 엉뚱한 색이 남는다. 투명도를 곱한 밝기는 투명도를 넘을 수 없다
	float by_eye = texture(sheet, vec2(0.6666667 + uv.x * 0.3333333, row.x + uv.y * 0.5 * row.y)).r;
	float by_ring = texture(sheet, vec2(0.6666667 + uv.x * 0.3333333, row.x + (0.5 + uv.y * 0.5) * row.y)).r;

	// 속은 어둡고, 타는 눈의 빛만 차 있다
	float v = clamp((1.0 - length((p - vec2(0.0, -6.0)) / vec2(60.0, 62.4))) * 30.0, 0.0, 1.0);
	vec3 a0 = eye(p, at0, lid0, px), a1 = eye(p, at1, lid1, px);
	float body = max(a0.x, a1.x), core = max(a0.y, a1.y), glow = a0.z + a1.z;
	vec3 c = vec3(0.016, 0.012, 0.026) + TONE * (body * 1.12 + glow * (1.0 - body)) + core * vec3(0.34, 0.52, 0.02);
	c *= v;
	float a = v;

	// 천
	float room = lit.x * (1.0 - 0.82 * lights_out * (1.0 - alone));
	c = c * (1.0 - l.a) + cloth(l) * (vec3(room) + v_fx * 0.10);
	a += l.a * (1.0 - a);
	c += TONE * by_eye * lit.y * 0.72 * edge + mix(TONE, vec3(1.0, 0.88, 1.0), 0.25) * l.r * swept(v_w);
	// 맞는 때에는 얼굴의 단이 고리로 켜진다. 멀리서도 보이도록 둘레에 넓게 번진다
	float halo = textureLod(sheet, vec2(0.6666667 + uv.x * 0.3333333, row.x + (0.5 + uv.y * 0.5) * row.y), 3.2).r;
	if (hoop > 0.5) {
		float off = (length((p - vec2(-1.0, -3.0)) / vec2(48.0, 45.0)) - 1.0) * 46.0;
		by_ring = exp(-off * off / 7.0);
		halo = 0.5 * exp(-abs(off) / 7.0);
	}
	c += (mix(TONE, vec3(1.0, 0.88, 1.0), smoothstep(0.25, 0.70, by_ring)) * by_ring * 1.5 + TONE * halo * 0.55) * lit.z * edge;

	// 그려 낸 그림일 때는 가로줄로 성기고 뒤가 비친다. 실물이 되면 메워진다
	vec2 w = weave(v_w.y, lit.w, px);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * vec3(0.95, 0.72, 1.45), lit.w * 0.45) * w.x;
	a *= w.y;

	COLOR = vec4(c * COLOR.rgb, a) * (how.y * COLOR.a * over_decks(v_w));
}
