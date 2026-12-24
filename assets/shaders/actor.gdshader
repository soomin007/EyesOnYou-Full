shader_type canvas_item;
render_mode blend_premul_alpha;

// 인물 전용(scripts/gfx/ActorPainter.gd 가 만든 메시, scripts/gfx/ActorRig.gd 가 움직인다).
// 인물 하나가 메시 한 장이고 뼈대는 여기서 움직인다. 팔다리마다 노드를 두지 않으므로 인물 하나가 그리기 호출 하나다.
//   UV.x    = 뼈 번호. 100 을 더한 값은 테두리 두께(edge)만큼 바깥으로 밀리는 꼭짓점이다.
//   UV.y    = 가장자리 부드러움(aa)만큼 바깥(+1)이나 안쪽(-1)으로 미는 양
//   CUSTOM0 = 바탕색
//   CUSTOM1 = xy 바깥쪽 방향(법선), z 스스로 빛나는 정도, w 종류(아래 KIND)
// CUSTOM 은 꼭 실수형(RGBA_FLOAT)으로 보낸다. GL Compatibility 의 2D 메시는 바이트형이면 첫 성분만 전달된다(4.6.1 에서 확인).
// 정점 COLOR 는 흰색으로 채워 둔다. 그러면 vertex() 의 COLOR 가 노드와 부모의 modulate 만 담고 있어서,
// 1 보다 큰 modulate(피격, 발사 예고)를 "그 색으로 번쩍임"으로 바꿔 그릴 수 있다.
//
// 종류(KIND): 0 몸, 1~4 채널을 따라 켜지고 꺼지는 등, 10 실루엣 테두리, 20 늘 켜진 빛, 21~24 채널을 따르는 빛

#include "res://assets/shaders/fx_light.gdshaderinc"

uniform vec4 bones[24];                            // xy = 회전과 크기(cos * s, sin * s), zw = 이동
uniform vec4 root = vec4(1.0, 1.0, 0.0, 0.0);      // 발밑 기준 눌림 배율(xy)과 이동(zw)
uniform vec4 chan = vec4(1.0);                     // 빛 채널 네 개의 밝기
uniform float aa = 0.5;                            // 가장자리를 부드럽게 하는 폭(화면 한 픽셀쯤)
uniform float edge = 0.75;                         // 테두리 두께
uniform float halo = 0.5;                          // 테두리 바깥으로 번지는 폭. 정예는 넓혀서 빛무리로 쓴다
uniform vec4 edge_col : source_color = vec4(0.02, 0.03, 0.05, 0.92);
uniform float edge_glow = 0.0;                     // 1 이면 테두리가 스스로 빛난다(정예)
uniform vec3 key_col : source_color = vec3(1.0, 0.975, 0.92);
uniform vec3 shade_col : source_color = vec3(0.50, 0.555, 0.69);
uniform vec4 rim_col : source_color = vec4(0.66, 0.82, 1.0, 0.55);
uniform vec4 lamp_tint = vec4(0.0);                // a 만큼 눈과 늘 켜진 빛을 rgb 로 바꾼다(정예는 눈빛이 보라)
uniform float gild = 0.0;                          // 황금 개체. 밝기 단계는 남기고 색만 금으로
uniform vec4 solid = vec4(0.0);                    // a 만큼 rgb 한 색으로 덮는다(잔상, 쓰러진 뒤 어두워짐)
uniform float fade = 1.0;
uniform float flash_gain = 1.0;                    // 1 을 넘는 modulate 를 번쩍임으로 바꾸는 세기
uniform vec2 slot = vec2(-1000000.0, 1000000.0);   // 벽의 구멍으로 보이는 가로의 자리(월드). 그 밖은 벽에 가린다
uniform float glitch = 0.0;                        // 가로줄이 어긋나고 붉게 번지는 정도(거짓 모습)
uniform float weave = 0.0;                          // 가로줄로 성기게 짜인 정도. 실물이 아니라 그려 낸 그림일 때 쓴다(라이벌)
uniform float tall = 56.0;                         // 키. 발쪽을 어둡게 가라앉히는 기준

varying vec4 v_col;
varying vec4 v_mat;
varying vec4 v_mod;
varying vec2 v_p;
varying vec2 v_w;                                  // 월드 자리(순간 빛의 거리를 잰다)

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void vertex() {
	float far = step(99.5, UV.x);
	vec4 b = bones[int(UV.x - far * 100.0 + 0.5)];
	vec2 n = CUSTOM1.xy;
	vec2 p = vec2(VERTEX.x * b.x - VERTEX.y * b.y, VERTEX.x * b.y + VERTEX.y * b.x) + b.zw;
	float s = max(length(b.xy), 0.0001);
	n = vec2(n.x * b.x - n.y * b.y, n.x * b.y + n.y * b.x) / s;
	float soft = UV.y * (far > 0.5 && UV.y > 0.0 ? halo : aa);
	p += n * (far * edge + soft) * step(0.001, length(b.xy));
	v_p = p;
	if (glitch > 0.0) {
		float row = floor(p.y / 5.0);
		float beat = floor(TIME * 14.0);
		p.x += (hash1(row + beat * 7.0) - 0.5) * 16.0 * glitch * step(0.5, hash1(row * 3.1 + beat));
	}
	VERTEX = p * root.xy + root.zw;
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_col = CUSTOM0;
	// 좌우로 뒤집힌 인물도 빛은 늘 같은 쪽에서 받게, 법선을 화면 기준으로 돌린다.
	vec2 nw = (MODEL_MATRIX * vec4(n * root.xy, 0.0, 0.0)).xy;
	v_mat = vec4(nw / max(length(nw), 0.0001) * length(n), CUSTOM1.z, CUSTOM1.w);
	v_mod = COLOR;
}

