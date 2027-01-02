shader_type canvas_item;
render_mode blend_premul_alpha;

// 3D 로 구운 인물(scripts/gfx/BakedPainter.gd 가 만든 메시, scripts/gfx/ActorRig.gd 가 움직인다).
// 그림에는 바탕색과 굴곡과 재질만 있고 빛은 없다. 빛은 여기서 방마다 다르게 비춘다. 부품이 돌면 굴곡의 방향도 함께 돌아가므로
// 팔이 돌든 인물이 돌아서든 빛은 늘 방의 같은 쪽에서 온다. 인물 하나가 그리기 호출 하나인 것은 actor.gdshader 와 같다.
//
// 구운 부품의 꼭짓점(CUSTOM1.w 가 100 이상)
//   VERTEX  = 관절을 원점으로 한 자리(게임 픽셀). 위 마디는 -굽힘/2, 아래 마디는 +굽힘/2 만큼 돌아가 있다
//   UV      = 첫 장의 그림 자리
//   CUSTOM0 = x 뼈 두 개와 장수(아래 vertex 참고), y 아래 마디를 따르는 정도, z 위 마디의 길이, w 앞뒤 깊이(보는 쪽이 양수)
//   CUSTOM1 = x 첫 장의 굽힘, y 장마다 늘어나는 굽힘(100 을 더했으면 관절이 아니라 가슴이 돈 각도로 장을 고르고, 200 을 더했으면
//             두 뼈가 벌어진 각도로 장만 고르고 그림은 첫 뼈에 그대로 붙인다), z 한 장의 크기(점), w 종류: 100 몸, 110 테두리와 빛무리, 120 밑에 깔리는 그늘
//             몸의 종류는 101~109 까지 있고 1 이 늘 때마다 바탕색이 5%씩 어두워진다
//             소수 첫째 자리(1~4)는 부품에서 스스로 빛나는 자리가 따를 빛 채널이다. 0 이면 늘 켜져 있다(기계만 쓴다)
// 나머지 꼭짓점(정예 계급장, 황금 빛무리, 눈과 분사구의 번지는 빛)은 actor.gdshader 와 같은 뜻이다.
//
// 그림: tex_a = rgb 바탕색, a 윤곽까지의 거리 / tex_b = rg 법선, b 광택과 빛, a 구석 그늘 (tools/bake/actors.py)

#include "res://assets/shaders/fx_light.gdshaderinc"

uniform sampler2D tex_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_b : filter_linear_mipmap, repeat_disable;
uniform vec4 bones[28];
uniform vec2 sheet = vec2(1024.0);                  // 자리표를 적을 때의 그림 크기(BakedParts.SIZE)
uniform vec4 root = vec4(1.0, 1.0, 0.0, 0.0);
uniform vec4 chan = vec4(1.0);
uniform float aa = 0.5;
uniform float edge = 0.15;                         // 테두리 두께
uniform float halo = 1.1;                          // 테두리 바깥으로 번지는 폭
uniform vec4 edge_col : source_color = vec4(0.01, 0.015, 0.03, 0.42);
uniform float edge_glow = 0.0;
uniform vec4 veil = vec4(0.0);                      // VEIL 이 적의 몸 둘레에 긋는 윤곽의 색. a 가 0 이면 그리지 않는다
uniform vec4 veil_how = vec4(1.0, 0.0, 1.5, 0.0);   // x 머리부터 그어 내려온 만큼(0~1), y 신호가 무너진 정도(0~1), z 선의 굵기(게임 픽셀)
uniform vec4 rim_col : source_color = vec4(0.66, 0.82, 1.0, 0.55);   // 정예는 가장자리 빛이 보라가 된다(a 가 0.6 을 넘으면 정예)
uniform vec4 lamp_tint = vec4(0.0);
uniform float gild = 0.0;
uniform vec4 solid = vec4(0.0);
uniform float burnt = 0.0;                         // 불덩이에 휩싸여 쓰러진 몸이 그을린 정도(0~1)
uniform float fade = 1.0;
uniform float flash_gain = 1.0;
uniform vec2 slot = vec2(-1000000.0, 1000000.0);   // 벽의 구멍으로 보이는 가로의 자리(월드). 그 밖은 벽에 가린다
uniform vec4 fence[4];                              // 몸 앞에 있는 막대 넷의 두 끝(월드). 방의 그림에 구워진 난간이다(AgentAway)
uniform vec4 fence_r = vec4(1.0);                   // 막대의 굵기
uniform float fenced = 0.0;                         // 그 뒤에 들어선 정도(0~1)
uniform float glitch = 0.0;
uniform float weave = 0.0;
uniform float tall = 56.0;
uniform float turn = 0.0;                          // 가슴이 돈 각도. 돌아간 몸통을 여러 장 구운 부품이 이것으로 장을 고른다
global uniform float lights_out;                    // 방의 불이 꺼진 정도(0~1). VEIL 의 윤곽과 몸에 달린 등은 그대로 남는다
uniform float night_lit = 0.0;                     // 불이 꺼졌을 때의 밝기. 요원만 0 보다 크다(StageDark)
uniform vec4 dye_cloth = vec4(0.0);                // 밝은 천에 곱하는 색. a 는 그 정도(0~1). 난이도에 따라 요원의 옷이 달라진다(AgentRig.dress)
uniform vec4 dye_vest = vec4(0.0);                 // 조끼와 무릎 보호대의 색. a 는 그 정도
uniform float dye_steel = 0.0;                     // 조끼와 보호대가 쇠처럼 되비치는 정도
uniform float dye_gold = 0.0;                      // 온몸을 금으로 입히는 정도. 조끼와 보호대는 닦은 금이고, 천은 그보다 덜 반짝이는 금이라 몸의 생김새가 남는다
uniform float dye_rim = 0.0;                       // 윤곽에 걸리는 빛을 천의 밝기와 관계없이 더하는 정도. 검은 천은 빛을 거의 되비치지 않아서 이것이 없으면 어두운 방에서 몸이 배경에 묻힌다
uniform float dye_not = 13.0;                      // 물들이지 않는 뼈. 총이 달린 뼈이다(옆모습은 13, 등을 돌린 그림은 3)
uniform float calm = 1.0;                          // 큰 불빛에 눈이 부신 정도에 곱하는 값. 제 몸에서 방전이 튀는 기계는 작게 준다. 그대로 두면 불꽃이 튈 때마다 온몸이 꺼졌다 켜진다

