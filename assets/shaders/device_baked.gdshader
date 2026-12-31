shader_type canvas_item;
render_mode blend_premul_alpha;

// 3D 로 구운 장치(scripts/gfx/BakedDevice.gd 가 만든 메시). 문짝, 엄폐물, 발판, 레버, 줍는 것처럼 움직이거나 상태가 바뀌는 물건이다.
// 그림에는 바탕색과 굴곡과 재질만 있고 빛은 없다. 빛은 방마다 잰 값(grid)을 자리마다 읽어 비춘다. 그래서 물건이 움직이면 빛도 달라지고,
// 긴 레일은 등 밑만 밝다. 판 하나에 재질 하나를 모든 장치가 함께 쓴다.
//
// 그림(tools/bake/devices.py)
//   tex_a = rgb 바탕색, a 투명도. 물건이 놓인 자리의 그늘은 검정으로 들어 있다
//   tex_b = rg 굴곡(x 오른쪽, y 아래), b 광택과 재질, a 구석 그늘
//           b: 0 빛을 되쏘는 안전 칠, 0.10~0.56 칠과 돌과 고무, 0.62~0.86 쇠, 0.90 유리, 0.93 이상 스스로 빛남
//   tex_c = rgb 왼쪽 위, 위, 오른쪽 위에서 오는 빛이 다른 부분에 가려지지 않는 정도, a 색을 입힐 몫이나 제 등이 비추는 빛
// 꼭짓점
//   UV      = 그림 자리. 빛무리는 -1~1 의 자리
//   CUSTOM0 = xy 그림의 x 축이 향하는 쪽(빛무리와 그늘은 x 천천히 밝아졌다 어두워지는 몫, y 잘리는 높이), z 뒤집혔으면 -1(빛무리와 그늘은 깊이에 1 을 더한 값),
//             w 종류: 0 물건, 1 등이 켜진 빛만, 2 빛무리, 3 색을 입히는 물건, 4 둥근 그늘, 5 위가 잘리는 물건, 6 VEIL 이 긋는 윤곽.
//               소수점 밑은 요원의 줄보다 앞으로 내놓는 깊이의 1000분의 1 이다(BakedDevice 의 ahead)
//             w 8 과 9 는 케이블 속을 흐르는 빛이다. 8 은 유리관과 그 옆의 홈에 묻는 빛, 9 는 겉으로 번지는 빛이고, z 는 빛이 나오는 곳에서 잰 거리다
//             w 가 10 보다 크면 입체의 한 면이다(BakedDevice.plane). SOLID 를 뺀 값이 꼭짓점의 깊이이고, xyz 는 그림이 놓인 방향을 적은 사원수다.
//             방의 그림과 같은 눈으로 꼭짓점마다 제 깊이만큼 밀고, 눈을 등진 면은 접어 버린다. 그래서 문의 앞면이나 뒷면이 카메라를 따라 열리고 닫힌다
//   CUSTOM1 = 종류 0 과 1 은 제 등의 색과 세기, 2 와 4 는 색과 몰린 정도, 3 은 입힐 색과 훑고 지나가는 반짝임의 때(0 이면 없음),
//             5 는 제 등의 색과 잘리는 높이(월드 y). 감겨 올라가는 문은 이 높이보다 위를 그리지 않아 상자 속으로 들어가 보인다. 8 은 x 가 유리관의 가운데에서 옆으로 잰 거리다
//   COLOR   = 위아래로 흐려질 때의 몫(알파를 미리 곱한 흰색)
// 흐려지게 하거나 물들일 때는 DeviceArt.fade, DeviceArt.lit 처럼 알파를 미리 곱한 modulate 를 쓴다.

#include "res://assets/shaders/fx_light.gdshaderinc"