void fragment() {
	float kind = v_mat.w;
	float a = v_col.a * v_mod.a * fade;
	// 1 을 넘는 modulate 는 밝기 배수가 아니라 섞는 색이다. 어두운 몸도 확실히 번쩍인다.
	float peak = max(max(v_mod.r, v_mod.g), max(v_mod.b, 1.0));
	vec3 hue = v_mod.rgb / peak;
	float flash = clamp((peak - 1.0) * 1.15, 0.0, 0.82) * flash_gain;
	vec4 o;
	if (kind > 19.5) {
		float lv = kind > 20.5 ? chan[int(kind - 20.5)] : 1.0;
		vec3 g = kind > 20.5 ? v_col.rgb : mix(v_col.rgb, lamp_tint.rgb * max(v_col.r, max(v_col.g, v_col.b)), lamp_tint.a);
		o = vec4(g * a * lv * (1.0 - solid.a), 0.0);
	} else if (kind > 9.5) {
		vec3 e = mix(edge_col.rgb, hue, flash * 0.35);
		float ea = edge_col.a * a;
		o = vec4(mix(e, solid.rgb, solid.a) * ea, ea * (1.0 - 0.6 * edge_glow));
	} else {
		vec2 n = v_mat.xy;
		float nl = min(dot(n, n), 1.0);
		vec3 nn = vec3(n, sqrt(1.0 - nl));
		float d = dot(nn, vec3(-0.40, -0.76, 0.51));
		float hi = smoothstep(0.56, 0.71, d);
		float lo = 1.0 - smoothstep(-0.14, 0.12, d);
		vec3 base = v_col.rgb;
		float e = clamp(v_mat.z, 0.0, 1.0);
		if (kind < 0.5) base = mix(base, lamp_tint.rgb, lamp_tint.a * step(0.9, e) * smoothstep(0.0, 0.25, max(base.r, max(base.g, base.b)) - min(base.r, min(base.g, base.b))));
		vec3 c = base * mix(vec3(1.0), shade_col, lo * 0.92);
		// 밝은 면은 바탕색을 키우기만 하지 않고 빛 색을 섞는다. 붉은 옷도 흑백으로 바꿨을 때 벽보다 밝게 남는다.
		c = mix(c * (1.0 + 0.24 * hi), key_col, 0.17 * hi);
		// 몸 위쪽 가장자리에 걸리는 하늘빛. 어두운 곳에서 윤곽을 배경과 떼어 놓는다.
		float rim = smoothstep(0.62, 0.95, sqrt(nl)) * smoothstep(0.15, 0.85, dot(n, vec2(0.34, -0.94)));
		c += rim_col.rgb * rim_col.a * rim * (0.35 + 0.65 * base);
		// 어두운 장비가 어두운 배경에 묻히지 않게 가장자리 전체에 아주 옅은 빛을 남긴다.
		c += rim_col.rgb * 0.11 * smoothstep(0.55, 0.95, nl);
		// 발쪽은 빛이 덜 든다.
		c *= mix(0.84, 1.0, smoothstep(0.0, 0.45, -v_p.y / tall));
		if (gild > 0.0) {
			float l = dot(c, vec3(0.34, 0.50, 0.16));
			vec3 gold = mix(vec3(0.24, 0.12, 0.02), vec3(0.92, 0.62, 0.14), smoothstep(0.05, 0.45, l));
			gold = mix(gold, vec3(1.0, 0.93, 0.62), smoothstep(0.42, 0.85, l));
			float sweep = fract((v_p.x + v_p.y * 0.45) / 90.0 - TIME * 0.42);
			gold += vec3(1.0, 0.92, 0.6) * 0.55 * smoothstep(0.05, 0.0, abs(sweep - 0.5));
			c = mix(c, gold, gild);
		}
		// 폭발과 총구의 빛. 빛이 오는 쪽 면만 밝아진다.
		vec3 add = (base * 0.34 + 0.025) * fx_light(v_w, nn, 0.2);
		c += add / (1.0 + 0.9 * max(add.r, max(add.g, add.b)));
		c = mix(c, base, e);
		if (kind > 0.5) {
			c = mix(base * 0.28, c, clamp(chan[int(kind - 0.5)], 0.0, 1.0));
		}
		c = mix(c * min(v_mod.rgb, vec3(1.0)), hue, flash);
		c = mix(c, solid.rgb, solid.a);
		o = vec4(c * a, a);
	}
	if (glitch > 0.0) {
		float cut = step(0.78, hash1(floor(v_p.y / 1.6) + floor(TIME * 17.0) * 3.0));
		o = mix(o, vec4(o.a * 1.0, o.a * 0.16, o.a * 0.26, o.a), glitch * 0.55 * cut) * (1.0 - 0.75 * glitch * step(0.86, hash1(floor(v_p.y / 2.2) * 1.7 + floor(TIME * 12.0))));
	}
	if (weave > 0.0) {
		// 투명도를 낮추는 대신 줄을 솎아 낸다. 겹친 부품이 서로 비쳐 보이지 않는다.
		float w = weave * 0.62;
		o *= smoothstep(w - 0.10, w + 0.10, abs(fract(v_p.y / 3.2 - TIME * 0.35) - 0.5) * 2.0);
	}
	COLOR = o * step(slot.x, v_w.x) * step(v_w.x, slot.y);
}