// 방의 빛. 값이 없으면 왼쪽 위에서 오는 흰 빛 하나와 푸른 그늘이다(scripts/gfx/RoomLight.gd).
uniform vec3 sun_dir = vec3(-0.560, -0.745, 0.362);   // 빛이 오는 쪽. x 오른쪽, y 아래, z 보는 쪽
uniform vec3 sun_col = vec3(1.36, 1.30, 1.18);
uniform vec3 sky_col = vec3(0.185, 0.225, 0.31);   // 위에서 스며드는 빛
uniform vec3 floor_col = vec3(0.070, 0.075, 0.095);   // 바닥에서 되비치는 빛
uniform vec3 fill_col = vec3(0.082, 0.094, 0.118);   // 주된 빛이 가려진 곳에 스며드는 채움빛
uniform vec3 back_dir = vec3(0.72, -0.44, -0.54);  // 등 뒤에서 와서 윤곽에 걸리는 빛
uniform vec3 back_col = vec3(0.85, 1.10, 1.50);

// 몸에 달린 등(가슴 장치, 바이저). 제 둘레의 팔과 총과 턱을 물들인다.
uniform vec4 worn_p[2];                            // x 뼈, yz 자리, w 깊이
uniform vec4 worn_c[2];                            // rgb 빛, a 닿는 거리

// 서로 드리우는 그늘. 팔과 총과 머리와 허벅지를 둥근 막대로 보고 그 뒤에 있는 부품에 그늘을 떨군다.
uniform vec4 bars[8];                              // x 뼈, yz 막대의 두 끝(뼈의 y 축 위. 뼈 번호에 100 을 더하면 x 축), w 굵기
uniform vec4 bar_z[2];                             // 막대마다 깊이 하나씩

const float REACH = 4.0;

varying vec4 v_col;
varying vec4 v_mat;                                // xy 옛 방식 법선(구운 부품은 부품 위의 자리), z 빛나는 정도, w 종류
varying vec4 v_mod;
// 꼭짓점에서 화소로 넘기는 값은 넷씩 묶는다. 오래된 그래픽 칩은 15줄까지만 넘길 수 있고 엔진이 그중 9줄을 쓴다(tools/shader_rows.py)
varying vec4 v_pd;
#define v_p v_pd.xyz                               // xy 인물 기준 자리, z 깊이
#define v_day v_pd.w                               // 큰 불빛에 눈이 부신 정도
varying vec4 v_uw;
#define v_uv v_uw.xy
#define v_w v_uw.zw
varying vec4 v_turn;                               // 그림의 x 축과 y 축이 화면에서 향하는 쪽

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

vec2 spin(vec2 r, vec2 v) {
	return vec2(r.x * v.x - r.y * v.y, r.y * v.x + r.x * v.y);
}

// 몸 한가운데에 닿는 큰 불빛의 세기(0~1). 눈이 밝은 빛에 적응하듯 다른 빛을 그만큼 가라앉히는 데 쓴다.
// 폭발이 벽을 환하게 밝히면 몸은 불을 보는 쪽만 뜨겁고 나머지는 어두운 덩어리가 되어 벽에서 떨어져 나온다.
// 총구 불꽃은 빛이 닿는 거리가 짧아 거의 치지 않는다. 치면 쏠 때마다 몸이 깜박인다.
float glare(vec4 p, vec3 col, vec2 at) {
	vec2 d = p.xy - at;
	float r2 = dot(d, d) / max(p.z * p.z, 1.0);
	return r2 >= 1.0 ? 0.0 : max(col.r, max(col.g, col.b)) * (1.0 - r2) * (1.0 - r2) * smoothstep(160.0, 330.0, p.z);
}

