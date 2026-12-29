shader_type canvas_item;
render_mode blend_premul_alpha;

// 배경 메시 전용(scripts/gfx/MeshPainter.gd). 정점 자료의 UV 를 그림 좌표가 아니라 재질 정보로 쓴다.
//   UV.x = 시차. 0 은 월드에 고정, 0.5 는 카메라를 절반만 따라가 멀어 보임, 1 은 화면에 고정, 음수는 앞쪽(더 빨리 지나감)
//   UV.y = 질감. 0 = 없음, 0.x = 콘크리트, 1.x = 솔질한 금속, 2.x = 흘러내린 때(소수부가 세기).
//          음수 = 빛(더하기). -1.x 늘 켜짐, -2.x 느린 맥동, -3.x 장비 표시등, -4.x 낡은 형광등(소수부가 위상)
//          -5.x 도는 경광등, -6.x 합선 불꽃.
//          크기가 8 이상이면 셰이더가 다듬는 모양이다. 8 로 나눈 몫이 모양(1~31 둥근 번짐, 32 원, 33 날개, 34 김)이고
//          나머지가 위의 뜻이다. 모양은 사각형 하나이며 정점 번호를 4로 나눈 나머지로 모서리를 안다.
// 시차를 여기서 계산하므로 스크립트가 매 프레임 할 일이 없고, 카메라와 한 프레임도 어긋나지 않는다.
// unshaded 로 두지 않는다. 라이벌 구간의 CanvasModulate 색조가 배경에도 실려야 한다.

#include "res://assets/shaders/fx_light.gdshaderinc"

uniform sampler2D grain_tex : repeat_enable, filter_linear;
uniform sampler2D cloud_tex : repeat_enable, filter_linear;
uniform sampler2D concrete_tex : repeat_enable, filter_linear_mipmap;   // 콘크리트 높이 그림(tools/surface_tex.py). 한 장이 512px 이다
uniform vec2 anchor = vec2(640.0, 360.0);
uniform bool plain = false;      // 폰에서는 굴곡을 빼고 얼룩만 쓴다. 작은 화면에서는 보이지 않는 값을 치르지 않는다.

#define STAIN 4.6
#define RELIEF 9.0
#define BUMP 3.0

varying flat float fx;
varying flat float lit;
varying vec4 v_lq;               // 넷씩 묶는다(tools/shader_rows.py)
#define lp v_lq.xy
#define q v_lq.zw
varying vec3 wp;                 // xy 화면에 보이는 월드 자리, z 순간 빛을 받는 정도(멀거나 앞으로 나온 그림은 덜 받는다)
varying flat float shape;
varying flat float extra;

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

// 빛의 세기. 깜빡임은 광과민 기준(초당 3회 미만, 완전히 꺼지지 않음)을 지킨다. 표시등만 꺼졌다 켜진다(몇 픽셀 크기).
float light_level(float code) {
	float kind = floor(code);
	float ph = fract(code);
	if (kind < 1.5) return 1.0;
	if (kind < 2.5) return 0.62 + 0.38 * sin(TIME * 2.1 + ph * 6.2832);
	if (kind < 3.5) return hash1(floor(TIME * (0.6 + ph * 1.1) + ph * 31.0) + ph * 97.0) < 0.32 ? 0.12 : 1.0;
	if (kind > 4.5 && kind < 5.5) {
		float sweep = max(0.0, cos(TIME * 2.6 + ph * 6.2832));
		return 0.10 + 0.90 * sweep * sweep * sweep;
	}
	if (kind > 5.5) {
		float s = TIME * 0.7 + ph * 41.0;
		float hit = hash1(floor(s) + ph * 53.0) < 0.35 ? 1.0 : 0.0;
		float f = fract(s);
		return hit * (1.0 - smoothstep(0.0, 0.16, f)) * (0.7 + 0.3 * hash1(floor(f * 24.0)));
	}
	float t = TIME * 0.8 + ph * 23.0;
	float dip = hash1(floor(t) + ph * 61.0) < 0.30 ? smoothstep(0.0, 0.03, fract(t)) * (1.0 - smoothstep(0.10, 0.20, fract(t))) : 0.0;
	return 1.0 - 0.5 * dip;
}

// 콘크리트의 높이(x)와 기울기(yz, x 오른쪽 y 아래). 기울기는 그림 한 칸 옆과의 차이다.
vec3 concrete(vec2 at) {
	vec2 u = at * 0.001953125;
	float h = texture(concrete_tex, u).r;
	if (plain) {
		return vec3(h, 0.0, 0.0);
	}
	return vec3(h, texture(concrete_tex, u + vec2(0.0009765625, 0.0)).r - h, texture(concrete_tex, u + vec2(0.0, 0.0009765625)).r - h);
}

