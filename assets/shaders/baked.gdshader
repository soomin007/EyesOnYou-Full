shader_type canvas_item;
render_mode blend_premul_alpha;

// 3D 로 지어 빛까지 구운 방 그림(tools/bake 가 만들고 scripts/gfx/BakedRoom.gd 가 단다).
//   TEXTURE  = 화면 색의 제곱근. 어두운 색이 압축에 뭉개지지 않게 펴 둔 것이라 제곱해서 쓴다. 투명한 곳도 가까운 색으로 채워 두었다.
//   body     = rg 법선, b 바탕색 밝기의 제곱근. 폭발과 총구의 빛(fx_light)이 이것을 읽어 굴곡을 따라 묻는다.
//   CUSTOM0  = x 시차, yzw 보이는지 가리는 값. 눈이 그 면의 앞쪽에 있을 때만 (yz, 눈) + w 가 0 보다 크다.
//   CUSTOM1  = x 표시(아래 상수들의 합), yz 접힌 방향으로 읽어도 되는 UV 의 처음과 끝, w 얹는 몫
//
// 원근은 꼭짓점마다 제 깊이의 시차를 주어 맞춘다. 앞면은 네 꼭짓점이 같은 깊이라 밀리기만 하고, 옆면과 윗면은 앞 모서리와 뒤 모서리가
// 다르게 밀려 카메라가 지나갈 때 열리고 닫힌다. 평면은 눈이 옮겨 가도 늘고 기울기만 하므로 이렇게 놓은 면은 진짜 원근과 똑같다.

#include "res://assets/shaders/night_shaft.gdshaderinc"
#include "res://assets/shaders/fx_light.gdshaderinc"
#include "res://assets/shaders/night_panels.gdshaderinc"

const int FLOOR = 1;                      // 사람이 딛는 바닥. 발밑 그림자를 받는다
const int FAR = 2;                        // 먼 홀. 고인 안개가 천천히 흐른다
const int THIN_X = 4;                     // 가로로 접힌 면. 비스듬히 볼 때 가로로 여러 번 읽는다
const int THIN_Y = 8;                     // 세로로 접힌 면
const int ADD = 16;                       // 더하는 빛
const int BEAM = 32;                      // 안개 속 빛줄기. 먼지가 흐른다
const int WAVE = 64;                      // 물의 윗면. 되비친 것이 물결에 흔들린다
const int FALL = 128;                     // 떨어지는 물. 흰 결이 아래로 흐른다
const int LIT = 256;                      // 켜고 끄는 등이 켜졌을 때의 그림. 꺼진 그림 바로 위에 얹혀 있다가 등이 켜지는 만큼 드러난다
const int DIM = 512;                      // 켜진 그림에 제 눈부심이 따로 있는 꺼진 그림의 눈부심. 등이 켜지는 만큼 물러난다

const float CALM_FLAT = 0.45;             // calm 이 1 일 때 잔무늬의 대비에서 덜어 내는 몫
const float CALM_HIGH = 2.2;              // 밝은 곳을 누르는 세기
const float CALM_GREY = 0.12;             // 채도에서 덜어 내는 몫

const float EYE_D = 1300.0;               // 눈이 게임 면에서 떨어진 거리
const float EYE_UP = 190.0;               // 눈이 화면 가운데보다 높은 만큼