uniform sampler2D tex_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_b : filter_linear_mipmap, repeat_disable;
uniform sampler2D tex_c : filter_linear_mipmap, repeat_disable;
uniform sampler2D grid : filter_linear, repeat_disable;       // 방의 빛. 세 층(주된 빛과 방향 x, 위쪽 둘레 빛과 방향 y, 아래쪽 둘레 빛과 채움빛)
global uniform float lights_out;                             // 방의 불이 꺼진 정도(0~1). 제 등은 배터리로 켜져 있다
global uniform float view_lift;                              // 폰에서 멈춘 방을 위로 올려 보여 주는 만큼. 눈은 그대로 있다(baked.gdshader)
const float EYE_D = 1300.0;                                  // 눈이 게임 면에서 떨어진 거리와 화면 가운데보다 높은 만큼. baked.gdshader 와 같은 값이다
const float EYE_UP = 190.0;
const float SOLID = 1000.0;                                  // 입체의 한 면을 알리는 값(BakedDevice.SOLID)
uniform vec3 room = vec3(80.0, 1.0, 1.0);                     // 칸의 크기(월드 px), 가로 칸 수, 세로 칸 수
// 여기부터는 조각을 이어 붙인 큰 적(HulkRig)만 쓴다. 다른 장치에서는 모두 0 이다
uniform vec3 back_light = vec3(0.0);                          // 뒤 위에서 오는 빛. 어두운 방에서도 덩어리의 가장자리가 배경에서 떨어진다
uniform float struck = 0.0;                                   // 맞은 순간(0~1)
uniform float glare = 1.0;                                    // 폭발과 총구의 빛을 받는 정도. 제 몸에서 늘 불꽃이 튀는 보스는 줄여야 하얗게 날아가지 않는다
uniform float ember = 1.0;                                    // 빛나는 자리의 바탕을 어둡게 구운 판에서 켜진 빛에 되돌려 곱하는 값(BakedDevice.DIM)
uniform vec4 pose = vec4(0.0);                                // 입체를 통째로 돌리는 사원수(xyz)와 깊이에 더하는 값. 마디가 앞뒤로 기우는 팔(CraneArm)만 쓴다. 메시를 매 프레임 다시 짓지 않아도 된다
uniform vec3 live = vec3(1.0);                                // 입체에 박힌 제 등에 곱하는 색. 검정이면 꺼진다
uniform vec3 hush = vec3(0.0);                                // 요원의 몸 가운데(월드 px)와, 그 둘레에서 가라앉는 정도. 요원의 뒤를 지나는 큰 팔(CraneArm)이 요원의 윤곽을 삼키지 않게 한다
uniform vec4 line_col = vec4(0.0);                            // VEIL 이 긋는 윤곽의 색
uniform vec4 line_how = vec4(1.0, 0.0, 1.5, 1.2);             // 위에서부터 그어 내려온 만큼, 신호가 무너진 정도, 굵기(px), 화면 1px 에 든 그림의 점 수
uniform vec2 line_span = vec2(0.0, 1.0);                      // 윤곽을 긋기 시작하는 높이와 끝나는 높이(월드 y)
uniform vec4 flow = vec4(0.0);                                // 흘러온 거리(FLOW_GAP 으로 나눈 나머지), 달아오른 정도(0~1), 세기, 끝(flow_span.y)에서 튀는 빛
uniform vec2 flow_span = vec2(-1.0e6, 1.0e6);                 // 빛이 있는 토막. 빛이 나오는 곳에서 잰 거리의 처음과 끝
uniform vec4 flow_col = vec4(1.0);                            // 빛의 색(선형)과 겉으로 번지는 세기
const float FLOW_GAP = 330.0;                                 // 물결의 마루와 마루 사이
const float FLOW_REST = 0.055;                                // 한가할 때와 달아올랐을 때의 밝기
const float FLOW_BUSY = 0.16;
const float FLOW_SWELL = 0.30;                                // 물결이 오르내리는 폭
const float TUBE = 1.35;                                      // 유리관의 반 굵기(tools/bake/Link.gd 의 TUBE)와, 속에서 꼬인 심 셋이 한 바퀴 도는 길이
const float TWIST = 15.0;
const float LIT = 3.3;                                        // 홈에 묻는 빛이 사라지는 데(BakedDevice.LIT)

