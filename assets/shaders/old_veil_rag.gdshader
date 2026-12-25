shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// 옛 VEIL 에게서 뜯겨 늘어진 천과 천장에 걸린 타래(scripts/gfx/OldVeil.gd). 곧게 구운 그림을 띠로 삼아 휜다.
// 살아 있는 두건의 자락, 방에 매달린 꺼진 두건들(OldVeilRoom, 메시 묶음 하나), 천장에서 내려온 천이 모두 이 셰이더다.
//   VERTEX  = 뿌리의 자리(px)
//   UV      = x 가로 자리(-1~1), y 뿌리에서 온 몫(0~1)
//   CUSTOM0 = 그림에서의 네모
//   CUSTOM1 = x 길이(px), y 반너비(px. 넓은 천의 왼쪽 반은 음수), z 옆으로 벌어지는 몫(바닥의 자락은 위의 천이 내려오는 길이 px), w 그림 한 장의 길이(px, 정수)에 제 난수(0~1)를 더한 것
//   COLOR   = r 밝기, g 종류(0 늘어짐, 1 천장으로 오름, 2 두건, 3 두건 앞에 늘어짐, 4 바닥에 퍼진 자락)를 4로 나눈 것, b 끝에 맺힌 빛, a 몇 번째 장에 내려오는가를 4로 나눈 것

#include "res://assets/shaders/old_veil_common.gdshaderinc"

uniform sampler2D sheet : filter_linear_mipmap, repeat_disable;
uniform vec4 pull = vec4(0.0);                           // 몸이 움직인 뒤 늦게 끌려오는 거리. xy 는 가운데, zw 는 끝
uniform float ground = 100000.0;                         // 바닥의 높이(월드 y). 넓은 천은 거기서 바닥의 자락으로 바뀌고, 가는 것은 옆으로 눕는다
uniform float roof = 0.0;                                // 천장의 높이(월드 y)
uniform vec4 lit = vec4(0.6, 0.0, 0.0, 1.0);             // 방의 빛, 타는 눈이 던지는 빛, 그림일 뿐인 정도, 남아 있는 정도
uniform vec4 show = vec4(1.0, 0.0, 0.0, 0.0);            // 천장에서 내려온 만큼(장마다), 꺼진 두건도 그리는가, 시계, 올을 타고 가는 빛의 자리

varying vec2 v_w;
varying vec4 v_st;                                       // 그림에서의 가로와 세로 자리, 남아 있는 정도, 바닥에 누운 정도
varying vec4 v_seat;
varying vec4 v_say;                                      // 밝기, 눈의 빛, 끝에 맺힌 빛, 종류
varying vec3 v_fx;
varying vec2 v_px;

