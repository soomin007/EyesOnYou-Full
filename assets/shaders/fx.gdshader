shader_type canvas_item;
render_mode blend_premul_alpha, unshaded, skip_vertex_transform;

// 전투와 환경 이펙트가 모두 함께 쓰는 재질 하나(scripts/gfx/Fx.gd).
// 미리 곱한 알파 섞기라서 알파를 0으로 두면 더하기(빛)가 되고, 1로 두면 덮기(연기, 파편)가 된다.
// 그래서 빛과 연기가 같은 그리기 호출에 들어간다.
//
// 두 가지 방식으로 불린다.
//  1) 한 번 터지고 끝나는 이펙트: FxLayer가 MultiMesh로 부른다. 메시 한 장에 조각이 수십 개 들어 있고,
//     조각의 움직임은 여기 정점 단계가 나이(age)만 보고 계산한다. 인스턴스 변환 행렬은 변환이 아니라
//     나이, 크기, 방향, 씨앗을 담는 그릇으로 쓴다(정점 변환을 건너뛰는 이유).
//  2) 노드에 붙어 다니는 그림(탄, 총구 불빛, 픽업, 김): Fx.shape()가 사각형 하나로 부른다.
//     종류와 진행도와 씨앗은 원본 사각형 자리(UV)에 실려 온다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;

const int K_GLOW = 0;
const int K_CORE = 1;
const int K_SMOKE = 2;
const int K_FIRE = 3;
const int K_RING = 4;
const int K_STREAK = 5;
const int K_SHARD = 6;
const int K_FLARE = 7;
const int K_ARC = 8;
const int K_BEAM = 9;
const int K_BOLT = 10;
const int K_EBOLT = 11;
const int K_GEM = 12;
const int K_DISC = 13;
const int K_STEAM = 14;
const int K_SHIELD = 15;
const int K_STAR = 16;
const int K_BUBBLE = 17;
const int K_ORB = 18;
const int K_MISSILE = 19;

const int F_GROUND = 1;   // 바닥 아래로 내려가지 않는다(파편은 튀고 연기는 옆으로 퍼진다)
const int F_FLASH = 2;    // 번쩍임이다. 화면 효과를 끈 사람에게는 옅게 보인다
const int F_WORLD = 4;    // 인스턴스 방향을 따라 돌지 않는다
const int F_STICK = 8;    // 바닥 선에 붙는다(바닥이 없으면 그리지 않는다)
const int F_EVEN = 16;    // 속도와 방향을 흔들지 않는다(나란한 줄기)

varying vec2 v_c;
varying flat vec4 v_k;    // 종류, 진행도 0~1, 씨앗, 반지름(px)
varying flat vec4 v_col;
varying float v_under;    // 바닥 선 아래로 내려간 거리(px)

float h1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