uniform sampler2D body : filter_linear;
uniform sampler2D cloud_tex : repeat_enable, filter_linear;
uniform vec3 slab = vec3(0.0);            // 바닥판: x 윗면, y 아랫면, z 앞 끝의 깊이. 바닥 위에서 터진 빛은 이 판이 가린다
uniform vec4 feet[12];                    // 바닥에 그림자를 드리우는 것: x 자리, y 바닥에서 뜬 높이, z 반너비, w 깊이의 반. w 가 음수면 그만큼 뒤에 서 있는 사람이다
uniform int feet_n = 0;
uniform vec4 bulk = vec4(0.0);            // 바닥 위를 지나는 큰 덩어리(열차): x 왼쪽 끝, y 오른쪽 끝, z 뒤의 깊이, w 앞의 깊이. x 와 y 가 같으면 없다
uniform vec4 glim[4];                     // 물에 되비쳐 벽에 어른거리는 빛: xyz 물의 자리, w 번지는 거리
uniform vec4 glim_col[4];                 // 그 빛의 색. w 가 1 이면 잔잔한 물의 그물 무늬(caustic)로 그린다
uniform int glim_n = 0;
uniform float flood = 1000000.0;          // 차오른 물의 수면 높이. 떨어지는 물은 여기서 끝난다
global uniform float lights_out;          // 방의 불이 꺼진 정도(0~1)
global uniform float view_lift;           // 폰에서 멈춘 방을 위로 올려 보여 주는 만큼(Stage._fit_arena_camera). 눈은 그대로 두고 화면만 옮긴다
uniform vec4 lit_box = vec4(0.0);         // 불이 꺼져도 켜져 있는 자리(비상 전원으로 도는 출구). 가운데 x, y 와 반너비, 반높이
// 어두운 방에서 켜져 있는 등과 손전등(scripts/stage/StageNight.gd). 이 빛이 드는 자리만 구운 그림이 제 색으로 보인다.
uniform vec4 lamp_at[6];                  // xy 등의 자리, z 바닥에 고인 빛의 반너비, w 그 바닥의 높이
uniform float lamp_on[6];                 // 켜진 정도(0~1)
uniform int lamp_n = 0;
uniform vec4 ember_at[4];                 // 불이 꺼져도 옅게 남는 벽등(방 파일의 rig()["embers"]): xy 유리의 자리, z 그 등이 비추는 바닥의 높이, w 바닥에 번진 빛의 반너비
uniform float ember_on[4];                // 그 등이 남는 정도(0~1)
uniform int ember_n = 0;
uniform vec4 torch_at[6];                 // xy 손전등의 자리, z 위아래로 기운 각, w 비추는 쪽(-1 이나 1)
uniform vec4 torch_near[6];               // 빛줄기를 여덟 갈래로 나눠 갈래마다 빛이 닿는 거리
uniform vec4 torch_far[6];
uniform float torch_on[6];
uniform int torch_n = 0;
uniform vec3 relit_tint = vec3(1.16, 1.06, 0.90);   // 등과 손전등이 비춘 자리의 색
uniform float calm = 0.0;                 // 뒤로 물러난 면을 가라앉히는 세기. 0 이면 구운 그대로, 1 이 보통이다
uniform sampler2D calm_tex : filter_linear, repeat_disable;      // 둘레의 평균색(제곱근). 깊이 넷을 위에서 아래로 쌓았다(tools/bake/calm.py)
uniform vec4 calm_box[4];                 // 깊이마다 그 그림이 덮는 자리: x, y, 1/너비, 1/높이
uniform vec3 calm_cut = vec3(-130.0, -330.0, -800.0);            // 깊이를 나누는 z
uniform float calm_row = 0.25;            // 평균색 그림에서 한 칸의 높이. 켜고 끄는 등이 있는 방은 켜진 모습의 넷을 더 쌓아 8분의 1 이다
uniform float bulb_x[6];                  // 게임이 켜고 끄는 등의 x(방 파일의 rig()["bulbs"], scripts/gfx/BakedRoom.gd 의 bulbs)
uniform float bulb_on[6];                 // 등마다의 밝기(0~1)
uniform int bulb_n = 0;
uniform vec3 bulb_how = vec3(0.0, 1.0, 1.0);                     // x 켜진 그림이 드러나기 시작하는 자리, y 거기서부터 다 드러날 때까지의 너비, z 등 하나가 맡는 거리
uniform vec3 calm_soft = vec3(0.0);       // 나눈 자리를 사이에 두고 두 칸을 섞는 반 폭. 0 이면 딱 잘라 나눈다. 뒤로 뻗은 바닥이나 옆벽에 금이 보이는 방에만 적혀 있다

// 꼭짓점에서 화소로 넘기는 값은 넷씩 묶는다(tools/shader_rows.py)
varying vec4 v_wl;
#define wp v_wl.xy                        // 화면에 보이는 자리
#define lp v_wl.zw                        // 그림 속의 자리
varying vec4 v_ep;
#define eye v_ep.xy
#define par v_ep.z
#define shown v_ep.w                      // LIT 와 DIM 이 비치는 몫
varying flat vec4 how;
varying flat vec2 v_fm;
#define fade v_fm.x                       // 연출이 그림을 흐릴 때의 몫(노드의 modulate 알파). 방에 놓인 그림은 늘 1 이다
#define mirror v_fm.y                     // 노드를 좌우로 뒤집었으면 -1(왼쪽으로 달리는 열차). 굴곡도 함께 뒤집어야 빛이 맞는 쪽에서 든다

