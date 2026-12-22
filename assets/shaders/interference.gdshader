shader_type canvas_item;

// 전파 간섭. 이 네모 아래에 이미 그려진 화면을 다시 읽어, 줄이 어긋나고 색이 갈라진 옛 화면처럼 바꾼다.
// 라이벌처럼 "실물이 아니라 누군가 그려 낸 그림"인 것 위에 얹는다(scripts/gfx/actors/FalseVeilRig.gd).
// 번쩍이지 않는다. 어긋난 줄은 제자리에서 켜지고 꺼지는 대신 위에서 아래로 천천히 흘러간다.
// 바로 앞에 BackBufferCopy 를 두어야 지금까지 그린 화면을 읽는다.

uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float tear : hint_range(0.0, 1.0) = 0.0;      // 자리를 옮길 때처럼 크게 찢기는 정도
uniform vec4 tint : source_color = vec4(0.72, 0.42, 1.0, 1.0);
uniform vec2 size = vec2(150.0, 120.0);               // 이 네모의 크기(게임 픽셀)

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	vec2 p = (UV - 0.5) * size;
	// 가장자리로 갈수록 풀린다. 네모 자국이 남지 않게 한다.
	float mask = 1.0 - smoothstep(0.70, 1.0, length(p / (size * 0.5)));
	// 게임 픽셀 하나가 화면 UV 로 얼마인지. 카메라 배율이 달라도 어긋나는 폭이 같다.
	vec2 px = vec2(abs(dFdx(SCREEN_UV.x) / max(abs(dFdx(p.x)), 0.0001)), 0.0);
	float flow = p.y + TIME * 26.0;
	float row = floor(flow / 6.0);
	float gate = step(0.70 - 0.25 * tear, hash1(row));
	float shove = (hash1(row * 3.7 + 2.0) - 0.5) * gate;
	float off = shove * (9.0 * amount + 30.0 * tear) + sin(p.y * 0.21 + TIME * 3.1) * 1.1 * amount;
	// 위에서 아래로 훑고 지나가는 굵은 띠. 옛 화면의 동기 줄이다.
	float bar = smoothstep(0.10, 0.0, abs(fract(p.y / size.y + 0.5 - TIME * 0.33) - 0.5));
	off += bar * 5.0 * amount;
	float split = (1.6 + 2.2 * gate + 2.0 * bar) * amount + 3.0 * tear;
	vec4 here = texture(screen_tex, SCREEN_UV + px * off);
	float r = texture(screen_tex, SCREEN_UV + px * (off + split)).r;
	float b = texture(screen_tex, SCREEN_UV + px * (off - split)).b;
	vec3 c = vec3(r, here.g, b);
	float lum = dot(c, vec3(0.30, 0.50, 0.20));
	c = mix(c, tint.rgb * lum * 1.9, 0.30 * amount);
	c += tint.rgb * bar * 0.10 * amount;
	COLOR = vec4(c, mask * clamp(amount * 3.0 + tear * 3.0, 0.0, 1.0));
}
