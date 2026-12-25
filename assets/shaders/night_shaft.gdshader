shader_type canvas_item;
render_mode unshaded, blend_add;

// 창살로 떨어지는 빛줄기 가운데 요원이 걷는 면에 있는 몫(scripts/night/NightShafts.gd).
// 가장자리는 드러나고 숨는 경계이므로 거의 끊어 내고, 속에는 창살의 그늘이 결로 비친다. 바닥에 가까울수록 밝다.

uniform vec3 tone = vec3(1.0, 0.80, 0.52);
uniform float gain = 0.30;
uniform float foot = 600.0;                // 빛이 닿는 바닥의 높이
uniform vec2 brow = vec2(0.0);             // 요원의 줄에서 바닥의 앞 모서리까지 화면에서 내려가는 만큼. 빛의 밑동을 거기까지 늘인다
uniform float bars = 4.0;                  // 창살의 그늘이 몇 줄 지는가
uniform float flare = 0.0;                 // 요원이 이 빛 속을 지나는 동안 0 보다 커진다
uniform sampler2D cloud_tex : repeat_enable, filter_linear;

varying vec2 v_w;

void vertex() {
	VERTEX += brow * step(0.5, UV.y);
	v_w = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float off = abs(UV.x);                 // 1 이 빛줄기의 가장자리다
	float px = max(fwidth(UV.x), 0.001);
	float body = smoothstep(1.0 + max(0.05, px), 1.0 - max(0.07, px), off);
	float slat = 0.80 + 0.20 * smoothstep(0.10, 0.34, abs(fract((UV.x * 0.5 + 0.5) * (bars + 1.0) + 0.5) - 0.5) * 2.0);
	float up = clamp((foot - v_w.y) / 470.0, 0.0, 1.0);
	float fall = mix(1.0, 0.10, smoothstep(0.0, 1.0, sqrt(up)));
	float n = textureLod(cloud_tex, v_w * vec2(0.0021, 0.0027) + vec2(TIME * 0.010, TIME * -0.008), 0.0).r * 0.6
		+ textureLod(cloud_tex, v_w * vec2(0.0056, 0.0063) - vec2(TIME * 0.013, TIME * 0.007), 0.0).r * 0.4;
	float a = body * mix(slat, 1.0, smoothstep(0.25, 0.0, up) * 0.6) * fall * (0.62 + 0.76 * n) * gain * (1.0 + flare);
	COLOR = vec4(tone * (a * COLOR.a), 1.0);
}