// 자리 x 가 켜진 모습에 얼마나 가까운가. 켜진 그림은 등을 모두 켜고 구웠으므로, 하나씩 켜질 때는 가까운 등의 밝기를 더 많이 따른다.
// tools/bake/bake.py 의 bulbs 와 같은 셈이다.
float bulbs(float x) {
	float sum = 0.0;
	float all = 0.00001;
	for (int i = 0; i < bulb_n; i++) {
		float d = (x - bulb_x[i]) / bulb_how.z;
		float near = 1.0 / ((1.0 + d * d) * (1.0 + d * d));
		sum += near * bulb_on[i];
		all += near;
	}
	return sum / all * smoothstep(bulb_how.x, bulb_how.x + bulb_how.y, x);
}

// 켜진 등이 하나도 없으면 켜진 그림은 그리지 않는다.
bool all_dark() {
	for (int i = 0; i < bulb_n; i++) {
		if (bulb_on[i] > 0.0) {
			return false;
		}
	}
	return true;
}

void vertex() {
	vec2 cam = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	eye = cam - vec2(0.0, EYE_UP + view_lift);
	vec2 rel = eye - MODEL_MATRIX[3].xy;
	par = CUSTOM0.x;
	how = CUSTOM1;
	fade = COLOR.a;
	lp = VERTEX;
	mirror = MODEL_MATRIX[0].x < 0.0 ? -1.0 : 1.0;
	int f = int(CUSTOM1.x + 0.5);
	if (dot(CUSTOM0.yz, vec2(rel.x * mirror, rel.y)) + CUSTOM0.w > 0.0 && !((f & LIT) != 0 && all_dark())) {
		VERTEX += (inverse(MODEL_MATRIX) * vec4(rel * par, 0.0, 0.0)).xy;
	} else {
		VERTEX = vec2(0.0);                   // 뒤집힌 면은 한 점으로 접어 버린다
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	shown = 1.0;
	if ((f & (LIT | DIM)) != 0) {
		shown = bulbs(eye.x + (wp.x - eye.x) / (1.0 - par));
		shown = (f & DIM) != 0 ? 1.0 - shown : shown;
	}
}

// 바닥 아래에서 위의 빛이 보이는 정도. 바닥판에 가리면 0 이다.
float under(vec3 at, vec3 l) {
	if (slab.x <= 0.0 || at.y <= slab.x + 1.0 || l.y >= slab.x || at.z > slab.z - 4.0) {
		return 1.0;
	}
	float z = mix(at.z, l.z, max((at.y - slab.y) / (at.y - l.y), 0.0));
	return smoothstep(slab.z - 10.0, slab.z + 26.0, z);
}

// 깊이까지 재는 순간 빛. 빛은 게임 면 앞에 떠 있고, 면은 3D 의 제자리에 있다.
vec3 one_light(vec4 p, vec3 col, vec3 at, vec3 n, float lift) {
	vec3 l = vec3(p.x, p.y - p.w * lift, p.w * 0.42);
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
	float shine = pow(max(dot(n, h), 0.0), 26.0) * 0.35;
	return col * (fall * (face + shine * face) * under(at, l));
}

vec3 lights(vec3 at, vec3 n, float lift) {
	vec3 sum = one_light(fxl_p0, fxl_c0.rgb, at, n, lift);
	sum += one_light(fxl_p1, fxl_c1.rgb, at, n, lift);
	sum += one_light(fxl_p2, fxl_c2.rgb, at, n, lift);
	sum += one_light(fxl_p3, fxl_c3.rgb, at, n, lift);
	sum += one_light(fxl_p4, fxl_c4.rgb, at, n, lift);
	sum += one_light(fxl_p5, fxl_c5.rgb, at, n, lift);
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

// 잔잔한 물이 빛을 모아 천장에 만드는 그물. 휘어 놓은 격자 둘을 겹치면 가는 줄 사이가 부드럽게 비고 줄이 만나는 데가 밝게 맺힌다.
float mesh_of(vec2 p, float t) {
	vec2 q = p + 0.62 * vec2(sin(p.y * 1.31 + t * 0.7), cos(p.x * 1.17 - t * 0.6)) + 0.30 * vec2(sin(p.y * 2.7 - p.x * 0.9 + t * 1.1), cos(p.x * 2.3 + p.y * 1.1 - t * 0.9));
	q += 0.42 * vec2(sin(q.y * 1.9 - t), cos(q.x * 2.1 + t * 0.8));
	vec2 a = abs(sin(q));
	return min(a.x, a.y);
}
float caustic(vec2 p, float t) {
	float a = max(1.0 - mesh_of(p * 0.052, t) * 1.9, 0.0);
	float b = max(1.0 - mesh_of(p * 0.027 + vec2(9.0, 1.7), 2.0 - t * 0.7) * 1.5, 0.0);
	return a * a * (0.25 + 1.3 * b) + 0.35 * b * b * b;
}

// 물에 되비쳐 벽에 어른거리는 빛. 서로 다르게 흐르는 두 결이 만나는 줄을 밝히면 그물 같은 무늬가 천천히 일렁인다. 물에서 멀수록 옅고, 수면 아래에는 없다.
// 물 쪽을 보지 않는 면에는 닿지 않는다. 물보다 앞에 선 벽의 앞면이나 그 앞의 방 속이 그렇다.
vec3 glimmer(vec3 at, vec2 uv) {
	vec3 sum = vec3(0.0);
	float still = -1.0;      // 그물 무늬는 물이 여럿이어도 한 번만 셈한다
	for (int i = 0; i < glim_n; i++) {
		vec3 d = at - glim[i].xyz;
		float far = dot(d, d) / (glim[i].w * glim[i].w);
		if (far < 1.0 && d.y < 0.0) {
			vec3 b = textureLod(body, uv, 0.0).rgb;
			vec3 n = vec3(b.rg * 2.0 - 1.0, 0.0);
			n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
			float face = smoothstep(-0.2, 0.06, -dot(n, normalize(d))) * smoothstep(0.22, 0.45, b.g);
			float line = 0.0;
			if (glim_col[i].w > 0.5) {
				if (still < 0.0) {      // 천장은 높이가 한결같으므로 깊이를 함께 넣어야 줄무늬가 아니라 그물이 된다. 빛을 비스듬히 받는 벽은 천장보다 옅다
					still = caustic(vec2(at.x + at.z * 0.35, at.y * 0.62 + at.z * 0.22), TIME * 0.9) * mix(0.5, 1.0, smoothstep(0.55, 1.0, b.g));
				}
				line = still;
			} else {
				vec2 u = vec2(at.x + at.z * 0.7, at.y * 0.62) * 0.0066;
				float v = textureLod(cloud_tex, u + vec2(TIME * 0.019, TIME * 0.012), 0.0).r - textureLod(cloud_tex, u * 1.27 + vec2(0.4 - TIME * 0.015, 0.1 + TIME * 0.017), 0.0).r;
				line = max(1.0 - abs(v) * 5.0, 0.0);
				line *= line;
			}
			sum += glim_col[i].rgb * (line * (1.0 - far) * (1.0 - far) * smoothstep(0.0, 26.0, -d.y) * face * b.b * b.b * 5.0);
		}
	}
	return sum;
}

// 등과 손전등이 이 자리를 밝히는 정도(0 어둠, 1 구운 그대로).
// 등의 빛은 갓에서 바닥으로 벌어지는 원뿔이다. 바닥에 고인 빛의 가장자리는 게임에서 드러나고 숨는 경계이므로 딱 끊는다.
// 바닥판의 앞면은 등을 등지고 있어서 모서리에만 빛이 스친다.
// 손전등은 깊이를 재지 않고 화면에 보이는 자리로 잰다. 제대로 재면 뒷벽에 닿기 전에 빛이 끝나 허공만 밝고, 벽마다 제 깊이에서 재면
// 벽에도 부채꼴이 따로 생겨 손전등이 둘로 보인다. 화면의 자리로 재면 공기 속의 빛줄기와 벽에 드는 빛이 한 부채꼴로 겹친다.
float relit(vec3 at) {
	float k = 0.0;
	for (int i = 0; i < lamp_n; i++) {
		vec4 l = lamp_at[i];
		float down = at.y - l.y;
		if (down > -6.0) {
			float h = clamp(down / max(l.w - l.y, 1.0), 0.0, 1.0);
			float wide = mix(13.0, l.z, h);
			float off = length(vec2(at.x - l.x, at.z * 1.05));
			float pool = smoothstep(wide + 3.0, wide - 5.0, off) * mix(1.0, 0.90, h);
			float side = (at.x - l.x) / (wide * 0.85 + 34.0);
			float near = 0.36 * exp(-side * side) * smoothstep(-6.0, 70.0, down) * exp(-max(-at.z - 120.0, 0.0) / 260.0);
			k = max(k, max(pool, near) * exp(-max(at.y - l.w, 0.0) / 13.0) * lamp_on[i]);
		}
	}
	for (int i = 0; i < torch_n; i++) {
		vec4 t = torch_at[i];
		vec2 d = vec2((wp.x - t.x) * t.w, wp.y - t.y);
		if (d.x > 0.0 || t.z > 1.0) {              // 거의 곧장 내려다보는 빛은 축의 뒤쪽까지 벌어진다
			float off = (atan(d.y, d.x) - t.z) / 0.27;
			if (abs(off) < 1.0) {
				float u = (off * 0.5 + 0.5) * 7.0;
				int g = min(int(u), 6);
				float a = g < 4 ? torch_near[i][g] : torch_far[i][g - 4];
				float b = g < 3 ? torch_near[i][g + 1] : torch_far[i][g - 3];
				float far = mix(a, b, u - float(g));
				float len = length(d);
				float lit = smoothstep(1.0, 0.72, abs(off)) * smoothstep(far + 12.0, far - 4.0, len) * (1.0 - 0.62 * clamp(len / 360.0, 0.0, 1.0));
				k = max(k, min(lit * exp(-max(-at.z - 200.0, 0.0) / 240.0) * torch_on[i], 1.0));
			}
		}
	}
	return k;
}

// 불이 꺼져도 옅게 남는 벽등이 비추는 정도(0~1). 갓 밑에서 바닥으로 벌어진다. 들어서면 들키는 빛(relit)과 달리 가장자리에 금을 긋지 않는다.
float embers(vec3 at) {
	float k = 0.0;
	for (int i = 0; i < ember_n; i++) {
		vec4 e = ember_at[i];
		float down = at.y - e.y;
		float side = (at.x - e.x) / mix(36.0, e.w, clamp(down / (e.z - e.y), 0.0, 1.0));
		k = max(k, exp(-side * side + min(down, 0.0) / 14.0 - max(at.y - e.z, 0.0) / 10.0) * ember_on[i]);
	}
	return k;
}

// 바닥에 지는 그림자. 높이 뜰수록 넓고 옅다.
float cast(vec3 at) {
	float open = 1.0;
	for (int i = 0; i < feet_n; i++) {
		vec4 s = feet[i];
		float soft = 11.0 + s.y * 0.34;
		vec2 d = vec2(max(abs(at.x - s.x) - max(s.z - 9.0, 0.0), 0.0), max(abs(at.z + abs(s.w)) - (s.w < 0.0 ? 4.0 : s.w), 0.0)) / soft;
		open *= 1.0 - 0.78 * exp(-1.6 * dot(d, d)) / (1.0 + s.y * 0.022);
	}
	if (bulk.y > bulk.x) {
		open *= 1.0 - 0.84 * smoothstep(34.0, -10.0, max(bulk.x - at.x, at.x - bulk.y)) * smoothstep(18.0, -14.0, max(bulk.z - at.z, at.z - bulk.w));
	}
	return open;
}

// 그 깊이의 칸에서 읽은 둘레의 평균색
vec3 lump(int g, vec2 at) {
	vec2 q = clamp((at - calm_box[g].xy) * calm_box[g].zw, vec2(0.03), vec2(0.97));
	float row = float((int(how.x + 0.5) & LIT) != 0 ? g + 4 : g);
	return textureLod(calm_tex, vec2(q.x, (q.y + row) * calm_row), 0.0).rgb;
}

// 이 점의 둘레의 평균색. 칸이 바뀌는 깊이 가까이에서는 이웃한 칸과 섞어서, 뒤로 뻗은 면에 금이 가지 않게 한다. 두 번 읽는 것은 그 언저리뿐이다.
vec3 around(vec3 at) {
	int g = at.z > calm_cut.x ? 0 : (at.z > calm_cut.y ? 1 : (at.z > calm_cut.z ? 2 : 3));
	vec3 mean = lump(g, at.xy);
	int c = g == 3 ? 2 : g;                  // 가까운 쪽의 나눈 자리
	if (g == 1 || g == 2) {
		c = at.z - calm_cut[g] < calm_cut[g - 1] - at.z ? g : g - 1;
	}
	float off = at.z - calm_cut[c];
	if (abs(off) < calm_soft[c]) {
		float front = smoothstep(-calm_soft[c], calm_soft[c], off);
		mean = c == g ? mix(lump(g + 1, at.xy), mean, front) : mix(mean, lump(g - 1, at.xy), front);
	}
	return mean;
}

// 뒤로 물러난 면을 가라앉힌다. 색은 화면 색의 제곱근으로 주고받는다. 잔무늬의 대비를 줄이고(둘레의 평균 쪽으로 당긴다), 밝은 곳을 누르고,
// 채도를 조금 뺀다. 게임 면(z 0)에 있는 발판의 앞면은 그대로 두므로 딛는 자리와 인물이 배경보다 또렷하게 남는다.
vec3 settle(vec3 t, vec3 at) {
	float k = min(calm, 1.0) * smoothstep(18.0, 90.0, -at.z);
	if (k <= 0.0) {
		return t;
	}
	float more = max(calm - 1.0, 0.0) * k;                             // 설정에서 기본보다 더 낮춘 몫(0~1). 뭉개기보다 어둡게 물러나게 한다
	t = mix(t, around(at), CALM_FLAT * k + 0.15 * more);
	float l = dot(t, vec3(0.30, 0.59, 0.11));
	float over = max(l - 0.56, 0.0);
	t *= (l - over + over / (1.0 + CALM_HIGH * k * over)) / max(l, 0.001);
	t *= 1.0 - 0.17 * more;
	return mix(t, vec3(dot(t, vec3(0.30, 0.59, 0.11))), CALM_GREY * k + 0.18 * more);
}

void fragment() {
	int f = int(how.x + 0.5);
	vec2 size = vec2(textureSize(TEXTURE, 0));
	vec2 step_ = (f & THIN_X) != 0 ? vec2(dFdx(UV.x), 0.0) : vec2(0.0, dFdy(UV.y));
	vec3 at = vec3(eye + (wp - eye) / (1.0 - par), EYE_D - EYE_D / (1.0 - par));      // 이 점이 3D 에서 있는 자리
	vec2 uv = UV;
	float crest = 0.0;
	if ((f & WAVE) != 0) {
		// 두 물결이 엇갈려 흐른다. 되비친 그림을 옆으로 조금씩 밀어 가장자리가 갈라지게 하고, 두 결이 만나는 줄은 물결의 등처럼 밝힌다. 조각 둘레에 담아 둔 여백(4)보다 적게 민다.
		vec2 g = vec2(at.x * 0.0026, at.z * 0.0060);
		float a1 = textureLod(cloud_tex, g + vec2(TIME * -0.021, TIME * 0.026), 0.0).r;
		float a2 = textureLod(cloud_tex, g * vec2(2.3, 1.6) + vec2(TIME * -0.034, TIME * -0.047), 0.0).r;
		uv.x += clamp((a1 + a2 - 1.0) * 6.5, -3.4, 3.4) / size.x;
		crest = max(1.0 - abs(a1 - a2) * 7.0, 0.0);
		crest *= crest * smoothstep(0.42, 0.66, a1);
	}
	vec4 t;
	if ((f & (THIN_X | THIN_Y)) != 0) {
		// 거의 옆에서 보는 면은 좁은 폭에 그림이 몰려 자글거린다. 접힌 방향으로 여러 번 읽어 고르게 한다.
		float many = clamp(ceil(dot(abs(step_), size) * 0.5), 1.0, 6.0);
		t = vec4(0.0);
		for (float i = 0.0; i < many; i += 1.0) {
			vec2 u = uv + step_ * ((i + 0.5) / many - 0.5);
			if ((f & THIN_X) != 0) {
				u.x = clamp(u.x, how.y, how.z);
			} else {
				u.y = clamp(u.y, how.y, how.z);
			}
			t += textureLod(TEXTURE, u, 0.0);
		}
		t /= many;
	} else {
		t = texture(TEXTURE, UV);
	}
	float a = t.a;
	if (calm > 0.0 && (f & ADD) == 0) {
		t.rgb = settle(t.rgb, at);
	}
	vec3 c = t.rgb * t.rgb;
	if ((f & WAVE) != 0) {
		c = c * (0.90 + 1.10 * crest) + vec3(0.018, 0.024, 0.027) * crest;
	} else if ((f & FALL) != 0) {
		// 굵은 결과 가는 결이 다른 빠르기로 떨어진다
		float s = textureLod(cloud_tex, vec2(at.x * 0.019, at.y * 0.0042 - TIME * 0.52), 0.0).r + textureLod(cloud_tex, vec2(at.x * 0.031 + 0.37, at.y * 0.0076 - TIME * 0.83), 0.0).r;
		c *= max(0.4, 1.0 + (s - 1.0) * 1.1);
		// 물이 차오르면 물줄기는 새 수면에 부딪혀 희게 부서지고, 그 아래로는 거품이 되어 금세 흩어진다
		float deep = at.y - flood + (s - 1.0) * 9.0;
		if (deep > -9.0) {
			a *= 1.0 - smoothstep(4.0, 62.0, deep);
			c += (c * 0.7 + 0.06) * smoothstep(-9.0, -1.0, deep) * (1.0 - smoothstep(4.0, 20.0, deep));
		}
	}
	if ((f & ADD) != 0) {
		if ((f & BEAM) != 0) {
			// 빛줄기 안에서 먼지가 천천히 흐른다.
			vec2 u = lp * vec2(0.0016, 0.0022);
			float n = textureLod(cloud_tex, u + vec2(TIME * 0.006, TIME * 0.004), 0.0).r * 0.6 + textureLod(cloud_tex, u * 2.7 - vec2(TIME * 0.009, TIME * 0.003), 0.0).r * 0.4;
			c *= 0.70 + 0.60 * n;
			float lit = max(c.r, max(c.g, c.b));
			if (lit > 0.03) {
				c *= 1.0 + 2.6 / (1.0 + calm) * smoothstep(0.03, 0.22, lit) * (motes(lp, 46.0, TIME) + 0.6 * motes(lp + 17.0, 31.0, TIME * 1.3));
			}
		}
		c *= how.w * (1.0 - lights_out * (1.0 - (ember_n > 0 ? max(shaft_air, embers(at)) : shaft_air)));
		a = max(c.r, max(c.g, c.b));
	} else {
		float wet = 0.0;                               // 창살의 빛이 물에 되비쳐 어둠 속에서도 어른거리는 정도
		if (lights_out > 0.0) {
			// 켜져 있던 등과 그 빛이 사라지고, 어디선가 새어 드는 푸른 기운만 남는다
			vec2 q = max(abs(at.xy - lit_box.xy) - lit_box.zw, 0.0);
			float kept = lit_box.z > 0.0 ? 0.80 * exp(-dot(q, q) / 1400.0) : 0.0;
			if (ember_n > 0) {
				kept = max(kept, embers(at));
			}
			if (glass_n > 0) {
				vec3 glass;
				float dead = panel_dead(at, glass);
				c = mix(c, glass, dead);
			}
			float l = dot(c, vec3(0.30, 0.59, 0.11));
			vec3 bright = c;
			if (shaft_n > 0) {
				vec3 s = shafts(at, wp);
				bright = mix(bright, bright * s.z * vec3(1.06, 1.0, 0.88), s.x);
				kept = max(kept, max(s.x, s.y));
				wet = max(s.x, s.y);
			}
			if (lamp_n + torch_n > 0) {
				float k = relit(at);
				bright = mix(bright, bright * relit_tint, k);
				kept = max(kept, k);
			}
			if (panel_n > 0) {
				float k = panels(at);
				bright = mix(bright, c * vec3(0.92, 1.04, 1.14), k);
				kept = max(kept, k);
			}
			c = mix(bright, vec3(0.125, 0.155, 0.205) * min(l * 1.25 + 0.02, 0.55), lights_out * (1.0 - kept));
		}
		bool ground = (f & FLOOR) != 0;
		if (ground) {
			c *= cast(at);
		}
		float near = clamp(1.0 - (par - 0.17) * 6.0, 0.0, 1.0);        // 순간 빛을 받는 정도. 안개 너머의 먼 것은 거의 받지 않는다
		if (fxl_p0.z > 1.0 && near > 0.0 && a > 0.002) {
			vec3 b = textureLod(body, UV, 0.0).rgb;
			vec3 n = vec3(b.rg * 2.0 - 1.0, 0.0);
			n.x *= mirror;
			n.z = sqrt(max(0.0, 1.0 - dot(n.xy, n.xy)));
			float alb = b.b * b.b;
			if ((f & (THIN_X | THIN_Y)) == 0) {
				n = normalize(vec3(n.xy * 1.7, n.z));                  // 번쩍이는 동안에는 굴곡을 조금 세워 보여 준다
				// 굴곡 그림은 반 크기라 잔 결이 없다. 화면 색에서 둘레보다 밝고 어두운 만큼을 되찾아 바탕색에 곱한다.
				vec2 e = 1.5 / size;
				vec3 ring = textureLod(TEXTURE, UV + e, 0.0).rgb + textureLod(TEXTURE, UV - e, 0.0).rgb + textureLod(TEXTURE, UV + vec2(e.x, -e.y), 0.0).rgb + textureLod(TEXTURE, UV + vec2(-e.x, e.y), 0.0).rgb;
				float grain = (dot(t.rgb, vec3(0.3, 0.6, 0.1)) + 0.02) / (dot(ring, vec3(0.075, 0.15, 0.025)) + 0.02);
				alb *= clamp(grain * grain * grain * grain, 0.45, 2.0);
			}
			// 화면 색을 선형 빛으로 되돌려 더한 다음 다시 화면 색으로 바꾼다(감마 2 로 어림한다). 바닥에서 볼 때 불덩이는 바닥에 붙은 점이 아니라
			// 위로 부풀어 오른 덩어리이므로 그만큼 높은 데서 비춘다.
			vec3 add = lights(at, n, ground ? 0.55 : 0.0) * (alb * near * (ground ? 2.6 : 1.25));
			add /= 1.0 + 0.9 * max(add.r, max(add.g, add.b));
			c = sqrt(c * c + add);
		}
		if (glim_n > 0 && !ground && (f & (WAVE | FALL)) == 0) {
			c += glimmer(at, UV) * (1.0 - lights_out * (1.0 - wet));
		}
	}
	if ((f & FAR) != 0) {
		vec2 u = lp * vec2(0.0011, 0.0019);
		float n = textureLod(cloud_tex, u + vec2(TIME * 0.0042, TIME * 0.0011), 0.0).r + textureLod(cloud_tex, u * 2.3 - vec2(TIME * 0.0060, 0.0), 0.0).r;
		c *= 0.88 + 0.12 * n;
		if (fxl_p0.z > 1.0) {
			vec3 g = one_glow(fxl_p0, fxl_c0.rgb, wp) + one_glow(fxl_p1, fxl_c1.rgb, wp) + one_glow(fxl_p2, fxl_c2.rgb, wp)
				+ one_glow(fxl_p3, fxl_c3.rgb, wp) + one_glow(fxl_p4, fxl_c4.rgb, wp) + one_glow(fxl_p5, fxl_c5.rgb, wp);
			g *= 0.13 * (0.5 + 0.5 * n);
			c += g / (1.0 + 2.0 * max(g.r, max(g.g, g.b))) * (1.0 - c);
		}
	}
	// 어두운 그라디언트가 층층이 끊겨 보이지 않게 반 단계짜리 잡음을 섞는다(색 깊이 8비트).
	float d = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715)))) - 0.5;
	COLOR = ((f & ADD) != 0 ? vec4(c + d / 255.0, a) : vec4((c + d / 255.0) * a, a)) * fade;
	if ((f & (LIT | DIM)) != 0) {
		COLOR *= shown;
	}
}
