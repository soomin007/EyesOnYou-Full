shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

// 옛 VEIL 이 큰 공격을 시키는 순간 어긋나는 SENTINEL 의 몸(scripts/gfx/actors/HulkRig.gd 의 _tear). 몸 전체를 한 장으로 모아(canvas group) 그린 다음,
// 그 그림을 가로 띠로 잘라 옆으로 밀고 붉은빛과 푸른빛을 갈라놓는다. 덧그린 네모가 아니라 몸 자체가 어긋난다.
// 0.2초 남짓 한 번뿐이고 어긋난 모양은 그동안 세 번 바뀐다. 밝기는 거의 그대로라 번쩍이지 않는다.

uniform sampler2D body : hint_screen_texture, repeat_disable, filter_linear;      // 모아 둔 몸
uniform float amount : hint_range(0.0, 1.0) = 0.0;                                // 어긋난 정도
uniform float form = 0.0;                                                         // 어긋난 모양의 번호
uniform vec3 tint = vec3(0.66, 0.34, 1.0);                                        // 밀려난 띠에 드는 옛 VEIL 의 빛

float hash(float x) {
	return fract(sin(x * 127.1 + form * 311.7) * 43758.5453);
}

void fragment() {
	// 창의 크기가 달라도 같은 굵기로 잘리게 화면의 높이를 720 으로 놓고 센다
	vec2 one = vec2(SCREEN_PIXEL_SIZE.x / SCREEN_PIXEL_SIZE.y, 1.0) / 720.0;
	float y = SCREEN_UV.y * 720.0;
	float wide = floor(y / 23.0 + hash(3.0) * 9.0), thin = floor(y / 7.0 + hash(5.0) * 9.0);
	float big = step(0.42, hash(wide + 17.0)) * (hash(wide) * 2.0 - 1.0);
	float small = step(0.66, hash(thin + 41.0)) * (hash(thin + 7.0) * 2.0 - 1.0);
	float off = (big * 40.0 + small * 17.0) * amount;
	float gone = clamp(abs(off) / 20.0, 0.0, 1.0);
	float split = (2.5 + 6.5 * gone) * amount;
	vec2 at = SCREEN_UV + vec2(off * one.x, 0.0);
	vec4 mid = textureLod(body, at, 0.0);
	vec4 red = textureLod(body, at + vec2(split * one.x, 0.0), 0.0);
	vec4 blue = textureLod(body, at - vec2(split * one.x, 0.0), 0.0);
	vec3 c = vec3(red.r, mid.g, blue.b);
	float lum = dot(c, vec3(0.30, 0.50, 0.20));
	c = mix(c, tint * (lum * 1.7 + 0.05 * mid.a), 0.62 * gone * amount);
	COLOR = vec4(c, mid.a) * COLOR.a;
}
