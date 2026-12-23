shader_type canvas_item;
render_mode blend_premul_alpha;

// 3D 로 지어 빛까지 구운 방 그림(tools/bake 가 만들고 scripts/gfx/BakedRoom.gd 가 단다).
//   TEXTURE  = 화면 색의 제곱근. 어두운 색이 압축에 뭉개지지 않게 펴 둔 것이라 제곱해서 쓴다. 투명한 곳도 가까운 색으로 채워 두었다.
//   body     = rg 법선, b 바탕색 밝기의 제곱근, a 깊이. 폭발과 총구의 빛(fx_light)이 이것을 읽어 굴곡을 따라 묻는다.
// 시차는 backdrop.gdshader 와 같은 방법으로 여기서 준다. 바닥 윗면의 띠는 줄마다 시차가 달라 원근이 맞는다.

#include "res://assets/shaders/fx_light.gdshaderinc"

uniform sampler2D body : filter_linear;
uniform bool has_body = false;
uniform vec2 anchor = vec2(640.0, 440.0);
uniform float par = 0.0;
uniform vec2 plane = vec2(0.0, 0.0);      // 바닥 띠일 때 x 바닥 높이, y 눈높이
uniform float near = 1.0;                 // 순간 빛을 받는 정도. 안개 너머의 먼 층은 거의 받지 않는다
uniform float beam = 0.0;                 // 0 보다 크면 안개 속 빛줄기이고 값은 얹는 몫이다. 더하기로 얹고 천천히 흐른다
uniform float show = 1.0;                 // 덮는 정도. 고장 난 등이 꺼진 그림을 잠깐씩 덮을 때 쓴다
uniform float drift = 0.0;                // 1 이면 먼 홀. 고인 안개가 천천히 흐른다
uniform sampler2D cloud_tex : repeat_enable, filter_linear;
uniform vec3 slab = vec3(0.0);            // 바닥판: x 윗면, y 아랫면, z 앞 끝의 깊이. 바닥 위에서 터진 빛은 이 판이 가린다
uniform vec4 pits = vec4(0.0);            // 바닥이 뚫린 구덩이 둘의 왼쪽과 오른쪽

uniform vec4 feet[12];                    // 바닥에 그림자를 드리우는 것: x 자리, y 바닥에서 뜬 높이, z 반너비, w 깊이의 반
uniform int feet_n = 0;

varying vec2 wp;
varying vec2 lp;
varying vec2 eye;