float dazzle(vec2 at) {
	if (fxl_p0.z < 1.0) return 0.0;
	return smoothstep(0.35, 2.2, glare(fxl_p0, fxl_c0.rgb, at) + glare(fxl_p1, fxl_c1.rgb, at) + glare(fxl_p2, fxl_c2.rgb, at));
}

void vertex() {
	vec2 p;
	vec2 q = vec2(1.0, 0.0);
	v_uv = UV;
	v_col = CUSTOM0;
	v_mat = CUSTOM1;
	float z = 0.0;
	if (CUSTOM1.w > 99.5) {
		int code = int(CUSTOM0.x + 0.5);
		vec4 a = bones[code & 31];
		vec4 b = bones[(code >> 5) & 31];
		int count = (code >> 10) & 31;
		int cols = code >> 15;
		float s = length(a.xy);
		float t = length(b.xy);
		vec2 ra = a.xy / max(s, 0.0001);
		vec2 rb = b.xy / max(t, 0.0001);
		float pick = step(150.0, CUSTOM1.y);
		float spun = step(50.0, CUSTOM1.y) - pick;
		float each = CUSTOM1.y - 100.0 * spun - 200.0 * pick;
		float bent = mix(atan(ra.x * rb.y - ra.y * rb.x, dot(ra, rb)), turn, spun);
		float k = count > 1 ? clamp(floor((bent - CUSTOM1.x) / each + 0.5), 0.0, float(count - 1)) : 0.0;
		float at = (CUSTOM1.x + each * k) * 0.5 * (1.0 - spun) * (1.0 - pick);
		vec2 h = vec2(cos(at), sin(at));
		q = mix(spin(ra, h), spin(rb, vec2(h.x, -h.y)), CUSTOM0.y);
		q /= max(length(q), 0.0001);
		p = a.zw + spin(a.xy, vec2(0.0, CUSTOM0.z)) + spin(q, VERTEX) * s * step(0.001, t);
		float ch = floor(CUSTOM1.z / 4096.0);
		float cw = CUSTOM1.z - ch * 4096.0;
		int ik = int(k + 0.5);
		v_uv += vec2(float(ik % cols) * cw, float(ik / cols) * ch) / sheet;      // 폰에는 반으로 줄인 그림이 오므로 textureSize 로 나누지 않는다
		z = CUSTOM0.w;
		v_mat.xy = VERTEX;
		if (CUSTOM1.w > 129.5) {
			// 신호가 무너지면 윤곽이 몸에서 옆으로 밀린다
			p.x += (hash1(floor(TIME * 9.0)) - 0.5) * 15.0 * veil_how.y;
			p *= step(0.002, veil.a);
		} else if (CUSTOM1.w > 119.5) {
			// 앞 부품이 떨구는 그늘은 빛이 오는 반대쪽으로 밀린다. 고르게 두르면 오려 붙인 종이처럼 보인다.
			p += vec2(-sun_dir.x * sign(MODEL_MATRIX[0].x * root.x), -sun_dir.y) * 1.25;
		}
	} else {
		float far = step(99.5, UV.x);
		vec4 b = bones[int(UV.x - far * 100.0 + 0.5)];
		vec2 n = CUSTOM1.xy;
		p = spin(b.xy, VERTEX) + b.zw;
		n = spin(b.xy, n) / max(length(b.xy), 0.0001);
		float soft = UV.y * (far > 0.5 && UV.y > 0.0 ? halo : aa);
		p += n * (far * edge + soft) * step(0.001, length(b.xy));
	}
	v_p = vec3(p, z);
	if (glitch > 0.0) {
		float row = floor(p.y / 5.0);
		float beat = floor(TIME * 14.0);
		p.x += (hash1(row + beat * 7.0) - 0.5) * 16.0 * glitch * step(0.5, hash1(row * 3.1 + beat));
	}
	VERTEX = p * root.xy + root.zw;
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vec2 ax = (MODEL_MATRIX * vec4(q, 0.0, 0.0)).xy;
	vec2 ay = (MODEL_MATRIX * vec4(-q.y, q.x, 0.0, 0.0)).xy;
	v_turn = vec4(ax / max(length(ax), 0.0001), ay / max(length(ay), 0.0001));
	v_mod = COLOR;
	v_day = dazzle((MODEL_MATRIX * vec4(0.0, -tall * 0.5, 0.0, 1.0)).xy);
	v_day *= calm;
}

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

vec3 squeeze(vec3 c) {
	return c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14);
}

vec3 to_screen(vec3 c) {
	// 밝은 쪽을 부드럽게 눌러 흰 옷도 하얗게 날아가지 않는다. 성분마다 누르면 주황 불빛이 흰색으로 바래므로
	// 가장 밝은 성분만 누르고 색의 비율을 지킨 값을 섞는다.
	c = max(vec3(0.0), c);
	float m = max(max(c.r, c.g), max(c.b, 0.0001));
	c = mix(squeeze(c), c / m * squeeze(vec3(m)).r, 0.48);
	return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
}