void vertex() {
	float kind = floor(COLOR.g * 4.0 + 0.5);
	float len = CUSTOM1.x, own = fract(CUSTOM1.w), tile = floor(CUSTOM1.w), k = UV.y;
	vec2 here = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float tilt = pose.z + (show.y > 0.5 ? INSTANCE_CUSTOM.y : 0.0);
	float c = cos(tilt), s = sin(tilt);
	bool hangs = kind < 0.5 || (kind > 2.5 && kind < 3.5);
	// 고개를 돌리면 뿌리도 머리에 붙어 옮겨 간다. 타래는 정수리를 빙 둘러 걸려 있고, 늘어진 천은 목의 축을 따른다
	vec3 root = vec3(VERTEX, hangs ? 0.0 : sqrt(max(784.0 - VERTEX.x * VERTEX.x, 0.0)));
	vec2 p = VERTEX + (kind < 3.5 ? through(carried(root, swing(root.y))) - through(root) : vec2(0.0));
	p = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
	vec2 across = vec2(UV.x * CUSTOM1.y, 0.0);
	float broad = step(60.0, abs(CUSTOM1.y));             // 넓은 천
	float t = show.z;
	float wake = 0.0;
	v_st = vec4(UV.x * 0.5 + 0.5, k, show.y > 0.5 ? INSTANCE_CUSTOM.x : 1.0, 0.0);
	v_px = vec2(across.x, (k - 1.0) * len);
	if (hangs) {
		float free = pow(k, 1.3) * len / 200.0;
		// 고개를 돌리면 목에 걸린 넓은 천의 주름도 앞에서는 같은 쪽으로, 뒤에서는 반대쪽으로 밀렸다가 아래로 가며 풀린다
		float u = across.x / max(abs(CUSTOM1.y), 1.0);
		if (kind > 2.5) across.x *= mix(1.0, mix(0.82, 1.0, smoothstep(0.0, 0.32, k)), broad);      // 두건 밑에서 나와 벌어진다. 고개를 돌려도 윗단의 모서리가 옆으로 비어져 나오지 않는다
		across.x += abs(CUSTOM1.y) * pose.x * (kind > 2.5 ? 0.62 : -0.40) * (1.0 - u * u) * exp(-k * len / 105.0) * broad;
		v_st.y = 1.0 - (1.0 - k) * len / min(len, tile * 1.15);       // 그림보다 긴 천은 끝단만 제 비율로 두고 위쪽은 되풀이한다
		p += vec2(CUSTOM1.z * len * k, k * len);
		float ripple = across.x * 0.021 * broad;
		p.x += free * (4.5 * sin(t * 0.83 + own * 6.28 - k * 2.2 + ripple) + 2.2 * sin(t * 1.61 + own * 17.0 - k * 4.0 - ripple));
		p += mix(pull.xy, pull.zw, k) * free * (0.7 + 0.6 * own);
		p.y -= len * 1.04 * (1.0 - smoothstep(0.0, 1.0, clamp(show.x - COLOR.a * 4.0 + 1.0, 0.0, 1.0)));      // 장이 바뀌면 천장에서 미끄러져 내려온다
		// 바닥에 닿은 가는 것은 옆으로 눕고, 넓은 천은 바닥의 자락에 자리를 넘긴다
		float over = max(here.y + p.y - ground + 12.0 * own * (1.0 - broad), 0.0);
		float lie = smoothstep(0.0, 24.0, over), way = CUSTOM1.z + VERTEX.x * 0.01 >= 0.0 ? 1.0 : -1.0;
		v_st.w = lie;
		v_st.z *= 1.0 - broad * lie;
		p.y -= over;
		p.x += way * 0.92 * over * (1.0 - broad);
		across = mix(across, vec2(across.x * broad, across.x * 0.26 * way * (1.0 - broad)), lie);
	} else if (kind < 1.5) {
		float rise = max(here.y + p.y - roof, 40.0);
		p += vec2(CUSTOM1.z * 260.0 * k, -rise * k);
		p.x += sin(k * PI) * ((own - 0.5) * 46.0 + 5.0 * sin(t * 0.6 + own * 6.28)) + (1.0 - k) * k * 2.4 * pull.x;
		v_st.y = k * rise / tile;
		wake = exp(-pow((k * rise - show.w) / 90.0, 2.0));
	} else if (kind > 3.5) {
		p = vec2(VERTEX.x, ground + 4.0 - here.y - (1.0 - k) * len);
		v_st.z *= smoothstep(4.0, 44.0, here.y + CUSTOM1.z - ground);      // 위의 천이 바닥에 닿을 만큼 내려와 있을 때만 있다
	} else {
		p = VERTEX + across;
		v_px = p;
		p = vec2(c * p.x - s * p.y, s * p.x + c * p.y);
		if (show.y < 0.5) p = vec2(0.0);                 // 살아 있는 두건은 old_veil 이 따로 그린다
	}
	VERTEX = p + across * (kind < 1.5 || kind > 2.5 ? 1.0 : 0.0);
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_seat = CUSTOM0;
	float shade = COLOR.r * lit.x * (1.0 - 0.82 * lights_out);
	if (hangs) shade *= mix(kind > 2.5 ? 0.86 : 0.50, 1.0, smoothstep(0.0, 0.30, k)) * mix(1.0, 0.34, smoothstep(0.35, 1.0, k)) ;
	if ((kind > 0.5 && kind < 1.5) || COLOR.a > 0.1) shade *= smoothstep(roof + 30.0, roof + 330.0, v_w.y);      // 천장은 어둠에 잠겨 있다
	v_say = vec4(shade, lit.y * exp(-length(p - vec2(-14.0, 20.0)) / 46.0) + wake * step(1.0, show.w), COLOR.b, kind);
	v_fx = fx_light(v_w, vec3(0.0, 0.0, 1.0), 0.3) * COLOR.r;
}

void fragment() {
	float px = max(length(vec2(dFdx(v_w.x), dFdy(v_w.x))), 0.02);
	bool rope = v_say.w > 0.5 && v_say.w < 1.5;
	float along = rope ? abs(fract(v_st.y * 0.5) * 2.0 - 1.0)            // 거울처럼 뒤집어 이어 붙여 이은 자리가 없다
			: v_st.y < 0.12 && v_say.w < 0.5 ? 0.12 + 0.26 * abs(fract((0.12 - v_st.y) / 0.52 + 0.5) * 2.0 - 1.0) : v_st.y;
	vec2 uv = mix(v_seat.xy, v_seat.zw, vec2(v_st.x, clamp(along, 0.002, 0.998)));
	// 늘 조금 흐리게 읽는다. 올 하나하나보다 주름이 먼저 보여야 옆의 그림들과 한 그림체로 읽힌다
	vec4 l = texture(sheet, uv, 0.4 + 1.8 * v_st.w) * (v_say.w > 2.5 ? smoothstep(0.0, v_say.w > 3.5 ? 0.45 : 0.15, v_st.y) : 1.0);      // 앞에 걸친 천의 윗단은 목의 주름에 스며든다
	vec3 c = cloth(l) * (vec3(v_say.x) + v_fx * 0.10) + TONE * l.r * v_say.y + mix(TONE, vec3(1.0, 0.88, 1.0), 0.25) * l.r * swept(v_w);
	float a = l.a;
	if (v_say.w > 1.5 && v_say.w < 2.5) {                                  // 꺼진 두건의 텅 빈 얼굴
		float v = clamp((1.0 - length((v_px - vec2(0.0, -6.0)) / vec2(60.0, 62.4))) * 30.0, 0.0, 1.0);
		a += v * (1.0 - a);
	}
	// 몇 가닥의 끝에 맺힌 보라
	float bead = v_say.z * smoothstep(-24.0, -4.0, v_px.y);
	if (bead > 0.0) {
		float d = length(v_px - vec2(0.0, -7.0));
		c += TONE * bead * (smoothstep(2.6, 1.4, d) * 1.2 + 0.45 * exp(-d / 3.4));
	}
	vec2 w = weave(v_w.y, lit.z, px);
	c = mix(c, vec3(dot(c, vec3(0.3, 0.5, 0.2))) * vec3(0.95, 0.72, 1.45), lit.z * 0.45) * w.x;
	a *= w.y;
	COLOR = vec4(c, a) * (lit.w * v_st.z * over_decks(v_w));
}