void vertex() {
	float k = plane.x > 0.0 ? max(plane.x - VERTEX.y, 0.0) / (plane.x - plane.y) : par;
	vec2 cam = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	lp = VERTEX;
	eye = cam;
	VERTEX += (inverse(MODEL_MATRIX) * vec4((cam - anchor) * k, 0.0, 0.0)).xy;
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

// 바닥 아래에서 위의 빛이 보이는 정도. 바닥판에 가리면 0, 구덩이의 쇠살 사이로는 반쯤 든다.
float under(vec3 at, vec3 l) {
	if (slab.x <= 0.0 || at.y <= slab.x + 1.0 || l.y >= slab.x || at.z > slab.z - 4.0) {
		return 1.0;
	}
	float run = 1.0 / (at.y - l.y);
	float x = mix(at.x, l.x, (at.y - slab.x) * run);
	float hole = max(smoothstep(-8.0, 8.0, min(x - pits.x, pits.y - x)), smoothstep(-8.0, 8.0, min(x - pits.z, pits.w - x)));
	float z = mix(at.z, l.z, max((at.y - slab.y) * run, 0.0));
	return max(smoothstep(slab.z - 10.0, slab.z + 26.0, z), hole * 0.5);
}

// 깊이까지 재는 순간 빛. 빛은 게임 면 앞에 떠 있고, 면은 제 깊이에 있다.
vec3 one_light(vec4 p, vec3 col, vec3 at, vec3 n, float gloss) {
	// 불덩이는 바닥에 붙은 점이 아니라 위로 부풀어 오른 덩어리다. 바닥에서 볼 때는 그만큼 높은 데서 비춘다.
	vec3 l = vec3(p.x, p.y - (plane.x > 0.0 ? p.w * 0.55 : 0.0), p.w * 0.42);
	vec3 d = l - at;
	float r2 = dot(d, d);
	float reach = p.z * 1.15;
	float cut = max(0.0, 1.0 - r2 / (reach * reach));
	if (cut <= 0.0) {
		return vec3(0.0);
	}
	d *= inversesqrt(r2);
	float fall = cut * cut * (reach * reach * 0.046) / (r2 + reach * reach * 0.012);
	float face = max(dot(n, d) + 0.06, 0.0) / 1.06;                 // 불덩이는 점이 아니라 덩어리라 빛이 조금 돌아 든다
	vec3 h = normalize(d + vec3(0.0, 0.0, 1.0));
	float shine = pow(max(dot(n, h), 0.0), 26.0) * gloss;
	return col * (fall * (face + shine * face) * under(at, l));
}

vec3 lights(vec3 at, vec3 n, float gloss) {
	vec3 sum = one_light(fxl_p0, fxl_c0.rgb, at, n, gloss);
	sum += one_light(fxl_p1, fxl_c1.rgb, at, n, gloss);
	sum += one_light(fxl_p2, fxl_c2.rgb, at, n, gloss);
	sum += one_light(fxl_p3, fxl_c3.rgb, at, n, gloss);
	sum += one_light(fxl_p4, fxl_c4.rgb, at, n, gloss);
	sum += one_light(fxl_p5, fxl_c5.rgb, at, n, gloss);
	return sum;
}

// 안개가 머금은 순간 빛. 폭발 둘레의 공기가 함께 달아오른다.
vec3 one_glow(vec4 p, vec3 col, vec2 at) {
	vec2 d = (p.xy - at) / max(p.z * 0.62, 1.0);
	return col * exp(-3.2 * dot(d, d));
}

// 빛줄기 속에 떠다니는 먼지 알갱이
float motes(vec2 p, float cell, float t) {
	vec2 q = p / cell + vec2(0.05, 0.035) * t;
	vec2 c = floor(q);
	vec3 h = fract(sin(vec3(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)), dot(c, vec2(419.2, 371.9)))) * 43758.5453);
	vec2 at = 0.18 + 0.64 * h.xy + 0.12 * sin(t * (0.25 + 0.5 * h.z) + h.yx * 6.28);
	float d = length(q - c - at) * cell;
	return smoothstep(1.15, 0.1, d) * step(0.45, h.z) * (0.55 + 0.45 * sin(t * (0.7 + h.x) + h.y * 6.28));
}