// 이 자리가 앞에 있는 팔다리에 가려진 정도. x 주된 빛, y 둘레의 빛
vec2 shaded(vec3 at, vec2 lean) {
	vec2 open = vec2(1.0);
	for (int i = 0; i < 8; i++) {
		vec4 b = bars[i];
		if (b.w <= 0.0) break;
		float dz = bar_z[i / 4][i % 4] - at.z;
		if (dz < 1.0) continue;
		float across = step(99.5, b.x);
		vec4 m = bones[int(b.x - across * 100.0 + 0.5)];
		vec2 axis = vec2(across, 1.0 - across);
		vec2 a = m.zw + spin(m.xy, axis * b.y);
		vec2 e = spin(m.xy, axis * (b.z - b.y));
		vec2 d0 = at.xy - a;
		float len = max(dot(e, e), 0.0001);
		float k0 = clamp(dot(d0, e) / len, 0.0, 1.0);
		open.y *= 1.0 - 0.42 * smoothstep(b.w + dz * 0.55, b.w - dz * 0.35, length(d0 - e * k0));
		vec2 d1 = d0 + lean * dz;
		float k1 = clamp(dot(d1, e) / len, 0.0, 1.0);
		open.x *= 1.0 - 0.62 * smoothstep(b.w + 0.5 + dz * 0.22, b.w - 0.5 - dz * 0.22, length(d1 - e * k1));
	}
	return open;
}

// 반들거리는 면에 비치는 방. 머리 위의 긴 등 하나와 지평선이다.
vec3 mirror(vec3 r) {
	float up = -r.y;
	vec3 c = mix(floor_col, sky_col, smoothstep(-0.35, 0.45, up)) * 0.8;
	c += sun_col * 0.55 * smoothstep(0.62, 0.74, up) * smoothstep(0.98, 0.86, up);
	c += back_col * 0.30 * smoothstep(0.10, 0.02, abs(up - 0.06));
	return c;
}

// 폭발과 총구의 빛 하나. 벽은 앞에서 비추지만(fx_light) 인물은 불꽃과 나란히 서 있으므로 빛이 옆에서 비스듬히 든다.
// 그래야 불꽃을 보는 쪽만 달아오르고 반대쪽은 어둡게 남는다. 아주 센 빛은 눌러서 받는다. 그대로 받으면 정면까지 하얗게 차올라 벽과 같은 색이 된다.
//   skin 천과 칠이 되비치는 몫, gloss 반들거리는 면이 되비치는 몫(r 은 비친 쪽), brink 불꽃을 마주 보는 윤곽에 걸리는 몫(way 는 윤곽이 바깥을 향하는 쪽)
// 세 몫을 한 번에, 여섯 빛을 되풀이문으로 계산한다. 따로 풀어 쓰면 웹에서 처음 켤 때 셰이더를 컴파일하는 시간이 4분의 1쯤 길어진다.
vec3 burst(vec4 p, vec3 col, vec3 n, vec3 r, vec2 way, vec3 skin, vec3 gloss, vec3 brink) {
	vec2 d = p.xy - v_w;
	float far = length(d) + 0.001;
	float k = far / max(p.z, 1.0);
	if (k >= 1.0) return vec3(0.0);
	vec3 c = col * (1.0 - k * k) * (1.0 - k * k);
	c /= 1.0 + 0.34 * max(c.r, max(c.g, c.b));
	vec3 to = normalize(vec3(d, p.w * mix(0.12, 0.05, smoothstep(20.0, 120.0, far))));
	return c * (skin * max(dot(n, to) * 0.96 + 0.04, 0.0) + gloss * max(dot(r, to) * 3.57 - 2.57, 0.0) + brink * smoothstep(0.10, 0.75, dot(way, d / far)));
}

// 물든 몸의 색. 흰 번쩍임(맞은 순간)은 몸 전체를 한 색으로 덮고, 색이 있는 예고(겨누는 동안)는 몸의 밝고 어두움을 남긴다.
// 오래 보이는 색으로 몸을 메우면 구운 그림이 납작한 딱지로 바뀐다.
vec3 dyed(vec3 s, vec3 hue) {
	float body = dot(s, vec3(0.30, 0.59, 0.11));
	float full = clamp((1.0 - min(hue.r, min(hue.g, hue.b))) * 2.2, 0.0, 1.0);
	return hue * mix(1.0, mix(0.34, 1.30, smoothstep(0.02, 0.58, body)), full);
}