void vertex() {
	float code = abs(UV.y);
	shape = floor(code / 8.0);
	code = mod(code, 8.0);
	extra = fract(code);
	fx = UV.y < 0.0 ? -code : (shape > 0.0 && shape != 32.0 ? 0.0 : code);
	lit = fx < 0.0 ? light_level(code) : 1.0;
	int corner = VERTEX_ID & 3;
	q = vec2(corner == 1 || corner == 2 ? 1.0 : -1.0, corner >= 2 ? 1.0 : -1.0);
	lp = VERTEX;
	vec2 cam = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	VERTEX += (inverse(MODEL_MATRIX) * vec4((cam - anchor) * UV.x, 0.0, 0.0)).xy;
	wp = vec3((MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy, UV.x < 0.0 ? 0.1 : max(0.0, 1.0 - UV.x * 1.7));
}

void fragment() {
	vec4 c = COLOR;
	if (shape > 0.0) {
		float r = length(q);
		if (shape < 31.5) {
			c.a *= pow(max(0.0, 1.0 - r), shape * 0.25);
		} else if (shape < 32.5) {
			c.a *= clamp((1.0 - r) / max(fwidth(r), 0.0001) + 0.5, 0.0, 1.0);
		} else if (shape < 33.5) {
			// 다섯 날개. 바깥으로 갈수록 휘고 넓어진다. 가운데 축은 꽉 찬 원이다.
			float turn = atan(q.y, q.x) / 6.2832 * 5.0 + r * 0.55 + TIME * (extra - 0.5) * 25.0;
			float blade = abs(fract(turn) - 0.5) * 2.0;
			float w = max(fwidth(blade), 0.02);
			w = min(w, 0.5);
			float m = smoothstep(0.42 - w, 0.42 + w, blade);
			c.rgb *= 0.72 + 0.5 * fract(turn);
			m = max(m, 1.0 - smoothstep(0.20, 0.24, r));
			c.a *= m * (1.0 - smoothstep(0.95, 1.0, r));
		} else {
			// 두 겹 잡음이 다른 빠르기로 올라가며 뭉쳤다 풀린다.
			vec2 u = lp * vec2(0.0034, 0.0024) + extra * 7.3;
			float n1 = texture(cloud_tex, u + vec2(0.0, TIME * 0.034)).r;
			float n2 = texture(cloud_tex, u * 2.1 + vec2(TIME * 0.011, TIME * 0.071)).r;
			float body = smoothstep(0.30, 0.86, n1 * 0.64 + n2 * 0.36 + 0.05);
			c.a *= body * smoothstep(0.0, 0.75, 1.0 - r);
		}
	}
	vec2 slope = vec2(0.0);
	if (fx >= 1.0) {
		vec3 g = texture(grain_tex, lp * 0.00390625).rgb;
		c.rgb *= 1.0 + ((fx < 2.0 ? g.g : g.b) - 0.5) * 2.0 * fract(fx);
	} else if (fx > 0.0) {
		// 콘크리트. 얼룩은 밝기로, 알갱이와 기포 자국은 왼쪽 위에서 빛이 드는 것처럼 한쪽을 밝히고 반대쪽을 가라앉혀 드러낸다.
		vec3 k = concrete(lp);
		slope = k.yz;
		c.rgb *= max(0.3, 1.0 + ((k.x - 0.5) * STAIN + dot(slope, vec2(0.6, 0.8)) * RELIEF) * fx);
	} else if (fx < 0.0 && shape > 0.0 && shape < 31.5) {
		// 벽에 고인 등불. 빛 가운데를 바라보는 굴곡이 더 밝다. 작은 표시등에는 넣지 않는다.
		float wide = smoothstep(50.0, 140.0, 2.0 / max(fwidth(q.x) + fwidth(q.y), 0.001));
		if (wide > 0.0) {
			c.a *= clamp(1.0 + dot(concrete(lp).yz, -q) * 3.0 * wide, 0.6, 1.5);
		}
	}
	if (fx >= 0.0 && fxl_p0.z > 1.0) {
		// 빛이 비스듬히 들면 콘크리트의 굴곡이 드러난다. 솔질한 금속은 결을 따라서만 얕게, 때와 매끈한 면은 평평하게 둔다.
		vec3 nrm = vec3(0.0, 0.0, 1.0);
		if (fx > 0.0 && fx < 1.0) {
			nrm = normalize(vec3(-slope * BUMP, 1.0));
		} else if (fx >= 1.0 && fx < 2.0) {
			vec2 u = lp * 0.00390625;
			nrm = normalize(vec3(0.0, (texture(grain_tex, u - vec2(0.0, 0.0078)).g - texture(grain_tex, u + vec2(0.0, 0.0078)).g) * 0.5, 1.0));
		}
		// 칠해 둔 어두운 색에서 재질의 바탕색을 되짚는다. 어두운 벽은 키우고 밝은 벽은 누른다.
		vec3 skin = c.rgb / (0.30 + 2.2 * max(c.r, max(c.g, c.b))) + 0.012;
		vec3 add = skin * fx_light(wp.xy, nrm, 0.0) * wp.z;
		c.rgb += add / (1.0 + 0.8 * max(add.r, max(add.g, add.b)));
	}
	// 어두운 그라디언트가 층층이 끊겨 보이지 않게 반 단계짜리 잡음을 섞는다(색 깊이 8비트).
	float d = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	COLOR = vec4(c.rgb * c.a * lit + d / 255.0, fx < 0.0 ? 0.0 : c.a);
}