vec2 rot(vec2 p, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

void vertex() {
	vec2 cell = floor((UV + 2.0) * 0.25);
	v_c = UV - 4.0 * cell;
	int kind = int(cell.x + 0.5);
	int pack = int(cell.y + 0.5);
	v_under = -999.0;
	if (INSTANCE_CUSTOM.w < 0.5) {
		// 붙어 다니는 그림. 변환 행렬이 진짜 변환이다.
		VERTEX = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
		v_k = vec4(float(kind), float(pack & 63) / 63.0, float((pack >> 6) & 63) * 1.37, float((pack >> 12) & 63) * 2.0 + 2.0);
		v_col = COLOR;
	} else {
		float age = MODEL_MATRIX[0].x;
		float scl = MODEL_MATRIX[0].y;
		float ang = MODEL_MATRIX[1].x;
		float seed = MODEL_MATRIX[1].y;
		vec2 org = MODEL_MATRIX[3].xy;
		float gy = INSTANCE_CUSTOM.x;
		float aspect = float(pack & 31) / 16.0;
		int fl = (pack >> 5) & 31;
		float pid = float(pack >> 10);
		float r1 = h1(pid * 0.731 + seed);
		float r2 = h1(pid * 1.193 + seed * 1.7 + 0.37);
		float r3 = h1(pid * 0.417 + seed * 2.3 + 0.71);
		float t = age - CUSTOM1.x;
		float u = t / CUSTOM1.y;
		v_k = vec4(float(kind), clamp(u, 0.0, 1.0), r3 * 40.0 + pid, 1.0);
		v_col = COLOR;
		if ((fl & F_FLASH) != 0) {
			v_col.a *= INSTANCE_CUSTOM.y;
		}
		bool hide = u < 0.0 || u >= 1.0 || ((fl & F_STICK) != 0 && gy > 900.0);
		// 조각마다 속도와 방향을 조금씩 흔든다. 같은 메시라도 터질 때마다 모양이 다르다.
		float vary = 0.72 + 0.56 * r1;
		vec2 vel = (fl & F_EVEN) != 0 ? VERTEX : rot(VERTEX, (r2 - 0.5) * 0.5) * vary;
		float k = CUSTOM0.z;
		float g = CUSTOM0.w;
		vec2 p;
		vec2 v_now;
		if (k > 0.01) {
			float e = exp(-k * t);
			p = vel * (1.0 - e) / k;
			v_now = vel * e;
		} else {
			p = vel * t;
			v_now = vel;
		}
		p += CUSTOM0.xy;
		if ((fl & F_WORLD) == 0) {
			p = rot(p, ang);
			v_now = rot(v_now, ang);
		}
		p.y += 0.5 * g * t * t;
		v_now.y += g * t;
		p *= scl;

		vec2 size;
		float turn = 0.0;
		if (kind == K_STREAK) {
			float sp = clamp(length(v_now) / max(1.0, length(VERTEX)), 0.0, 1.2);
			size = vec2(CUSTOM1.z * (0.25 + 0.9 * sp) * (1.0 - 0.6 * u), CUSTOM1.w * (1.0 - 0.45 * u)) * mix(1.0, scl, 0.5);
			turn = atan(v_now.y, v_now.x);
		} else if (kind == K_ARC || kind == K_BEAM) {
			// 길이만 크기를 따라간다. 두께는 px 그대로다.
			size = vec2(CUSTOM1.z * scl, CUSTOM1.w);
			turn = ang;
		} else if (kind == K_SHARD) {
			size = vec2(CUSTOM1.z, CUSTOM1.z * aspect) * mix(1.0, scl, 0.5) * (1.0 - 0.35 * u * u) * (0.7 + 0.6 * r3);
			turn = (r2 - 0.5) * 26.0 * t + r1 * TAU;
		} else {
			float grow = 1.0 - (1.0 - u) * (1.0 - u) * (kind == K_RING ? (1.0 - u) : 1.0);
			float s = mix(CUSTOM1.z, CUSTOM1.w, grow) * scl;
			if (kind == K_SMOKE || kind == K_FIRE || kind == K_STEAM) {
				s *= 0.8 + 0.4 * r3;
				turn = (r1 - 0.5) * 1.6 * t + r2 * TAU;
			} else if (kind == K_FLARE || kind == K_SHIELD || kind == K_STAR) {
				turn = ang;
			}
			size = vec2(s, s * aspect);
		}

		v_k.w = max(size.x, size.y);
		vec2 at = org + p;
		if ((fl & F_STICK) != 0) {
			at.y = org.y + gy - (kind == K_SMOKE ? size.y * 0.5 : 0.0);
		} else if ((fl & F_GROUND) != 0 && gy < 900.0) {
			float floor_y = org.y + gy;
			if (kind == K_SHARD) {
				float over = at.y - (floor_y - size.y);
				if (over > 0.0) {
					at.y = floor_y - size.y - min(over * 0.35, 9.0) * (1.0 - u);
				}
			} else {
				float over = at.y - (floor_y - size.y * 0.55);
				if (over > 0.0) {
					at.y -= over;
					at.x += (p.x >= 0.0 ? 1.0 : -1.0) * over * 0.6;
				}
			}
		}
		if (hide) {
			VERTEX = org;
		} else {
			VERTEX = at + rot(v_c * size, turn);
		}
		if (gy < 900.0) {
			v_under = VERTEX.y - (org.y + gy);
		}
	}
}

vec3 fire_ramp(float h) {
	// 식어 가는 순서: 연기, 검붉음, 빨강, 주황, 노랑, 거의 하양.
	vec3 c = vec3(0.075, 0.068, 0.080);
	c = mix(c, vec3(0.23, 0.075, 0.055), smoothstep(0.05, 0.28, h));
	c = mix(c, vec3(0.80, 0.19, 0.055), smoothstep(0.24, 0.48, h));
	c = mix(c, vec3(1.00, 0.47, 0.10), smoothstep(0.44, 0.68, h));
	c = mix(c, vec3(1.00, 0.80, 0.34), smoothstep(0.66, 0.92, h));
	c = mix(c, vec3(1.00, 0.97, 0.86), smoothstep(0.95, 1.25, h));
	return c;
}

void fragment() {
	int kind = int(v_k.x + 0.5);
	float u = v_k.y;
	float seed = v_k.z;
	vec2 c = v_c;
	vec3 col = v_col.rgb;
	float amt = v_col.a;
	float px = v_k.w;
	float d = length(c);
	vec4 o = vec4(0.0);

	if (kind == K_GLOW) {
		float g = max(0.0, 1.0 - d * d);
		o.rgb = col * (g * g * g) * (1.0 - u) * (1.0 - u) * amt;
	} else if (kind == K_CORE) {
		// 꺼질 때 흐려지지 않고 오그라든다(흐려지면 회색 원반이 된다).
		float r = 1.0 - u * u * 0.9;
		float dd = d / max(0.05, r);
		float e = smoothstep(1.0, 0.60, dd);
		vec3 w = mix(col, vec3(1.0, 0.98, 0.92), smoothstep(0.95, 0.35, dd));
		o = vec4(w * e, e * 0.55) * amt;
	} else if (kind == K_STAR) {
		// 맞은 순간의 섬광. 살의 길이가 제각각이라 반짝이 기호가 아니라 터진 자국으로 읽힌다.
		float r = 1.0 - u * 0.85;
		float k = atan(c.y, c.x) / TAU * 9.0 + seed;
		float id = mod(floor(k), 9.0);
		float w = 1.0 - abs(fract(k) - 0.5) * 2.0;
		float len = mix(0.30, 1.0, h1(id + floor(seed))) * mix(0.72, 1.0, abs(c.x) / max(d, 0.001));
		float lim = (0.20 + (len - 0.20) * w * w * w) * r;
		float b = smoothstep(lim, lim * 0.62, d);
		float mid = smoothstep(0.36 * r, 0.10 * r, d);
		o = vec4(mix(col, vec3(1.0, 0.99, 0.95), clamp(mid + b * 0.45, 0.0, 1.0)) * b, b * 0.45) * amt * (1.0 - u * u * u);
	} else if (kind == K_SMOKE || kind == K_STEAM) {
		// 결의 굵기를 px 로 맞춘다. 작은 먼지는 둥글고 부드럽게, 큰 연기는 뭉게뭉게하게 나온다.
		vec2 so = vec2(seed * 0.37, seed * 0.71);
		float fr = clamp(px * 0.0056, 0.085, 0.30);
		float big = smoothstep(9.0, 30.0, px);
		float n = texture(noise_tex, c * fr + so).r;
		float n2 = texture(noise_tex, c * fr * 2.6 - so + vec2(0.0, u * 0.25)).g;
		float f = (1.0 - d) * 1.55 + (n - 0.42) * 0.95 + (n2 - 0.5) * 0.30 * big - 0.18 - u * u * 0.95;
		if (kind == K_SMOKE) {
			float a = smoothstep(0.0, clamp(6.5 / px, 0.17, 0.95), f) * amt * (1.0 - u * u);
			float lit = clamp(0.46 - c.y * 0.30 + ((n - 0.45) * 0.75 + (n2 - 0.5) * 0.25) * mix(0.55, 1.0, big), 0.0, 1.0);
			o = vec4(col * mix(0.42, 1.95, lit * lit * 0.6 + lit * 0.4), 1.0) * a;
		} else {
			float a = smoothstep(0.0, 0.75, f) * amt * (1.0 - u) * smoothstep(0.0, 0.10, u);
			float lit = clamp(0.55 - c.y * 0.25 + (n - 0.45) * 0.7, 0.0, 1.0);
			o = vec4(col * mix(0.70, 1.12, lit), 0.72) * a;
		}
	} else if (kind == K_FIRE) {
		vec2 so = vec2(seed * 0.37, seed * 0.71);
		float fr = clamp(px * 0.0062, 0.17, 0.30);
		float n = texture(noise_tex, c * fr + so).r;
		float n2 = texture(noise_tex, c * fr * 2.8 - so + vec2(0.0, u * 0.4)).g;
		float f = (1.0 - d) * 1.65 + (n - 0.42) * 1.0 + (n2 - 0.5) * 0.30 - 0.16 - u * 0.80;
		float a = smoothstep(0.0, 0.14, f);
		float heat = f * 0.70 + 0.66 - u * 1.45;
		vec3 fc = fire_ramp(heat) * mix(vec3(1.0), col, 0.85);
		float solid = mix(0.66, 0.94, smoothstep(0.2, 0.7, heat)) * (1.0 - smoothstep(0.74, 1.0, u));
		o = vec4(fc, 1.0) * a * solid * amt;
		o.a *= mix(1.0, 0.72, smoothstep(0.55, 1.0, heat));
	} else if (kind == K_RING) {
		// 큰 고리는 앞날이 얇고 밝다. 작은 고리는 선이 아니라 번지는 띠로 그린다(가는 동그라미는 화면 표시로 읽힌다).
		vec2 dn = c / max(d, 0.001);
		float little = smoothstep(80.0, 24.0, px);
		float n = texture(noise_tex, dn * mix(0.33, 0.14, little) + vec2(seed * 0.31, u * 0.15)).r;
		float n2 = texture(noise_tex, dn * mix(0.90, 0.24, little) + vec2(seed * 0.17, -u * 0.3) + c * 0.12 * little).g;
		float w = mix(mix(0.24, 0.05, sqrt(u)), mix(0.62, 0.22, sqrt(u)), little) * (0.35 + 1.1 * n);
		float front = smoothstep(1.0, 0.985, d) * smoothstep(1.0 - w * 0.35 - 0.012, 1.0 - 0.006, d);
		float wake = smoothstep(1.0 - w, mix(0.99, 0.90, little), d) * smoothstep(1.0, mix(0.985, 0.86, little), d);
		float gap = smoothstep(0.16 + 0.55 * u, 0.42 + 0.45 * u, n * 0.65 + n2 * 0.55);
		float b = (front * (1.0 - 0.85 * little) + wake * wake * mix(0.30, 0.95, little)) * mix(1.0, gap, mix(0.85, 0.60, little)) * pow(1.0 - u, 0.9);
		o = vec4(mix(col, vec3(1.0, 0.98, 0.93), front * 0.35) * b, b * 0.25) * amt;
	} else if (kind == K_STREAK) {
		float tt = c.x * 0.5 + 0.5;
		float wide = mix(0.18, 1.0, tt * tt);
		float y = abs(c.y) / wide;
		float b = smoothstep(1.0, 0.15, y) * smoothstep(0.0, 0.3, tt) * smoothstep(1.0, 0.90, tt);
		float hot = smoothstep(0.75, 0.0, y) * smoothstep(0.35, 0.95, tt) * (1.0 - u);
		o = vec4(mix(col, vec3(1.0, 0.98, 0.90), hot * 0.85) * b, b * 0.35) * amt * (1.0 - u * u * u);
	} else if (kind == K_SHARD) {
		// 귀퉁이를 비스듬히 자른 조각. 윗면은 밝고, 막 튀어나왔을 때는 가장자리가 달아 있다.
		float cut = 0.55 + 0.35 * h1(seed);
		float e = max(max(abs(c.x), abs(c.y)), (abs(c.x) * 0.9 + abs(c.y * 0.8 + c.x * 0.25)) * cut + 0.28);
		float a = smoothstep(1.0, 0.82, e);
		vec3 s = col * (0.72 + 0.55 * step(c.y, -0.05) + 0.25 * c.x);
		float hot = max(0.0, 1.0 - u * 3.2);
		s = mix(s, vec3(1.0, 0.55, 0.18), hot * 0.75);
		o = vec4(s, 1.0) * a * amt * (1.0 - smoothstep(0.72, 1.0, u));
	} else if (kind == K_FLARE) {
		// 총구 불빛. 총구는 (-0.62, 0)이다. 앞(+x)으로 너울진 불꽃 한 줄기, 옆으로 짧은 불꽃 둘.
		vec2 m = c - vec2(-0.62, 0.0);
		float open = 1.0 - u;
		float fx = m.x / (0.72 + 0.86 * open * (0.8 + 0.2 * h1(seed)));
		float n = texture(noise_tex, vec2(m.x * 0.30 + seed * 0.37, m.y * 0.30 + seed * 0.71)).r;
		float half_w = 0.52 * sqrt(max(fx, 0.0)) * (1.0 - fx) * (0.55 + 0.95 * n) * (0.35 + 0.65 * open);
		float body = smoothstep(half_w, half_w * 0.45, abs(m.y)) * step(0.0, m.x) * step(fx, 1.0);
		float sgn = m.y < 0.0 ? 0.0 : 1.0;
		float tilt = mix(1.05, 1.45, h1(seed + sgn * 3.1));
		vec2 ax = vec2(cos(tilt), sin(tilt));
		vec2 o1 = vec2(m.x, abs(m.y));
		float sl = dot(o1, ax) / (mix(0.38, 0.68, h1(seed * 1.7 + sgn)) * (0.4 + 0.6 * open));
		float side = smoothstep(0.15 * (1.0 - sl), 0.0, abs(o1.y * ax.x - o1.x * ax.y)) * step(0.0, sl) * step(sl, 1.0);
		float core = smoothstep(0.25 * (0.5 + 0.5 * open), 0.06, length(m));
		float b = clamp(body + side * 0.8 + core, 0.0, 1.0);
		float halo = max(0.0, 1.0 - length(vec2(max(0.0, abs(c.x + 0.1) - 0.35), c.y)) / 0.62);
		vec3 w = mix(col, vec3(1.0, 0.98, 0.88), clamp(core * 1.2 + body * smoothstep(half_w * 0.7, 0.0, abs(m.y)) * (1.1 - fx), 0.0, 1.0));
		o = vec4(w * b + col * halo * halo * 0.38, b * 0.5) * amt * (1.0 - u * u);
	} else if (kind == K_ARC) {
		float x = c.x * 0.5 + 0.5;
		float step_t = floor(u * 5.0);
		float env = smoothstep(0.0, 0.14, x) * smoothstep(1.0, 0.86, x);
		float n = texture(noise_tex, vec2(x * 0.42 + seed * 0.173 + step_t * 0.39, seed * 0.291 + step_t * 0.57)).b - 0.5;
		float n2 = texture(noise_tex, vec2(x * 1.9 + seed * 0.7, seed * 0.13 + step_t * 0.31)).b - 0.5;
		float y0 = (n * 1.35 + n2 * 0.45) * env;
		float dy = abs(c.y - y0);
		float line = smoothstep(0.10, 0.02, dy);
		float halo = max(0.0, 1.0 - dy * 2.2);
		o = vec4(mix(col, vec3(1.0), 0.75) * line + col * halo * halo * 0.40, line * 0.5) * amt * (1.0 - u) * smoothstep(1.0, 0.97, abs(c.x));
	} else if (kind == K_BEAM) {
		float dy = abs(c.y);
		float line = smoothstep(0.30 * (1.0 - u) + 0.02, 0.0, dy);
		float halo = max(0.0, 1.0 - dy);
		float ends = smoothstep(0.0, 0.05, 1.0 - abs(c.x));
		o = vec4(mix(col, vec3(1.0, 0.98, 0.95), 0.8) * line + col * halo * halo * 0.5, line * 0.4) * amt * ends * (1.0 - u) * (1.0 - u);
	} else if (kind == K_BOLT) {
		// 요원의 탄. 사각형은 56 x 20px, 노드 원점은 중심에서 앞으로 14px. 밝은 심이 판정 14 x 6px와 겹친다.
		// 진행도 자리는 꼬리 길이(0~1), 씨앗 자리가 1 이상이면 가늘고 긴 관통탄이다.
		vec2 p = c * vec2(28.0, 10.0) - vec2(14.0, 0.0);
		float thin = step(1.0, seed);
		float hl = mix(5.0, 7.6, thin);
		float body = length(vec2(max(0.0, abs(p.x) - hl), p.y)) - mix(2.7, 2.0, thin);
		float solid = smoothstep(0.8, -0.8, body);
		float tx = clamp(-(p.x + 2.0) / (15.0 + 24.0 * u), 0.0, 1.0);
		float ton = step(p.x, -2.0) * (1.0 - tx);
		float tail = smoothstep(2.7 * ton + 0.15, 0.0, abs(p.y)) * ton;
		float halo = max(0.0, 1.0 - length(vec2(max(0.0, abs(p.x) - 6.0) * 0.8, p.y)) / 9.6);
		vec3 w = mix(col, vec3(1.0, 0.99, 0.90), smoothstep(0.6, -2.4, body));
		float rest = 1.0 - solid;
		o = vec4(w * solid + (mix(col, vec3(1.0, 0.98, 0.9), tail * 0.35) * tail + col * halo * halo * 0.55) * rest,
			solid + (tail * 0.30 + halo * halo * 0.15) * rest) * amt;
	} else if (kind == K_EBOLT) {
		// 적의 탄. 사각형 44 x 24px, 원점은 중심에서 앞으로 6px, 판정 10 x 5px.
		// 붉은 껍질 둘레를 어둡게 눌러서 밝은 배경에서도 끊어 보인다. 요원 탄과 색뿐 아니라 둥근 모양으로도 갈린다.
		vec2 p = c * vec2(22.0, 12.0) - vec2(6.0, 0.0);
		float body = length(vec2(max(0.0, abs(p.x) - 2.4), p.y)) - 3.9;
		float solid = smoothstep(0.8, -0.8, body);
		float core = smoothstep(-1.4, -2.9, body);
		float rest = 1.0 - solid;
		float rim = smoothstep(4.6, 0.2, body) * rest;
		float tx = clamp(-(p.x + 1.0) / 25.0, 0.0, 1.0);
		float ton = step(p.x, -1.0) * (1.0 - tx);
		float tail = smoothstep(3.7 * ton + 0.15, 0.0, abs(p.y)) * ton * ton;
		float halo = max(0.0, 1.0 - length(p * vec2(0.85, 1.0)) / 12.0);
		vec3 w = mix(col, vec3(1.0, 0.94, 0.86), core);
		o = vec4(w * solid + col * (tail * 0.85 + halo * halo * 0.62) * rest, clamp(solid + rim * 0.45 + tail * 0.25, 0.0, 1.0)) * amt;
	} else if (kind == K_GEM) {
		float e = abs(c.x) * 1.35 + abs(c.y);
		float a = smoothstep(0.62, 0.58, e);
		float facet = (c.x < 0.0 ? 0.92 : 0.62) + (c.y < 0.0 ? 0.30 : -0.08);
		float glint = smoothstep(0.10, 0.0, abs(c.x * 0.8 + c.y * 0.6 - mix(-1.4, 1.4, u)));
		float rim = smoothstep(0.50, 0.58, e) * a;
		float halo = max(0.0, 1.0 - d);
		vec3 s = col * facet + vec3(1.0) * (glint * 0.55 + rim * 0.35);
		o = vec4(s * a + col * halo * halo * 0.55 * (1.0 - a), a) * amt;
	} else if (kind == K_DISC) {
		float a = smoothstep(1.0, 0.90, d);
		float lit = clamp(0.5 - c.y * 0.55 - c.x * 0.25, 0.0, 1.0);
		o = vec4(col * mix(0.35, 1.45, lit * lit), 1.0) * a * amt;
	} else if (kind == K_SHIELD) {
		// 방패에 막힌 자리. 탄이 온 쪽(+x)으로 볼록한 막이 맞은 점에서부터 드러난다.
		float cx = c.x / max(d, 0.001);
		float reach = smoothstep(0.95 - 0.75 * sqrt(u), 1.0, cx);
		float line = smoothstep(0.055, 0.0, abs(d - 0.90)) * reach;
		float skin = smoothstep(0.92, 0.86, d) * smoothstep(0.42, 0.90, d) * reach;
		float aa = atan(c.y, c.x);
		float cells = smoothstep(0.30, 0.45, abs(fract(aa * 4.2 + step(0.72, d) * 0.5) - 0.5)) + smoothstep(0.04, 0.0, abs(d - 0.72));
		o = vec4(mix(col, vec3(1.0), 0.6) * line + col * skin * (0.30 + 0.75 * clamp(cells, 0.0, 1.0)), line * 0.4 + skin * 0.12) * amt * (1.0 - u * u);
	} else if (kind == K_ORB) {
		// 던지는 폭발물의 몸통. 사각형 40 x 40px 한가운데 반지름 7px의 쇠구슬, 허리에 불빛 띠가 돈다.
		// 진행도는 불빛의 세기(0 꺼짐, 1 가장 밝음). 색은 불빛의 색이다.
		vec2 p = c * 20.0;
		float r = length(p);
		float ball = smoothstep(7.4, 6.4, r);
		float lit = clamp(0.42 - p.y * 0.075 - p.x * 0.03, 0.0, 1.0);
		vec3 metal = mix(vec3(0.045, 0.048, 0.060), vec3(0.42, 0.45, 0.52), lit * lit);
		float spec = smoothstep(2.0, 0.4, length(p - vec2(-2.2, -3.0)));
		float band = smoothstep(1.7, 0.7, abs(p.y + p.x * 0.18 - 0.5)) * ball;
		float halo = max(0.0, 1.0 - r / 19.0);
		float on = mix(0.35, 1.0, u);
		vec3 lamp = mix(col, vec3(1.0, 0.97, 0.90), band * 0.55 * on);
		o = vec4((metal + spec * 0.35) * ball * (1.0 - band) + lamp * band * on + col * halo * halo * halo * 0.75 * on * (1.0 - ball * 0.7), ball + smoothstep(9.5, 7.0, r) * 0.35 * (1.0 - ball)) * amt;
	} else if (kind == K_MISSILE) {
		// 보스 미사일. 사각형 64 x 24px, 원점은 중심에서 앞으로 12px, 판정 20 x 8px. 진행도는 분사 불꽃의 흔들림이다.
		vec2 p = c * vec2(32.0, 12.0) - vec2(12.0, 0.0);
		float nose = clamp((p.x - 3.0) / 7.5, 0.0, 1.0);
		float hw = 3.7 * sqrt(max(0.0, 1.0 - nose * nose));
		float hull = smoothstep(0.6, -0.6, abs(p.y) - hw) * step(-10.0, p.x) * step(p.x, 10.5);
		float fin = smoothstep(0.7, -0.7, abs(p.y) - (3.7 + 2.6 * clamp((-4.0 - p.x) / 6.0, 0.0, 1.0))) * step(-10.5, p.x) * step(p.x, -4.0);
		float solid = max(hull, fin);
		float lit = clamp(0.55 - p.y * 0.13, 0.0, 1.0);
		vec3 paint = mix(vec3(0.20, 0.21, 0.25), vec3(0.62, 0.65, 0.72), lit * lit);
		paint = mix(paint, col * (0.55 + 0.65 * lit), smoothstep(2.2, 3.2, p.x) + smoothstep(1.2, 0.5, abs(p.x + 6.0)));
		float n = texture(noise_tex, vec2(p.x * 0.045 + u, p.y * 0.04 + seed)).r;
		float fl = 15.0 + 9.0 * n + 5.0 * sin(u * TAU);
		float jx = clamp(-(p.x + 9.0) / fl, 0.0, 1.0);
		float jet = step(p.x, -9.0) * (1.0 - jx);
		float flame = smoothstep(3.6 * jet + 0.1, 0.0, abs(p.y)) * jet;
		float halo = max(0.0, 1.0 - length((p + vec2(11.0, 0.0)) * vec2(0.75, 1.0)) / 13.0);
		float rest = 1.0 - solid;
		float rim = smoothstep(3.4, 0.4, abs(p.y) - hw) * step(-11.0, p.x) * step(p.x, 12.5) * rest;
		o = vec4(paint * solid + (mix(vec3(1.0, 0.46, 0.14), vec3(1.0, 0.95, 0.80), flame) * flame + vec3(1.0, 0.42, 0.16) * halo * halo * 0.65) * rest,
			clamp(solid + rim * 0.40 + flame * 0.3, 0.0, 1.0)) * amt;
	} else if (kind == K_BUBBLE) {
		// 몸을 감싸는 얇은 막. 가장자리만 빛나고 안은 거의 비어 있어 인물을 가리지 않는다. 진행도는 결이 흐르는 정도다.
		float rim = smoothstep(0.52, 0.97, d) * smoothstep(1.0, 0.965, d);
		float sheen = smoothstep(0.30, 0.0, abs(c.x * 0.5 + c.y * 0.86 - mix(-1.7, 1.7, u))) * smoothstep(1.0, 0.7, d);
		float n = texture(noise_tex, c * 0.18 + vec2(0.0, -u)).r;
		o = vec4(col * (rim * rim * (0.65 + 0.7 * n) + sheen * 0.16 + 0.05 * step(d, 0.98)), rim * 0.12) * amt;
	}

	// 바닥 아래로 번진 몫. 불과 연기는 끊고, 빛은 바닥 앞면에 옅게 남긴다.
	if (v_under > -1.0) {
		if (kind == K_SMOKE || kind == K_FIRE || kind == K_STEAM || kind == K_CORE) {
			o *= 1.0 - smoothstep(0.0, 5.0, v_under);
		} else if (kind == K_RING) {
			o *= mix(1.0, 0.22, smoothstep(0.0, 6.0, v_under));
		}
	}
	COLOR = o;
}