// 꼭짓점에서 화소로 넘기는 값은 넷씩 묶는다. 오래된 그래픽 칩은 15줄까지만 넘길 수 있고 엔진이 그중 9줄을 쓴다(tools/shader_rows.py)
varying vec4 v_uw;
#define v_uv v_uw.xy
#define v_w v_uw.zw
varying vec4 v_turn;                                          // 그림의 x 축과 y 축이 화면에서 향하는 쪽
varying vec4 v_dk;
#define v_deep v_dk.xyz                                       // 그림의 x 축과 y 축과 법선이 눈 쪽으로 기운 몫. 화면과 나란한 그림은 0, 0, 1 이다
#define v_kind v_dk.w
varying vec3 v_sm;
#define v_side v_sm.xy                                        // 법선이 화면의 옆과 위아래로 기운 몫. 물건에만 쓴다
#define v_more v_sm.xy                                        // 빛무리의 숨쉬기와 잘리는 높이. 빛무리와 그늘과 케이블의 빛에만 쓴다
#define v_sweep v_sm.z                                        // 줍는 것 위로 반짝임이 훑고 지나가는 방향으로 잰 자리
varying vec4 v_own;
varying vec4 v_mod;

vec3 posed(vec3 v) {
	vec4 q = vec4(pose.xyz, sqrt(max(0.0, 1.0 - dot(pose.xyz, pose.xyz))));
	return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v);
}

void vertex() {
	v_uv = UV;
	v_own = CUSTOM1;
	v_kind = floor(CUSTOM0.w + 0.5);
	v_mod = COLOR;
	// 알파만 내린 modulate 도 함께 흐려지게 한다. 그대로 두면 빛만 남은 유령처럼 보인다
	if (v_mod.a < 0.999) v_mod.rgb *= min(1.0, v_mod.a / max(max(v_mod.r, v_mod.g), max(v_mod.b, 0.0001)));
	v_sweep = VERTEX.x * 0.8 + VERTEX.y * 0.5;
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	vec2 ax = (MODEL_MATRIX * vec4(CUSTOM0.xy, 0.0, 0.0)).xy;
	vec2 ay = (MODEL_MATRIX * vec4(vec2(-CUSTOM0.y, CUSTOM0.x) * CUSTOM0.z, 0.0, 0.0)).xy;
	v_turn = vec4(ax / max(length(ax), 0.0001), ay / max(length(ay), 0.0001));
	v_deep = vec3(0.0, 0.0, 1.0);
	v_side = vec2(0.0);
	bool haze = v_kind == 2.0 || v_kind == 4.0;
	if (v_kind > 7.5 && CUSTOM0.w < 10.0) v_more = CUSTOM0.zz;
	else if (haze) v_more = CUSTOM0.xy;
	if (haze && CUSTOM0.z != 1.0) {
		vec2 eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy - vec2(0.0, EYE_UP + view_lift);
		v_w += (v_w - eye) * ((CUSTOM0.z - 1.0) / (EYE_D - CUSTOM0.z + 1.0));
		VERTEX = (inverse(MODEL_MATRIX) * vec4(v_w, 0.0, 1.0)).xy;
	}
	if (CUSTOM0.w > 10.0) {
		// 입체의 한 면. 사원수로 그림의 두 축과 법선을 얻고, 노드가 돌아 있으면 그만큼 함께 돌린다
		vec4 q = vec4(CUSTOM0.xyz, sqrt(max(0.0, 1.0 - dot(CUSTOM0.xyz, CUSTOM0.xyz))));
		vec3 tx = vec3(1.0 - 2.0 * (q.y * q.y + q.z * q.z), 2.0 * (q.x * q.y + q.w * q.z), 2.0 * (q.x * q.z - q.w * q.y));
		vec3 ty = vec3(2.0 * (q.x * q.y - q.w * q.z), 1.0 - 2.0 * (q.x * q.x + q.z * q.z), 2.0 * (q.y * q.z + q.w * q.x));
		float z = CUSTOM0.w - SOLID;
		if (pose != vec4(0.0)) {
			vec3 at = posed(vec3(VERTEX, z));
			tx = posed(tx);
			ty = posed(ty);
			z = at.z + pose.w;
			v_w = (MODEL_MATRIX * vec4(at.xy, 0.0, 1.0)).xy;
		}
		v_own.rgb *= live;
		vec2 mx = normalize((MODEL_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xy);
		vec2 my = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy);
		tx.xy = mx * tx.x + my * tx.y;
		ty.xy = mx * ty.x + my * ty.y;
		vec3 tn = cross(tx, ty) * sign(mx.x * my.y - mx.y * my.x);
		vec2 eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy - vec2(0.0, EYE_UP + view_lift);
		if (dot(tn, vec3(eye - v_w, EYE_D - z)) > 0.0) {
			v_w += (v_w - eye) * (z / (EYE_D - z));
			VERTEX = (inverse(MODEL_MATRIX) * vec4(v_w, 0.0, 1.0)).xy;
		} else {
			VERTEX = vec2(0.0);
		}
		v_kind = 0.0;
		v_turn = vec4(tx.xy, ty.xy);
		v_deep = vec3(tx.z, ty.z, tn.z);
		v_side = tn.xy;
	}
	// 그림을 그 깊이에 있는 것처럼 옮긴다. 구운 방의 바닥은 요원의 줄보다 앞까지 나와 있으므로, 길을 막고 선 것과 밟는 것도 그만큼 나와야 바닥에 놓여 보인다.
	// 음수면 위아래로만 옮긴다. 옆으로는 판정과 어긋나면 안 되는 것이 쓴다. 빛과 잘리는 높이는 옮기기 전의 자리(v_w)로 셈한다
	float ahead = CUSTOM0.w < 10.0 ? (CUSTOM0.w - v_kind) * 1000.0 : 0.0;      // 입체의 한 면은 제 깊이를 이미 가지고 있다
	if (abs(ahead) > 0.01) {
		vec2 eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy - vec2(0.0, EYE_UP + view_lift);
		vec2 off = (v_w - eye) * (abs(ahead) / (EYE_D - abs(ahead)));
		if (ahead < 0.0) off.x = 0.0;
		VERTEX += (inverse(MODEL_MATRIX) * vec4(off, 0.0, 0.0)).xy;
	}
}

