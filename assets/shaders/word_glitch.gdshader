shader_type canvas_item;
render_mode unshaded;

// 아직 열리지 않은 이름을 가리는 글리치(ui/GlitchWord.gd). 글을 가로로 썰고 다시 토막 내어 서로 다른 자리로 옮기고, 색을 갈라 놓는다.
// 획은 그대로 남아 글이라는 것은 알아보지만 무슨 글인지는 읽을 수 없다.
// 토막마다 바뀌는 때가 달라서 한꺼번에 번쩍이지 않는다. 휘도를 뒤집지도 않는다(광과민 기준은 glitch.gdshader 와 같다).

uniform vec2 size = vec2(300.0, 60.0);        // 그림의 크기(px)
uniform float em = 32.0;                      // 글자의 크기(px)
uniform float tick = 0.0;                     // 시간. 1 이 지나는 동안 토막마다 한 번씩 바뀐다. 화면 효과를 끄면 멈춰 있다
uniform vec3 ink : source_color = vec3(0.64, 0.625, 0.60);
uniform vec3 left_hue : source_color = vec3(0.36, 0.84, 1.0);      // 왼쪽과 오른쪽으로 갈라져 나온 색. VEIL 둘의 색이다
uniform vec3 right_hue : source_color = vec3(0.66, 0.34, 1.0);

varying float shown;

void vertex() { shown = COLOR.a; }

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// 토막 하나가 지금 몇 번째 모양인가
float turn(vec2 id) { return floor(tick + hash(id + 9.0)); }

// 옮겨 온 자리가 그림의 밖이면 0
float inside(vec2 q) { return step(0.0, q.x) * step(q.x, 1.0) * step(0.0, q.y) * step(q.y, 1.0); }

void fragment() {
	vec2 p = UV * size;
	float tall = em * 0.17;                                   // 띠의 높이. 글자 하나에 여섯 줄쯤이다
	float band = floor(p.y / tall);
	float wide = em * (0.9 + 1.5 * hash(vec2(band, 1.7)));    // 띠마다 토막의 길이가 다르다
	vec2 id = vec2(band, floor((p.x + em * 2.0 * hash(vec2(band, 4.1))) / wide));
	float n = turn(id);
	vec2 off = vec2(hash(id + vec2(n, 0.3)) - 0.5, hash(id + vec2(0.7, n)) - 0.5) * vec2(em * 2.6, em * 0.62);
	vec2 from = (p + off) / size;
	vec2 part = vec2(em * (0.045 + 0.075 * hash(id + vec2(n, 5.0))) / size.x, 0.0);      // 색이 갈라진 폭
	float mid = texture(TEXTURE, from).r * inside(from);
	float lft = texture(TEXTURE, from + part).r * inside(from + part);
	float rgt = texture(TEXTURE, from - part).r * inside(from - part);
	// 자료가 깨진 칸. 띠의 높이와 같은 네모로 차거나 비어 있다
	vec2 cell = vec2(floor(p.x / (em * 0.26)), band);
	float luck = hash(cell + vec2(turn(cell + 20.0) * 3.0, 2.0));
	float near_ = smoothstep(0.0, em * 0.5, p.x - em * 0.35) * smoothstep(0.0, em * 0.5, size.x - em * 0.35 - p.x)
		* step(size.y * 0.5 - em * 0.52, p.y) * step(p.y, size.y * 0.5 + em * 0.52);
	float full = step(0.90, luck) * near_;
	float gone = 1.0 - step(luck, 0.09);
	vec3 c = ink * mid + left_hue * lft * (1.0 - mid) * 0.75 + right_hue * rgt * (1.0 - mid) * (1.0 - lft * 0.6) * 0.8;
	float a = max(mid, max(lft, rgt) * 0.72) * gone;
	c = c / max(max(mid, max(lft * 0.75, rgt * 0.8)), 0.001);
	vec3 slab = mix(left_hue, right_hue, step(0.95, luck)) * 0.55 + ink * 0.3;
	c = mix(c, slab, full);
	a = max(a, full * 0.62);
	a *= 0.86 + 0.14 * step(0.5, fract(p.y / (em * 0.085)));  // 주사선
	COLOR = vec4(clamp(c, 0.0, 1.0), a * shown);
}