// 바닥 윗면에 지는 그림자. 화면의 줄에서 깊이를 되짚어 바닥 위의 자리를 찾는다. 높이 뜰수록 넓고 옅다.
float cast(vec2 p) {
	float f = 1.0 - max(plane.x - lp.y, 0.0) / (plane.x - plane.y);
	float z = 1300.0 * (f - 1.0) / f;
	float x = eye.x + (p.x - eye.x) / f;
	float open = 1.0;
	for (int i = 0; i < feet_n; i++) {
		vec4 s = feet[i];
		float soft = 11.0 + s.y * 0.34;
		vec2 d = vec2(max(abs(x - s.x) - max(s.z - 9.0, 0.0), 0.0), max(abs(z + s.w) - s.w, 0.0)) / soft;
		open *= 1.0 - 0.78 * exp(-1.6 * dot(d, d)) / (1.0 + s.y * 0.022);
	}
	return open;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float a = t.a * show;
	vec3 c = t.rgb * t.rgb;
	if (feet_n > 0) {
		c *= cast(wp);
	}
	if (beam > 0.0) {
		// 빛줄기 안에서 먼지가 천천히 흐른다.
		vec2 u = lp * vec2(0.0016, 0.0022);
		float n = texture(cloud_tex, u + vec2(TIME * 0.006, TIME * 0.004)).r * 0.6 + texture(cloud_tex, u * 2.7 - vec2(TIME * 0.009, TIME * 0.003)).r * 0.4;
		c *= 0.70 + 0.60 * n;
		float lit = max(c.r, max(c.g, c.b));
		if (lit > 0.03) {
			c *= 1.0 + 2.6 * smoothstep(0.03, 0.22, lit) * (motes(lp, 46.0, TIME) + 0.6 * motes(lp + 17.0, 31.0, TIME * 1.3));
		}
		c *= beam;
		a = max(c.r, max(c.g, c.b));
	} else if (has_body && fxl_p0.z > 1.0 && near > 0.0 && a > 0.002) {
		vec4 b = texture(body, UV);
		vec3 n = vec3(b.rg * 2.0 - 1.0, 0.0);
		n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
		n = normalize(vec3(n.xy * 1.7, n.z));                      // 번쩍이는 동안에는 굴곡을 조금 세워 보여 준다
		float z = b.a * 340.0 - 300.0;
		// 굴곡 그림은 반 크기라 잔 결이 없다. 화면 색에서 둘레보다 밝고 어두운 만큼을 되찾아 바탕색에 곱한다.
		vec2 e = 1.5 / vec2(textureSize(TEXTURE, 0));
		vec3 ring = texture(TEXTURE, UV + e).rgb + texture(TEXTURE, UV - e).rgb + texture(TEXTURE, UV + vec2(e.x, -e.y)).rgb + texture(TEXTURE, UV + vec2(-e.x, e.y)).rgb;
		float grain = (dot(t.rgb, vec3(0.3, 0.6, 0.1)) + 0.02) / (dot(ring, vec3(0.075, 0.15, 0.025)) + 0.02);
		float alb = b.b * b.b * clamp(grain * grain * grain * grain, 0.45, 2.0);
		vec3 at = vec3(wp, z);
		if (plane.x > 0.0) {
			at.y = plane.x;                                        // 바닥 윗면은 화면의 어느 줄이든 높이가 같다
		}
		// 화면 색을 선형 빛으로 되돌려 더한 다음 다시 화면 색으로 바꾼다(감마 2 로 어림한다).
		vec3 add = lights(at, n, 0.35) * (alb * near * (plane.x > 0.0 ? 2.6 : 1.25));
		add /= 1.0 + 0.9 * max(add.r, max(add.g, add.b));
		c = sqrt(c * c + add);
	}
	if (drift > 0.5) {
		vec2 u = lp * vec2(0.0011, 0.0019);
		float n = texture(cloud_tex, u + vec2(TIME * 0.0042, TIME * 0.0011)).r + texture(cloud_tex, u * 2.3 - vec2(TIME * 0.0060, 0.0)).r;
		c *= 0.88 + 0.24 * (n * 0.5);
		if (fxl_p0.z > 1.0) {
			vec3 g = one_glow(fxl_p0, fxl_c0.rgb, wp) + one_glow(fxl_p1, fxl_c1.rgb, wp) + one_glow(fxl_p2, fxl_c2.rgb, wp)
				+ one_glow(fxl_p3, fxl_c3.rgb, wp) + one_glow(fxl_p4, fxl_c4.rgb, wp) + one_glow(fxl_p5, fxl_c5.rgb, wp);
			g *= 0.13 * (0.5 + 0.5 * n);
			c += g / (1.0 + 2.0 * max(g.r, max(g.g, g.b))) * (1.0 - c);
		}
	}
	// 어두운 그라디언트가 층층이 끊겨 보이지 않게 반 단계짜리 잡음을 섞는다(색 깊이 8비트).
	float d = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	COLOR = beam > 0.0 ? vec4(c + d / 255.0, a) : vec4((c + d / 255.0) * a, a);
}