vec3 to_linear(vec3 c) {
	return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);
}

vec3 squeeze(vec3 c) {
	return c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14);
}

// 밝은 쪽을 눌러 하얗게 날아가지 않게 한다. 구운 방 그림의 현상과 색이 맞도록 인물(actor_baked)보다 색의 비율을 덜 지킨다.
vec3 to_screen(vec3 c) {
	c = max(vec3(0.0), c);
	float m = max(max(c.r, c.g), max(c.b, 0.0001));
	c = mix(squeeze(c), c / m * squeeze(vec3(m)).r, 0.22);
	return pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
}

vec4 lit_by(float layer) {
	vec2 at = clamp(v_w / room.x, vec2(0.0), room.yz - 1.0) + 0.5;
	return texture(grid, vec2(at.x / room.y, (at.y + room.z * layer) / (room.z * 3.0)));
}

// 케이블의 이 자리가 밝은 정도. 늘 은은하게 켜져 있고, 넓은 물결 하나가 천천히 지나간다. 달아오르면 물결은 그대로이고 전체가 밝아진다.
// 전에는 밝은 빛알이 어두운 케이블을 달려서, 한 점이 1초에 많게는 열 번 번쩍였다(2026-12-31 사용자 지적).
// soft 는 빛이 있는 토막의 두 끝이 번지는 너비다. 겉으로 번지는 빛은 넓게 번져야 끝이 자른 듯 보이지 않는다.
float flow_at(float d, float soft) {
	float k = mix(FLOW_REST, FLOW_BUSY, flow.y) * (1.0 + FLOW_SWELL * cos((flow.x - d) * 6.283185 / FLOW_GAP));
	k *= flow.z * smoothstep(flow_span.x - soft, flow_span.x + soft, d);
	k = max(k, flow.w * exp((d - flow_span.y) / 26.0));
	return k * smoothstep(flow_span.y + soft, flow_span.y - soft, d);
}

// 스스로 빛나는 자리인가. 재질을 적은 칸은 값이 갑자기 바뀌므로 한 번만 읽으면 테두리가 계단처럼 깨진다. 테두리에서만 화면 한 점을 넷으로 나누어 읽는다.
float lit_at(vec2 uv, vec2 dx, vec2 dy) {
	return smoothstep(0.915, 0.945, textureGrad(tex_b, uv, dx * 0.5, dy * 0.5).b);
}