void fragment() {
	float kind = v_mat.w;
	float a = v_mod.a * fade;
	float peak = max(max(v_mod.r, v_mod.g), max(v_mod.b, 1.0));
	vec3 hue = v_mod.rgb / peak;
	float flash = clamp((peak - 1.0) * 1.15, 0.0, 0.82) * flash_gain;
	vec4 o;
	if (kind > 99.5) {
		vec4 ta = texture(tex_a, v_uv, -0.6);
		float d = (ta.a - 0.5) * 2.0 * REACH;                       // 윤곽까지의 거리(게임 픽셀). 안쪽이 양수
		float unit = max(length(vec2(dFdx(v_p.x), dFdx(v_p.y))), 0.02);   // 화면 한 점이 게임 픽셀로 얼마인가
		// 몸이 비쳐 보일 때(맞은 뒤의 깜박임)는 배경에 묻히기 쉽다. 그래서 몸은 조금 덜 비치게 하고 윤곽은 더 진하게 두른다.
		// 겹친 부품 사이의 그늘은 몸을 지나 비치면 시커매지므로 투명도를 한 번 더 곱한다. 쓰러져 사라지는 몸은 그대로 흐려진다.
		float ghost = (1.0 - smoothstep(0.5, 0.95, a)) * (1.0 - step(0.01, solid.a));
		a = mix(1.0 - pow(1.0 - a, 2.0), a, step(0.5, solid.a));
		if (kind > 129.5) {
			// VEIL 의 윤곽. 가는 선 하나와 그 바깥의 옅은 번짐이다. 융합 야투경이 열이 나는 것의 가장자리를 밝게 긋는 방식을 따랐다.
			float w = max(veil_how.z, 1.35 * unit) * (1.0 + 0.30 * lights_out);
			float line = smoothstep(-w - unit * 0.7, -w + unit * 0.3, d);
			float ring = max(line, (0.34 + 0.22 * lights_out) * pow(clamp(1.0 + d / 3.3, 0.0, 1.0), 1.6));
			float down = (1.12 - veil_how.x * 1.24) * tall;               // 이 높이보다 위까지 그었다
			float sweep = smoothstep(-2.5, 2.5, -v_p.y - down);
			float tip = (1.0 - step(0.999, veil_how.x)) * smoothstep(9.0, 0.0, abs(-v_p.y - down));
			// 무너지면 가로줄이 군데군데 빠진다
			float keep = step(veil_how.y * 0.72, hash1(floor(v_w.y / 3.0) * 1.7 + floor(TIME * 11.0) * 5.3));
			float ea = veil.a * v_mod.a * fade * (1.0 - solid.a) * ring * sweep * keep;
			o = vec4(mix(veil.rgb, vec3(1.0), 0.55 * tip) * ea, ea * 0.86);
		} else if (kind > 119.5) {
			a *= a * mix(0.42, 0.66, v_day) * smoothstep(-1.7, 0.5, d) * (1.0 - solid.a);
			o = vec4(0.0, 0.0, 0.0, a);
		} else if (kind > 109.5) {
			vec3 e = mix(edge_col.rgb, hue, flash * 0.35);
			float ea = mix(edge_col.a, max(edge_col.a, 0.80), max(v_day, ghost)) * a * smoothstep(-edge - halo, -edge, d + unit * 0.25);
			o = vec4(mix(e, solid.rgb, max(solid.a, 0.85 * burnt)) * ea, ea * (1.0 - 0.6 * edge_glow));
		} else {
			a *= clamp(d / unit + 0.5, 0.0, 1.0);
			vec4 tb = texture(tex_b, v_uv, -0.6);
			vec2 nt = tb.rg * 2.0 - 1.0;
			vec3 n = vec3(v_turn.xy * nt.x + v_turn.zw * nt.y, sqrt(max(0.0, 1.0 - dot(nt, nt))));
			n = normalize(n);
			float shine = min(tb.b / 0.90, 1.0);
			float own = smoothstep(0.922, 0.995, tb.b);
			float ao = tb.a;
			vec3 base = to_linear(ta.rgb) * (1.0 - 0.05 * floor(kind - 99.5));
			float metal = smoothstep(0.60, 0.70, shine) * (1.0 - smoothstep(0.88, 0.95, shine));
			float gilt = gild;
			float noble = 0.0;                                             // 요원이 입은 금. 황금색 적의 붉은 금보다 옅고, 밝은 데와 그늘의 차이가 크다
			float satin = 0.0;                                             // 그 가운데 천인 자리
			float worked = 0.0;                                            // 그 가운데 조끼와 무릎 보호대. 한 톤 어두워서 몸의 생김새가 보인다
			if (dye_cloth.a + dye_vest.a + dye_gold > 0.0) {
				// 요원의 그림은 흰 천, 회청색 조끼, 검은 장갑과 가리개의 밝기가 뚜렷이 갈린다. 밝기로 자리를 고르고 칠은 그대로 둔다.
				float l = dot(ta.rgb, vec3(0.30, 0.59, 0.11));
				float mine = (1.0 - own) * step(0.5, abs(float(int(v_col.x + 0.5) & 31) - dye_not));
				float cloth = smoothstep(0.50, 0.58, l) * mine;
				float vest = smoothstep(0.25, 0.31, l) * (1.0 - smoothstep(0.50, 0.58, l)) * mine;
				float hard = smoothstep(0.36, 0.44, shine);                                            // 어깨와 가슴의 단단한 보호대
				base = mix(base, base * dye_cloth.rgb, dye_cloth.a * cloth * (1.0 - hard * dye_steel));
				base = mix(base, dye_vest.rgb * (l * l / 0.16), dye_vest.a * vest);
				shine = mix(shine, 0.74, dye_steel * max(vest, cloth * hard));
				metal = mix(metal, 0.85, dye_steel * max(vest, cloth * hard));
				gilt = max(gilt, dye_gold * mine);
				noble = dye_gold * mine;
				satin = noble * cloth * (1.0 - hard);
				worked = noble * vest;
			}
			// 빛 채널을 따르는 등(종류의 소수 첫째 자리가 채널 1~4, MachinePainter.put). 꺼지면 식은 쇠나 유리처럼 어둡게 남고 켜질수록 달아오른다.
			int by = int(fract(kind + 0.05) * 10.0);
			if (by > 0) base *= mix(1.0, exp2(5.8 * clamp(chan[min(by, 4) - 1], 0.0, 1.0) - 5.8), own);
			// 화면 한 점 사이에 굴곡이 크게 바뀌면 반짝임을 무디게 한다. 그대로 두면 작은 쇠붙이가 움직일 때마다 점점이 깜박인다.
			shine *= 1.0 - 0.55 * smoothstep(0.20, 1.10, fwidth(nt.x) + fwidth(nt.y));
			if (gilt > 0.0) {
				// 황금 개체. 옷의 어두운 자리는 붉은 금, 밝은 자리는 노란 금이 된다.
				float l = dot(ta.rgb, vec3(0.34, 0.50, 0.16));
				base = mix(base, mix(mix(vec3(0.36, 0.12, 0.010), vec3(0.16, 0.075, 0.018), noble), mix(vec3(1.0, 0.56, 0.10), vec3(1.0, 0.61, 0.16), noble), smoothstep(0.02, 0.50, l)), gilt);
				base *= 1.0 - 0.46 * worked;
				shine = mix(shine, max(shine, mix(mix(0.70, 0.80, noble), 0.62, satin)), gilt * (1.0 - own));
				metal = mix(metal, mix(0.72, 0.85, noble), gilt * (1.0 - own));
			}

			if (burnt > 0.0) {
				// 탄 천은 검은 숯이 되고 그 둘레가 갈색으로 눌는다. 고르게 어두워지면 그늘에 든 몸으로 보이므로 얼룩지게 태운다. 등은 꺼진다.
				// 붉은 천은 색을 더 빼고 더 어둡게 한다. 숯 사이에 붉은 데가 남으면 다친 자리로, 밝은 데가 남으면 맨살로 보인다.
				vec2 q = v_mat.xy * 0.21 + fract(floor(v_col.x + 0.5) * 0.37) * 31.0;       // 부품마다 다른 얼룩. 수만까지 가는 값을 그대로 더하면 sin 의 정밀도가 무너져 얼룩이 사라진다
				vec2 f = q - floor(q);
				f *= f * (3.0 - 2.0 * f);
				float h = dot(floor(q), vec2(1.0, 57.0));
				h = mix(mix(hash1(h), hash1(h + 1.0), f.x), mix(hash1(h + 57.0), hash1(h + 58.0), f.x), f.y);
				float l = dot(base, vec3(0.21, 0.72, 0.07));
				float ruddy = clamp((base.r - max(base.g, base.b)) / max(base.r, 0.01), 0.0, 1.0);
				vec3 brown = mix(base, vec3(l), 0.35 + 0.58 * ruddy) * vec3(0.40, 0.31, 0.24) * (1.0 - 0.62 * ruddy) / (0.60 + 3.0 * l);
				base = mix(base, mix(brown, vec3(0.017, 0.015, 0.014), smoothstep(0.26, 0.58, h + 0.35 * (1.0 - ao))), burnt);
				shine *= 1.0 - 0.6 * burnt;
				own *= 1.0 - burnt;
			}

			vec2 lean = sun_dir.xy / max(sun_dir.z, 0.35) * 0.55;
			vec2 open = shaded(v_p, vec2(lean.x * sign(v_turn.x * v_turn.w - v_turn.y * v_turn.z), lean.y));
			float deep = clamp(-v_p.z / 7.0, 0.0, 1.0);                 // 먼 쪽 팔다리는 몸 그늘에 있다
			// 빛은 위에서 오므로 머리와 어깨가 가장 밝다. 발치를 많이 가라앉히면 실제 크기에서 다리가 바닥에 묻히므로 조금만 낮춘다.
			float high = smoothstep(0.02, 0.80, -v_p.y / tall);

			// 천은 빛이 옆으로 조금 돌아 들고, 단단한 면은 딱 끊긴다.
			float soft = mix(0.04, 0.0, smoothstep(0.1, 0.55, shine));
			float nl = clamp((dot(n, sun_dir) + soft) / (1.0 + soft), 0.0, 1.0);
			vec3 sun = sun_col * nl * open.x * mix(ao, 1.0, 0.45) * (1.0 - 0.30 * deep) * mix(0.92, 1.12, high);
			float up = 0.5 - 0.5 * n.y;
			vec3 amb = mix(floor_col, sky_col, up * up * (3.0 - 2.0 * up)) * mix(ao, 1.0, 0.10) * open.y * mix(0.90, 1.0, high) * (1.0 - 0.28 * deep);
			// 채움빛. 팔다리에 가려 주된 빛이 닿지 않는 곳도 옷의 색이 읽히게 한다. 맞은편이나 정면에서 비추면 주름의 그늘을 지워 납작해지므로
			// 주된 빛과 같은 쪽에서 비스듬히 든다. 정면을 보는 면이 받는 양은 각도와 관계없이 같다. 다리에 더 주고, 폭발 앞에서는 거의 끈다.
			vec3 side = normalize(vec3(sun_dir.x * 1.20, -0.50, 0.55));
			float front = max(dot(n, side) * 0.80 + 0.20, 0.0) / (side.z * 0.80 + 0.20);
			float fill = front * front * 1.15 * ao * ao * open.y * (1.0 - 0.10 * deep) * mix(1.70, 0.90, high) * (1.0 - 0.75 * v_day);
			// 붉은 천은 같은 빛을 받아도 흰 천보다 훨씬 어둡게 보인다. 색이 진한 옷일수록 채움빛을 더 준다.
			float lum = dot(base, vec3(0.21, 0.72, 0.07));
			float rich = smoothstep(0.20, 0.75, 1.0 - lum / max(max(base.r, base.g), max(base.b, 0.001))) * (1.0 - 0.9 * gilt);
			amb += fill_col * fill * (mix(1.15, 1.0, smoothstep(0.04, 0.35, lum)) + 3.8 * rich);

			vec3 body = base * (1.0 - 0.85 * metal) * (1.0 + 0.22 * rich);
			vec3 c = body * (sun + amb);

			// 천 끝의 보풀에 걸리는 빛. 무광인데도 가장자리가 보드랍게 뜬다.
			float graze = 1.0 - n.z;
			c += mix(body, vec3(0.55), dye_rim) * (sky_col + sun_col * 0.18 * open.x) * graze * graze * graze * 0.9 * ao * (1.0 - smoothstep(0.12, 0.4, shine));

			// 반짝임
			vec3 f0 = mix(vec3(0.035), base * 1.15 + 0.04, metal);
			vec3 fr = f0 + (1.0 - f0) * pow(graze, 5.0) * (0.25 + 0.75 * shine);
			vec3 half_ = normalize(sun_dir + vec3(0.0, 0.0, 1.0));
			float power = exp2(1.5 + 8.5 * shine);
			float glint = pow(max(dot(n, half_), 0.0), power) * (power + 6.0) * 0.045;
			c += fr * sun_col * glint * open.x * ao * smoothstep(0.08, 0.35, shine);
			vec3 r = vec3(2.0 * n.z * n.xy, 2.0 * n.z * n.z - 1.0);
			c += fr * mirror(r) * mix(0.0, 3.2, smoothstep(0.35, 0.95, shine)) * ao * open.y;

			// 등 뒤의 빛이 윤곽에 걸린다. 어두운 배경에서 몸을 떼어 놓고 팔과 몸통을 갈라 주는 것이 이 빛이다.
			// 면이 돌아가는 곳에 넓고 은은하게 한 겹, 부품의 가장자리에 가늘고 또렷하게 한 겹을 얹는다.
			float wide = smoothstep(0.05, 0.75, max(dot(n, back_dir), 0.0));
			vec2 out_ = nt / max(length(nt), 0.001);
			vec2 way = v_turn.xy * out_.x + v_turn.zw * out_.y;
			float line = smoothstep(0.95, 0.35, d) * smoothstep(0.15, 0.75, dot(way, normalize(back_dir.xy))) * smoothstep(0.35, 0.8, length(nt));
			vec3 rc = mix(back_col, rim_col.rgb * 2.4, smoothstep(0.56, 0.74, rim_col.a));
			c += rc * (wide * 0.20 + line * 1.15) * mix(0.12 + 0.88 * base, vec3(1.0), dye_rim) * mix(ao, 1.0, 0.4) * (1.0 - 0.75 * deep) * mix(0.50, 1.0, high);
			if (gilt > 0.0) {
				// 금은 천보다 밝은 곳과 어두운 곳의 차이가 크다. 그늘은 붉은 갈색으로 가라앉히고, 금에 비치는 방에서는 푸른 기를 뺀다.
				float k = smoothstep(0.10, mix(0.70, 0.60, noble), dot(c, vec3(0.30, 0.60, 0.10)));
				c *= mix(vec3(1.0), mix(mix(vec3(0.46, 0.24, 0.07), vec3(0.34, 0.18, 0.062), noble), mix(vec3(1.60, 1.06, 0.34), vec3(1.72, 1.20, 0.50), noble), k), gilt);
			}

			c *= mix(vec3(1.0), mix(vec3(0.050, 0.062, 0.085), vec3(1.0), night_lit), lights_out);
			// 몸에 달린 등
			for (int i = 0; i < 2; i++) {
				if (worn_c[i].a > 0.5 && v_p.z > -2.0) {
					vec4 m = bones[int(worn_p[i].x + 0.5)];
					vec3 to = vec3(m.zw + spin(m.xy, worn_p[i].yz) - v_p.xy, worn_p[i].w - v_p.z);
					to.x *= sign(v_turn.x * v_turn.w - v_turn.y * v_turn.z);
					float far = dot(to, to) / (worn_c[i].a * worn_c[i].a);
					float fall = max(0.0, 1.0 - far);
					vec3 wc = mix(worn_c[i].rgb, lamp_tint.rgb * 2.0, lamp_tint.a) * (1.0 - burnt);
					c += (body + 0.02) * wc * fall * fall * max(0.0, dot(n, normalize(to)) * 0.8 + 0.2) * ao;
				}
			}

			// 폭발과 총구의 빛. 눈이 큰 불빛에 적응하는 만큼 나머지 빛은 모두 가라앉는다.
			c *= mix(1.0, 0.20, smoothstep(0.0, 0.75, v_day));
			if (fxl_p0.z > 1.0) {
				// 큰 폭발은 세게, 제 총구의 불꽃은 약하게 받는다. 쏠 때마다 온몸이 하얘지면 명암이 사라진다.
				vec3 skin = (body * mix(3.0, 17.0, v_day) + 0.03) * mix(ao, 1.0, 0.35);
				vec3 gloss = fr * (2.6 * shine * ao * step(0.3, shine));
				vec3 brink = (0.5 + 3.0 * base) * (smoothstep(1.10, 0.40, d) * smoothstep(0.30, 0.75, length(nt)) * mix(0.35, 2.4, v_day) * (1.0 - 0.6 * deep));
				vec4 ps[6] = {fxl_p0, fxl_p1, fxl_p2, fxl_p3, fxl_p4, fxl_p5};
				vec4 cs[6] = {fxl_c0, fxl_c1, fxl_c2, fxl_c3, fxl_c4, fxl_c5};
				for (int i = 0; i < 6; i++) {
					if (ps[i].z < 1.0) break;
					c += burst(ps[i], cs[i].rgb, n, r, way, skin, gloss, brink);
				}
			}

			// 스스로 빛나는 자리
			vec3 lamp = base;
			lamp = mix(lamp, lamp_tint.rgb * max(base.r, max(base.g, base.b)), lamp_tint.a);
			c = mix(c, lamp * 3.4, own);
			if (gild > 0.0) {
				float sweep = fract((v_p.x + v_p.y * 0.45) / 90.0 - TIME * 0.42);
				c += vec3(0.70, 0.46, 0.14) * gild * (1.0 - burnt) * smoothstep(0.045, 0.0, abs(sweep - 0.5));
			}
			vec3 s = to_screen(c);
			s = mix(s * min(v_mod.rgb, vec3(1.0)), dyed(s, hue), flash);
			s = mix(s, solid.rgb, solid.a);
			o = vec4(s * a, a);
		}
	} else if (kind > 29.5) {
		o = vec4(0.0, 0.0, 0.0, a * a * v_col.a * (1.0 - solid.a));          // 발밑 그늘
	} else if (kind > 19.5) {
		a *= v_col.a;
		float lv = kind > 20.5 ? chan[int(kind - 20.5)] : 1.0;
		vec3 g = kind > 20.5 ? v_col.rgb : mix(v_col.rgb, lamp_tint.rgb * max(v_col.r, max(v_col.g, v_col.b)), lamp_tint.a);
		o = vec4(g * a * lv * (1.0 - max(solid.a, burnt)), 0.0);
	} else if (kind > 9.5) {
		vec3 e = mix(edge_col.rgb, hue, flash * 0.35);
		float ea = edge_col.a * a * v_col.a;
		o = vec4(mix(e, solid.rgb, max(solid.a, 0.85 * burnt)) * ea, ea * (1.0 - 0.6 * edge_glow));
	} else {
		// 계급장과 채널을 따르는 등. 빛을 받지 않는다.
		a *= v_col.a;
		vec3 c = v_col.rgb * (1.0 - 0.8 * burnt);
		if (kind > 0.5) c = mix(c * 0.28, c, clamp(chan[int(kind - 0.5)], 0.0, 1.0));
		c = mix(c * min(v_mod.rgb, vec3(1.0)), dyed(c, hue), flash);
		o = vec4(mix(c, solid.rgb, solid.a) * a, a);
	}
	if (glitch > 0.0) {
		float cut = step(0.78, hash1(floor(v_p.y / 1.6) + floor(TIME * 17.0) * 3.0));
		o = mix(o, vec4(o.a * 1.0, o.a * 0.16, o.a * 0.26, o.a), glitch * 0.55 * cut) * (1.0 - 0.75 * glitch * step(0.86, hash1(floor(v_p.y / 2.2) * 1.7 + floor(TIME * 12.0))));
	}
	if (weave > 0.0) {
		float w = weave * 0.62;
		o *= smoothstep(w - 0.10, w + 0.10, abs(fract(v_p.y / 3.2 - TIME * 0.35) - 0.5) * 2.0);
	}
	if (fenced > 0.0) {
		// 난간이 지나는 자리만 몸을 그리지 않는다. 그 자리에 구워진 난간이 그대로 비쳐 몸이 그 뒤에 있는 것으로 보인다.
		float open = 1.0;
		for (int i = 0; i < 4; i++) {
			vec2 bar = fence[i].zw - fence[i].xy;
			vec2 at = v_w - fence[i].xy;
			float far = length(at - bar * clamp(dot(at, bar) / max(dot(bar, bar), 0.01), 0.0, 1.0));
			open = min(open, smoothstep(fence_r[i] - 0.5, fence_r[i] + 0.5, far));
		}
		o *= mix(1.0, open, fenced);
	}
	COLOR = o * step(slot.x, v_w.x) * step(v_w.x, slot.y);
}