float lit_edge(float b, float turn, vec2 uv, vec2 dx, vec2 dy) {
	if (turn < 0.04) return smoothstep(0.915, 0.945, b);
	return 0.25 * (lit_at(uv + dx * 0.125 + dy * 0.375, dx, dy) + lit_at(uv - dx * 0.125 - dy * 0.375, dx, dy)
		+ lit_at(uv + dx * 0.375 - dy * 0.125, dx, dy) + lit_at(uv - dx * 0.375 + dy * 0.125, dx, dy));
}

// 유리관 속의 빛. s 는 관의 가운데에서 옆으로 잰 자리(-1~1), d 는 길이를 따라 잰 자리, blur 는 화면 한 점의 크기다.
// 꼬인 심 셋이 밝고, 그 주변의 유리는 옅은 색으로 비친다. 심은 화면 한 점보다 가늘어지면 그만큼 흐려져서, 작게 보아도 깜박이지 않는다.
vec2 strands(float s, float d, float blur) {
	float wide = sqrt(0.075 + blur * blur * 0.20), sum = 0.0;
	for (int i = 0; i < 3; i++) {
		float a = d * 6.283185 / TWIST + float(i) * 2.094395;
		float e = (s - 0.52 * sin(a)) / wide;
		sum += exp(-e * e) * (0.62 + 0.38 * cos(a));
	}
	return vec2(sum * 0.274 / wide, sqrt(max(0.0, 1.0 - s * s * 0.92)));
}

void fragment() {
	vec4 o = vec4(0.0);
	vec2 uv_x = dFdx(v_uv), uv_y = dFdy(v_uv);
	if ((v_kind > 3.5 && v_kind < 4.5) || (v_kind > 1.5 && v_kind < 2.5)) {
		// 빛무리와 그늘. 가운데가 짙고 가장자리로 갈수록 스러진다
		float r = pow(max(1.0 - dot(v_uv, v_uv), 0.0), v_own.a);
		r *= (1.0 - v_more.x * (0.5 - 0.5 * sin(TIME * 2.1))) * smoothstep(v_more.y - 0.5, v_more.y + 0.5, v_w.y);
		o = v_kind > 3.5 ? vec4(0.0, 0.0, 0.0, v_own.r * r * v_mod.a) : vec4(v_own.rgb * r * v_mod.rgb, 0.0);
	} else if (v_kind > 8.5) {
		float r = max(1.0 - v_uv.y * v_uv.y, 0.0);
		o = vec4(flow_col.rgb * (flow_at(v_more.x, 16.0) * flow_col.a * r * r * r) * v_mod.rgb, 0.0);
	} else if (v_kind > 7.5) {
		vec4 ta = texture(tex_a, v_uv, -0.6);
		float spill = texture(tex_c, v_uv, -0.6).a;
		float s = v_own.r / TUBE, blur = max(fwidth(s), 0.001);
		float tube = smoothstep(1.0 + blur * 0.5, 1.0 - blur * 0.5, abs(s));
		vec2 in_ = strands(s, v_more.x, blur);
		// 가장 밝은 심만 조금 희다. 온통 희면 누구의 케이블인지 색으로 읽히지 않는다
		vec3 c = mix(flow_col.rgb, vec3(max(flow_col.r, max(flow_col.g, flow_col.b))), 0.30) * (in_.x * 5.2) + flow_col.rgb * (in_.y * 2.1);
		spill *= smoothstep(LIT, LIT - 1.2, abs(v_own.r));
		c = mix(flow_col.rgb * to_linear(ta.rgb) * (spill * spill * v_own.a * 1.6), c, tube) * flow_at(v_more.x, 3.0);
		o = vec4(to_screen(c) * ta.a * v_mod.rgb, 0.0);
	} else if (v_kind > 5.5) {
		// 조각의 그림자를 사방으로 조금 부풀려 뒤에 깐다. 몸이 그 위를 덮어 바깥 테만 남는다
		vec2 e = line_how.z * line_how.w / vec2(textureSize(tex_a, 0));
		float m = texture(tex_a, v_uv).a;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			m = max(m, texture(tex_a, v_uv + vec2(cos(a), sin(a)) * e).a);
		}
		float y = (v_w.y - line_span.x) / max(line_span.y - line_span.x, 1.0);
		float cut = step(0.5 + 0.5 * sin(floor(v_w.y * 0.25) * 12.9898 + floor(TIME * 9.0) * 4.1), line_how.y * 0.85);
		m = smoothstep(0.35, 0.75, m) * smoothstep(line_how.x * 1.06 + 0.001, line_how.x * 1.06 - 0.05, y) * (1.0 - cut) * line_col.a;
		o = vec4(line_col.rgb * m, m);
	} else {
		vec4 ta, tb, tc;
		if (v_deep.z > 0.9995) {
			ta = texture(tex_a, v_uv, -0.6);
			tb = texture(tex_b, v_uv, -0.6);
			tc = texture(tex_c, v_uv, -0.6);
		} else {
			// 비스듬히 보이는 면은 한쪽으로만 눌려 있다. 그대로 읽으면 눌리지 않은 쪽까지 함께 뭉개지므로, 눌린 쪽의 셈만 줄여 읽는다
			vec2 k = 0.66 * pow(max(vec2(0.0), 1.0 - v_deep.xy * v_deep.xy) + 0.0025, vec2(0.40));
			ta = textureGrad(tex_a, v_uv, uv_x * k, uv_y * k);
			tb = textureGrad(tex_b, v_uv, uv_x * k, uv_y * k);
			tc = textureGrad(tex_c, v_uv, uv_x * k, uv_y * k);
		}
		vec3 base = to_linear(ta.rgb);
		float glow = lit_edge(tb.b, fwidth(tb.b), v_uv, uv_x, uv_y);
		if (v_kind > 0.5 && v_kind < 1.5) {
			// 등이 켜졌을 때 더해지는 빛. 등의 유리와 등이 비추는 제 몸이 함께 밝아진다
			vec3 c = v_own.rgb * (base * tc.a * tc.a * v_own.a * (1.0 - glow) + 2.4 * glow);
			vec3 s = to_screen(c * max(v_mod.a, 0.0001));
			o = vec4(s * ta.a * min(v_mod.rgb / max(v_mod.a, 0.0001), vec3(1.5)), 0.0);
		} else {
			vec2 nt = tb.rg * 2.0 - 1.0;
			float nz = sqrt(max(0.0, 1.0 - dot(nt, nt)));
			vec3 n = normalize(vec3(v_turn.xy * nt.x + v_turn.zw * nt.y + v_side * nz, dot(v_deep, vec3(nt, nz)) + 0.001));
			float g = tb.b;
			float ao = tb.a;
			float safe = 1.0 - smoothstep(0.02, 0.07, g);
			float metal = smoothstep(0.57, 0.62, g) * (1.0 - smoothstep(0.865, 0.89, g));
			float shine = clamp(mix(g > 0.875 ? 0.93 : (g - 0.10) * 1.87, (g - 0.62) * 4.167, metal), 0.0, 1.0);
			// 화면 한 점 사이에 굴곡이 크게 바뀌면 반짝임을 무디게 한다. 그대로 두면 움직이는 발판의 볼트가 점점이 깜박인다.
			shine *= 1.0 - 0.55 * smoothstep(0.20, 1.10, fwidth(nt.x) + fwidth(nt.y));
			bool coat = v_kind > 2.5 && v_kind < 3.5;
			if (coat) base = mix(base, base * 2.0 * v_own.rgb, tc.a);      // 색을 입힐 자리는 반사율 0.5 의 회색으로 구웠다

			vec4 key = lit_by(0.0);
			vec4 up_ = lit_by(1.0);
			vec4 low = lit_by(2.0);
			vec3 sun = vec3(key.a, up_.a, 0.0);
			sun.z = sqrt(max(0.004, 1.0 - dot(sun.xy, sun.xy)));
			// 구울 때 잰 세 방향의 가림을 지금 빛이 오는 쪽에 맞춰 섞는다. 그림이 뒤집히거나 돌아가 있으면 빛의 방향을 그만큼 되돌린다.
			float side = clamp((dot(sun.xy, v_turn.xy) + sun.z * v_deep.x) * 1.30, -1.0, 1.0);
			float open = mix(tc.g, side < 0.0 ? tc.r : tc.b, abs(side));

			float nl = max(dot(n, sun), 0.0);
			float up = 0.5 - 0.5 * n.y;
			up = up * up * (3.0 - 2.0 * up);
			vec3 around = mix(low.rgb, up_.rgb, up);
			vec3 body = base * (1.0 - 0.88 * metal);
			vec3 c = body * (key.rgb * nl * open + (around + low.a) * ao);

			// 반짝임
			vec3 f0 = mix(vec3(0.04), base * 1.1, metal);
			vec3 half_ = normalize(sun + vec3(0.0, 0.0, 1.0));
			float power = exp2(1.5 + 8.0 * shine);
			float glint = pow(max(dot(n, half_), 0.0), power) * (power + 6.0) * 0.045;
			c += f0 * key.rgb * (glint * open * ao * smoothstep(0.05, 0.30, shine));
			// 반들거리는 면에 비치는 방. 머리 위의 긴 등 하나와 지평선이다
			float ry = -2.0 * n.z * n.y;
			vec3 env = mix(low.rgb, up_.rgb, smoothstep(-0.35, 0.45, ry)) * 0.8;
			env += key.rgb * 0.5 * smoothstep(0.55, 0.72, ry) * smoothstep(0.98, 0.86, ry);
			vec3 fr = f0 + (1.0 - f0) * pow(1.0 - n.z, 5.0) * (0.2 + 0.8 * shine);
			c += fr * env * (2.6 * ao * smoothstep(0.30, 0.95, shine));

			c *= mix(vec3(1.0), vec3(0.050, 0.062, 0.085), lights_out);
			// 폭발과 총구의 빛
			if (fxl_p0.z > 1.0) {
				c += (body * 2.4 + fr * shine) * fx_light(v_w, n, 0.12) * mix(ao, 1.0, 0.3) * glare;
			}
			// 뒤 위에서 오는 빛은 윗면과 모서리에만 걸린다
			c += (body * 1.1 + f0 * 0.35 + 0.004) * back_light * (smoothstep(0.12, 0.85, 1.0 - n.z) * (0.42 - 0.58 * n.y) * mix(ao, 1.0, 0.4));
			c += (body * 1.6 + 0.05) * vec3(1.0, 0.74, 0.52) * struck;
			// 안전 칠은 어두운 방에서도 제 색이 읽힌다
			c += base * safe * 0.17;
			// 제 등이 비추는 빛
			if (v_kind < 0.5) c += v_own.rgb * base * (tc.a * tc.a * v_own.a);
			vec3 shine_ = base * ember * (0.6 + 2.8 * smoothstep(0.952, 1.0, g)) * (coat ? vec3(1.0) : v_own.rgb);
			if (coat && v_own.a > 0.0) {
				float s = (v_sweep - mix(-34.0, 110.0, fract(TIME * 0.42 + v_own.a))) / 5.0;
				shine_ += (base * 1.6 + 0.10) * exp(-s * s);
			}
			if (hush.z > 0.0) {
				float by = hush.z * smoothstep(104.0, 26.0, length((v_w - hush.xy) * vec2(1.25, 1.0)));
				c *= 1.0 - by;
				shine_ *= 1.0 - 0.6 * by;
			}
			c = mix(c, shine_, glow);
			// 물들인 등은 가장 밝은 속만 하얗게 남긴다. 색을 그대로 곱하면 빛나는 유리가 아니라 색칠한 원판으로 보인다
			float hot = glow * 0.62 * smoothstep(0.35, 0.95, smoothstep(0.952, 1.0, g));
			o = vec4(to_screen(c) * ta.a * mix(v_mod.rgb, vec3(max(v_mod.r, max(v_mod.g, v_mod.b))), hot), ta.a * v_mod.a);
			if (v_kind > 4.5) o *= smoothstep(v_own.a - 0.5, v_own.a + 0.5, v_w.y);
		}
	}
	COLOR = o;
}
