// 이펙트 셰이더 두 개가 함께 쓰는 몸통. 부르는 쪽이 FX_HELD 나 FX_BURST 를 정의하고 이 파일을 넣는다.
//   fx.gdshader       : 노드가 제 _draw 에서 그리는 그림(탄, 총구 불빛, 픽업, 김). Fx.material() 이 쓴다.
//                       Fx.shape() 가 사각형 하나로 부르고, 종류와 진행도와 씨앗은 원본 사각형 자리(UV)에 실려 온다.
//   fx_burst.gdshader : 한 번 터지고 끝나는 이펙트. FxLayer 가 MultiMesh 로 부른다. 메시 한 장에 조각이 수십 개 들어 있고,
//                       조각의 움직임은 정점 단계가 나이(age)만 보고 계산한다. 인스턴스 변환 행렬은 변환이 아니라
//                       나이, 크기, 방향, 씨앗을 담는 그릇으로 쓴다(그래서 정점 변환을 건너뛴다).
//
// 둘 다 미리 곱한 알파 섞기라서 알파를 0으로 두면 더하기(빛)가 되고, 1로 두면 덮기(연기, 파편)가 된다.
// 그래서 빛과 연기가 같은 그리기 호출에 들어간다.
//
// 둘로 나눈 까닭은 처음 그릴 때 걸리는 컴파일 시간이다. 엔진은 그리기 방식(사각형, 다각형, 선, 메시 묶음)마다 셰이더를 따로
// 컴파일하고, 어느 방식으로 처음 쓰든 사각형용을 하나 더 만든다. 윈도우의 크롬은 갈래가 많을수록 오래 걸린다.
// 웹에서 재 보니 하나로 두었을 때는 방식마다 0.35초씩 1.4초였고, 나눈 뒤로는 둘을 합쳐 0.66초다
// (fx 사각형 0.32, 다각형과 선 0.01씩, fx_burst 사각형과 메시 묶음 0.16씩). 그 시간은 ShaderWarm 이 게임이 뜰 때 미리 쓴다.
// 한쪽만 쓰는 종류는 #ifdef 로 갈라 두었다. 다른 쪽에서도 쓰려면 갈래를 #ifdef 밖으로 옮긴다.

uniform sampler2D noise_tex : repeat_enable, filter_linear;
global uniform float lights_out;                    // 방의 불이 꺼진 정도. 먼지와 김은 스스로 빛나지 않으므로 함께 어두워진다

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
const int K_CROSS = 20;
const int K_ROCK = 21;
const int K_DROP = 22;
const int K_FLAME = 23;
const int K_JET = 24;
const int K_WIND = 25;

#ifdef FX_BURST
const int F_GROUND = 1;   // 바닥 아래로 내려가지 않는다(파편은 튀고 연기는 옆으로 퍼진다)
const int F_FLASH = 2;    // 번쩍임이다. 화면 효과를 끈 사람에게는 옅게 보인다
const int F_WORLD = 4;    // 인스턴스 방향을 따라 돌지 않는다
const int F_STICK = 8;    // 바닥 선에 붙는다(바닥이 없으면 그리지 않는다)
const int F_EVEN = 16;    // 속도와 방향을 흔들지 않는다(나란한 줄기)
#endif

varying vec2 v_c;
varying flat vec4 v_k;    // 종류, 진행도 0~1, 씨앗, 반지름(px)
varying vec4 v_col;         // 꼭짓점마다 다른 색을 줄 수 있게 평평하게 두지 않는다(장막의 옅어지는 쪽)
#ifdef FX_BURST
varying float v_under;    // 바닥 선 아래로 내려간 거리(px)
#endif

// 꺾은선 한 마디의 높이(-0.7~0.7). 해시는 셈의 끝자리 차이로 값이 튀어 이웃한 두 조각의 마디가 어긋난다.
float node_y(float i, float a, float b) {
	return clamp((textureLod(noise_tex, vec2(i * 0.371 + a * 0.173, b * 0.237 + a * 0.061), 0.0).g - 0.5) * 2.1, -0.70, 0.70);
}

float h1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

vec2 rot(vec2 p, float a) {
	float s = sin(a);
	float c = cos(a);
	return vec2(p.x * c - p.y * s, p.x * s + p.y * c);
}

#ifdef FX_BURST
void vertex() {
	vec2 cell = floor((UV + 2.0) * 0.25);
	v_c = UV - 4.0 * cell;
	int kind = int(cell.x + 0.5);
	int pack = int(cell.y + 0.5);
	v_under = -999.0;
	float age = MODEL_MATRIX[0].x;
	float scl = MODEL_MATRIX[0].y;
	float ang = MODEL_MATRIX[1].x;
	float seed = MODEL_MATRIX[1].y;
	// 왼쪽을 보는 이펙트(FxRecipes.LEFT). 반 바퀴 돌리면 위로 오르던 먼지가 아래로 내려가므로 좌우만 뒤집는다.
	float side = ang > 50.0 ? -1.0 : 1.0;
	ang = ang > 50.0 ? 0.0 : ang;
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
	p.x *= side;
	v_now.x *= side;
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
	} else if (kind == K_WIND) {
		// 반길이와 반두께. 태어날 때 짧고 가늘다가 길어지며 두툼하게 풀린다.
		float grow = 1.0 - (1.0 - u) * (1.0 - u) * (1.0 - u);
		size = vec2(CUSTOM1.z * (0.45 + 0.55 * grow) * side, CUSTOM1.w * (0.55 + 0.95 * u)) * scl;
		turn = ang;
	} else {
		float grow = 1.0 - (1.0 - u) * (1.0 - u) * (kind == K_RING ? (1.0 - u) : 1.0);
		float s = mix(CUSTOM1.z, CUSTOM1.w, grow) * scl;
		if (kind == K_GLOW) {
			s *= pow(max(1.0, scl), -0.28);   // 큰 폭발의 빛이 화면을 덮지 않게 덜 키운다
		}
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
		if (kind == K_STREAK) {
			float over = at.y - floor_y;
			if (over > 0.0) {
				at.y = floor_y - over * 0.45;
				turn = -turn;
			}
		} else if (kind == K_SHARD) {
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
#else
// 붙어 다니는 그림. 자리는 엔진이 옮겨 주므로 실려 온 값만 푼다.
void vertex() {
	vec2 cell = floor((UV + 2.0) * 0.25);
	v_c = UV - 4.0 * cell;
	int pack = int(cell.y + 0.5);
	v_k = vec4(cell.x, float(pack & 63) / 63.0, float((pack >> 6) & 63) * 1.37, float((pack >> 12) & 63) * 2.0 + 2.0);
	v_col = COLOR;
}
#endif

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
#ifdef FX_HELD
	// 선과 다각형(draw_line, 삼각형 묶음)은 꼭짓점 색 그대로 고르게 더한다. 그 방식에서는 REGION_RECT.x 가 컴파일할 때
	// 이미 0으로 정해져 있어 아래 갈래가 통째로 빠진다. 사각형은 Fx.shape 가 4k - 1 자리에서 떠 오므로 0이 되지 않는다.
	if (REGION_RECT.x == 0.0) {
		COLOR = vec4(v_col.rgb * v_col.a, 0.0);
	} else {
#endif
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
#ifdef FX_BURST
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
#endif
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
#ifdef FX_BURST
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
		// 퍼지면서 얇아지는 띠. 앞날은 고르지 않고 군데군데 끊긴다.
		// 안쪽까지 뿌옇게 채우거나 겉에 가는 선을 두르면 비눗방울로 읽히므로 띠 안팎을 비운다.
		vec2 dn = c / max(d, 0.001);
		float little = smoothstep(80.0, 24.0, px);
		float n = texture(noise_tex, dn * mix(0.30, 0.14, little) + vec2(seed * 0.31, u * 0.12)).r;
		float n2 = texture(noise_tex, dn * mix(0.36, 0.20, little) + c * mix(0.42, 0.14, little) + vec2(seed * 0.17, -u * 0.25)).g;
		float w = mix(mix(0.40, 0.050, pow(u, 0.42)), mix(0.62, 0.24, sqrt(u)), little) * (0.40 + 1.15 * n);
		float back = (1.0 - (0.10 * (1.0 - u) + 0.02) * n2 * (1.0 - little) - d) / w;   // 0이 앞날, 1이 뒤끝
		float band = smoothstep(0.0, mix(0.22, 0.45, little), back) * pow(clamp(1.0 - back, 0.0, 1.0), mix(1.7, 1.2, little));
		float gap = smoothstep(0.30 + 0.34 * u, 0.52 + 0.34 * u, n * 0.60 + n2 * 0.55);
		float b = band * mix(1.0, gap, mix(0.92, 0.60, little)) * pow(1.0 - u, 0.8) * mix(1.25, 0.95, little);
		o = vec4(mix(col, vec3(1.0, 0.96, 0.88), clamp(b * 1.3 - 0.75, 0.0, 0.6)) * b, b * 0.30) * amt;
#endif
	} else if (kind == K_STREAK) {
		float tt = c.x * 0.5 + 0.5;
		float wide = mix(0.18, 1.0, tt * tt);
		float y = abs(c.y) / wide;
		float b = smoothstep(1.0, 0.15, y) * smoothstep(0.0, 0.3, tt) * smoothstep(1.0, 0.90, tt);
		float hot = smoothstep(0.75, 0.0, y) * smoothstep(0.35, 0.95, tt) * (1.0 - u);
		o = vec4(mix(col, vec3(1.0, 0.98, 0.90), hot * 0.85) * b, b * 0.35) * amt * (1.0 - u * u * u);
#ifdef FX_BURST
	} else if (kind == K_WIND) {
		// 몸이 지나간 자리의 공기. 경계 없이 길게 늘어난 옅은 김이고, 굽이치며 풀어진다. 테두리가 또렷하면 만화의 속도선이나 찢은 종이로 읽힌다.
		vec2 so = vec2(seed * 0.37, seed * 0.71);
		float x = c.x * 0.5 + 0.5;                        // 0 뒤, 1 앞
		float bend = (texture(noise_tex, vec2(x * 0.15 + seed * 0.13, seed * 0.41 + u * 0.04)).r - 0.46) * (0.7 + 1.1 * u);
		float y = c.y + bend;
		float n = texture(noise_tex, vec2(c.x * 0.085 - u * 0.03, y * 0.16) + so).r;
		float a = exp(-y * y * 6.0) * smoothstep(0.0, 0.45, x) * smoothstep(1.0, 0.60, x) * smoothstep(1.0, 0.7, abs(c.y));
		a *= mix(0.18, 1.25, smoothstep(0.30, 0.66, n)) * smoothstep(0.0, 0.12, u) * (1.0 - u) * (1.0 - u) * amt;
		o = vec4(col, 0.45) * a;
#endif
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
		// 총구 불빛. 총구는 (-0.62, 0)이고 +x 가 쏘는 쪽이다. 앞으로 뻗는 쐐기 셋과 둥근 번짐 하나.
		// 두 프레임 동안 다 펴져 있다가 뿌리 쪽으로 오그라들며 꺼진다.
		vec2 m = vec2(c.x + 0.62, c.y * 0.80);
		float gone = smoothstep(0.45, 1.0, u);
		float n = texture(noise_tex, m * 0.42 + vec2(seed * 0.37, seed * 0.71)).r;
		float b = 0.0;
		for (int i = -1; i <= 1; i++) {
			float fi = float(i);
			float jit = h1(seed + fi * 2.7);
			vec2 q = rot(m, -(fi * (0.46 + 0.14 * jit) + (jit - 0.5) * 0.10));
			float len = (i == 0 ? 1.18 : 0.64 + 0.24 * jit) * (1.0 - 0.86 * gone);
			float x = q.x / len;
			float wid = (i == 0 ? 0.40 : 0.34) * smoothstep(-0.12, 0.20, x) * pow(max(0.0, 1.0 - x), 0.9) * (0.42 + 0.90 * n) * (1.0 - 0.70 * gone);
			b = max(b, step(0.0, x) * step(x, 1.0) * smoothstep(wid + 0.012, wid * 0.30, abs(q.y)));
		}
		float root = smoothstep(0.27, 0.12, length(m - vec2(0.08, 0.0))) * (1.0 - gone);
		b = max(b, root);
		float halo = max(0.0, 1.0 - length((m - vec2(0.26, 0.0)) * vec2(0.92, 1.0)) / 0.72);
		vec3 w = mix(col, vec3(1.0, 0.98, 0.90), clamp(root + b * smoothstep(0.75, 0.10, m.x) * 0.85, 0.0, 1.0));
		w = mix(w, vec3(1.0, 0.60, 0.22), gone * 0.70);
		o = vec4(w * b + col * halo * halo * 0.50 * (1.0 - b) * (1.0 - gone), b * 0.55 * (1.0 - gone)) * amt;
	} else if (kind == K_ARC) {
		// 세 마디에서 다섯 마디로 꺾인 선. 심지 2px, 번짐 8px. 꺾인 모양만 바뀌고 밝기는 흔들리지 않는다(광과민).
		// 붙어 다니는 그림에서는 진행도가 모양 번호이고 저절로 꺼지지 않는다.
#ifdef FX_HELD
		float form = floor(u * 63.0 + 0.5);
		float fade = 1.0;
#else
		float form = floor(u * 3.0);
		float fade = 1.0 - u * u;
#endif
		float x = c.x * 0.5 + 0.5;
		x += 0.09 * sin(x * TAU + seed + form) * (1.0 - abs(c.x));
		float segs = 3.0 + floor(h1(seed * 0.31 + form * 1.7) * 2.99);
		float f = x * segs;
		float i = clamp(floor(f), 0.0, segs - 1.0);
		float y_a = i < 0.5 ? 0.0 : node_y(i, seed, form);
		float y_b = i > segs - 1.5 ? 0.0 : node_y(i + 1.0, seed, form);
		float half_h = 1.0 / max(1e-5, length(vec2(dFdx(c.y), dFdy(c.y))));   // 화면 px
		float half_l = 1.0 / max(1e-5, length(vec2(dFdx(c.x), dFdy(c.x))));
		float slope = (y_b - y_a) * segs * 0.5 * half_h / half_l;
		float dist = abs(c.y - mix(y_a, y_b, clamp(f - i, 0.0, 1.0))) * half_h / sqrt(1.0 + slope * slope);
		float line = smoothstep(1.7, 0.6, dist);
		float halo = max(0.0, 1.0 - dist / 8.0);
		float ends = smoothstep(1.0, 0.985, abs(c.x));
		o = vec4(mix(col, vec3(1.0), 0.85) * line + col * halo * halo * 0.62 * (1.0 - line), line * 0.6) * amt * ends * fade;
	} else if (kind == K_BEAM) {
		// 쏘는 순간의 광선. 하얀 심지 3px에 색 번짐 12px이고, 꺼지면서 가늘어진다.
		float half_h = 1.0 / max(1e-5, length(vec2(dFdx(c.y), dFdy(c.y))));
		float dy = abs(c.y) * half_h;
		float line = smoothstep(1.9, 0.9, dy + u * 1.4);
		float halo = max(0.0, 1.0 - dy / 6.0);
		float ends = smoothstep(0.0, 0.03, 1.0 - abs(c.x));
		o = vec4(mix(col, vec3(1.0, 0.98, 0.95), 0.85) * line + col * halo * halo * 0.75 * (1.0 - line), line * 0.5) * amt * ends * (1.0 - u);
#ifdef FX_HELD
	} else if (kind == K_BOLT) {
		// 요원의 탄. 사각형은 72 x 20px, 노드 원점은 중심에서 앞으로 20px. 밝은 심이 판정 14 x 6px와 겹친다.
		// 꼬리는 진행도 자리(0~1)만큼 52px까지 길어진다. 씨앗 자리가 1 이상이면 가늘고 긴 관통탄이다.
		vec2 p = c * vec2(36.0, 10.0) - vec2(20.0, 0.0);
		float thin = step(1.0, seed);
		float hl = mix(5.0, 7.6, thin);
		float body = length(vec2(max(0.0, abs(p.x) - hl), p.y)) - mix(2.7, 2.0, thin);
		float solid = smoothstep(0.8, -0.8, body);
		float tx = clamp(-(p.x + 2.0) / max(1.0, 52.0 * u), 0.0, 1.0);
		float ton = step(p.x, -2.0) * (1.0 - tx);
		float tail = smoothstep(2.6 * ton + 0.15, 0.0, abs(p.y)) * ton * ton;
		float halo = max(0.0, 1.0 - length(vec2(max(0.0, abs(p.x) - 6.0) * 0.8, p.y)) / 9.6);
		vec3 warm = mix(col, vec3(1.0, 0.60, 0.20), 0.45 * step(col.b, col.r));   // 옅은 노랑이 푸른 밤 위에서 풀빛으로 보이는 것을 막는다
		vec3 w = mix(col, vec3(1.0, 0.99, 0.90), smoothstep(0.6, -2.4, body));
		float rest = 1.0 - solid;
		o = vec4(w * solid + (mix(warm, vec3(1.0, 0.98, 0.9), tail * 0.45) * tail * 1.1 + warm * halo * halo * 0.55) * rest,
			solid + (tail * 0.30 + halo * halo * 0.15) * rest) * amt;
	} else if (kind == K_EBOLT) {
		// 적의 탄. 사각형 56 x 24px, 원점은 중심에서 앞으로 12px, 판정 10 x 5px. 꼬리는 진행도 자리(0~1)만큼 36px까지 길어진다.
		// 씨앗 자리가 1이면 조준병의 긴 탄이다(사각형 80 x 24px, 원점은 앞으로 24px, 꼬리 54px). 2이면 VEIL 의 탄이라 어두운 테가 없다.
		// 하얀 심의 굵기가 판정과 같고, 그 밖을 색 껍질 2px 과 어두운 테 3px 이 두른다. 테가 있어서 밝은 데서도, 불꽃이나 케이블 앞에서도 끊어 보인다.
		float far = step(0.5, seed) * step(seed, 1.5);
		vec2 p = c * vec2(28.0 + 12.0 * far, 12.0) - vec2(12.0 + 12.0 * far, 0.0);
		float body = length(vec2(max(0.0, abs(p.x) - 2.5 - 4.5 * far), p.y)) - 4.5;
		float solid = smoothstep(0.6, -0.6, body);
		float core = smoothstep(-1.5, -2.5, body);
		float rest = 1.0 - solid;
		float rim = smoothstep(3.0, 1.4, body) * rest * step(seed, 1.5);
		float tx = clamp(-(p.x + 1.0) / max(1.0, (36.0 + 18.0 * far) * u), 0.0, 1.0);
		float ton = step(p.x, -1.0) * (1.0 - tx);
		float tail = smoothstep(3.7 * ton + 0.15, 0.0, abs(p.y)) * ton * ton;
		vec3 w = mix(col, vec3(1.0, 0.97, 0.98), core);
		o = vec4(w * solid + col * tail * 0.95 * rest * (1.0 - rim * 0.6), clamp(solid + rim * 0.86 + tail * 0.35, 0.0, 1.0)) * amt;
#endif
	} else if (kind == K_GEM) {
		float e = abs(c.x) * 1.35 + abs(c.y);
		float a = smoothstep(0.62, 0.58, e);
		float facet = (c.x < 0.0 ? 0.92 : 0.62) + (c.y < 0.0 ? 0.30 : -0.08);
		float glint = smoothstep(0.10, 0.0, abs(c.x * 0.8 + c.y * 0.6 - mix(-1.4, 1.4, u)));
		float rim = smoothstep(0.50, 0.58, e) * a;
		float halo = max(0.0, 1.0 - d);
		vec3 s = col * facet + vec3(1.0) * (glint * 0.55 + rim * 0.35);
		o = vec4(s * a + col * halo * halo * 0.55 * (1.0 - a), a) * amt;
#ifdef FX_HELD
	} else if (kind == K_DISC) {
		float a = smoothstep(1.0, 0.90, d);
		float lit = clamp(0.5 - c.y * 0.55 - c.x * 0.25, 0.0, 1.0);
		o = vec4(col * mix(0.35, 1.45, lit * lit), 1.0) * a * amt;
#endif
	} else if (kind == K_SHIELD) {
		// 방패에 막힌 자리. 탄이 온 쪽(+x)으로 볼록한 막이 맞은 점에서부터 드러난다.
		float cx = c.x / max(d, 0.001);
		float reach = smoothstep(0.95 - 0.75 * sqrt(u), 1.0, cx);
		float line = smoothstep(0.055, 0.0, abs(d - 0.90)) * reach;
		float skin = smoothstep(0.92, 0.86, d) * smoothstep(0.42, 0.90, d) * reach;
		float aa = atan(c.y, c.x);
		float cells = smoothstep(0.30, 0.45, abs(fract(aa * 4.2 + step(0.72, d) * 0.5) - 0.5)) + smoothstep(0.04, 0.0, abs(d - 0.72));
		o = vec4(mix(col, vec3(1.0), 0.6) * line + col * skin * (0.30 + 0.75 * clamp(cells, 0.0, 1.0)), line * 0.4 + skin * 0.12) * amt * (1.0 - u * u);
#ifdef FX_HELD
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
	} else if (kind == K_CROSS) {
		// 체력 회복 표시. 둘레를 어둡게 눌러 붉은 탄이나 밝은 벽 앞에서도 떨어져 보인다.
		vec2 q = abs(c);
		float sd = min(max(q.x - 0.58, q.y - 0.21), max(q.x - 0.21, q.y - 0.58));
		float a = smoothstep(0.03, -0.03, sd);
		float rim = smoothstep(0.17, 0.02, sd) * (1.0 - a);
		float core = smoothstep(-0.05, -0.15, sd);
		float glint = smoothstep(0.12, 0.0, abs(c.x * 0.8 + c.y * 0.6 - mix(-1.4, 1.4, u)));
		float halo = max(0.0, 1.0 - d);
		vec3 s = mix(col, vec3(1.0, 0.93, 0.90), core * 0.70) * (0.86 - c.y * 0.34) + glint * 0.35;
		o = vec4(s * a + col * halo * halo * 0.60 * (1.0 - a), clamp(a + rim * 0.55, 0.0, 1.0)) * amt;
	} else if (kind == K_ROCK) {
		// 콘크리트 덩이. 일곱 면으로 각진 윤곽에 위에서 빛을 받는다. 진행도는 돌아간 각도(0~1이 한 바퀴)다.
		vec2 q = rot(c, u * TAU);
		float sd = -2.0;
		vec2 face = vec2(0.0);
		for (int i = 0; i < 7; i++) {
			float ai = (float(i) + 0.42 * h1(float(i) * 1.7 + seed)) * TAU / 7.0;
			vec2 nrm = vec2(cos(ai), sin(ai));
			float f = dot(q, nrm) - (0.64 + 0.24 * h1(float(i) * 2.9 + seed));
			if (f > sd) {
				sd = f;
				face = nrm;
			}
		}
		float a = smoothstep(0.02, -0.04, sd);
		float up = -rot(face, -u * TAU).y;
		float n = texture(noise_tex, q * 0.20 + seed * 0.13).r;
		float n2 = texture(noise_tex, q * 0.62 - seed * 0.21).g;
		float bevel = smoothstep(-0.42, -0.04, sd);
		float lit = 0.62 + 0.42 * up * bevel - c.y * 0.10 + (n - 0.45) * 0.55 + (n2 - 0.5) * 0.30;
		o = vec4(col * clamp(lit, 0.16, 1.5), 1.0) * a * amt;
	} else if (kind == K_DROP && seed > 2.0) {
		// 끓는 물. 속이 비쳐 어둡고 가장자리와 거품이 밝다. 고르게 하얗게 칠하면 매달린 것은 전구로, 떨어지는 것은 불씨로 읽힌다.
		if (seed > 3.5) {
			// 씨앗 3: 관의 끝에 매달려 부푸는 물. 사각형 40 x 44px, 관의 구멍은 윗변에서 2px 아래다. 진행도는 부푼 정도다.
			// 관의 끝을 두껍게 적시며 처진다. 목을 가늘게 하면 소켓에 끼운 전구로 보이므로 떨어지기 직전에만 잘록해진다.
			vec2 p = c * vec2(20.0, 22.0) + vec2(0.0, 20.0);
			float l = 7.0 + 22.0 * u;
			float at = clamp(p.y / l, 0.0, 1.0);
			float x = p.x - sin(u * 19.0 + p.y * 0.12) * 1.8 * u * at;
			float low = max(0.0, (at - 0.56) / 0.44);
			float wide = mix(6.2 - 2.4 * smoothstep(0.80, 1.0, u), 5.8 + 3.8 * u, smoothstep(0.0, 0.60, at)) * sqrt(max(0.0, 1.0 - low * low));
			wide *= 1.0 + 0.13 * sin(p.y * 0.62 - u * 34.0) * (1.0 - low);
			float sd = max(abs(x) - wide, max(-3.0 - p.y, p.y - l));
			float a = smoothstep(0.7, -0.7, sd);
			float rim = smoothstep(-3.0, -0.4, sd);
			float n = texture(noise_tex, vec2(x * 0.026 + 0.3, p.y * 0.020 - u * 0.9)).g;
			float boil = smoothstep(0.46, 0.62, n);
			float spec = smoothstep(2.6, 0.7, length(vec2(x + wide * 0.42, p.y - l * 0.60)));
			vec3 s = col * (mix(0.34, 0.80, rim) + 0.36 * boil + 0.16 * at) + spec * 0.6;
			o = vec4(s, 0.88) * a * amt;
		} else {
			// 씨앗 2: 떨어지는 물덩이. 사각형 48 x 124px, 머리의 가운데는 사각형 가운데에서 46px 아래다. 진행도는 물이 흐르는 정도(0~1이 한 바퀴)다.
			vec2 p = c * vec2(24.0, 62.0) - vec2(0.0, 46.0);
			float r = 9.0;
			float t = clamp(-p.y / 104.0, 0.0, 1.0);
			float n = texture(noise_tex, vec2(t * 0.62 - u, 0.31)).r;
			float n2 = texture(noise_tex, vec2(p.x * 0.017 + 0.2, t * 1.5 - u * 2.0)).g;
			float x = p.x - sin(t * 8.0 + u * TAU) * 4.0 * t;
			float wide = p.y > 0.0 ? sqrt(max(0.0, r * r - p.y * p.y)) : r * pow(1.0 - t, 0.70) * mix(1.0, 0.50 + 0.95 * n, smoothstep(0.02, 0.20, t));
			float sd = abs(x) - wide;
			float a = smoothstep(0.8, -0.7, sd) * step(p.y, r + 0.5) * smoothstep(0.0, 0.14, n2 * 0.75 + 0.40 - t);
			float rim = smoothstep(-3.6, -0.5, sd);
			float foam = smoothstep(0.50, 0.66, n2) * (0.20 + 0.55 * t);
			float spec = smoothstep(3.0, 0.8, length(p + vec2(3.4, 1.6)));
			vec3 s = col * (mix(0.30, 0.80, rim) + foam) + spec * 0.75;
			o = vec4(s, 0.84) * a * (1.0 - 0.45 * t) * amt;
		}
	} else if (kind == K_DROP) {
		// 물방울. 사각형 24 x 48px, 방울 중심은 사각형 중심에서 아래로 12px. 씨앗이 0이면 맺히는 방울(진행도 = 굵기), 아니면 떨어지는 방울이다.
		vec2 p = c * vec2(12.0, 24.0) - vec2(0.0, 12.0);
		bool falling = seed > 0.5;
		float r = falling ? 5.0 : 1.8 + 4.6 * u;
		float up = max(0.0, -p.y);
		float len = falling ? 31.0 : r * 2.1;
		float wide = p.y < 0.0 ? r * pow(max(0.0, 1.0 - up / len), 1.4) : sqrt(max(0.0, r * r - p.y * p.y));
		float a = smoothstep(0.8, -0.6, abs(p.x) - wide) * step(-len, p.y) * step(p.y, r + 0.5);
		float spec = smoothstep(r * 0.34, 0.0, length(p + vec2(r * 0.34, r * 0.30)));
		float halo = max(0.0, 1.0 - length(p) / (r * 2.4));
		float thin = falling ? mix(1.0, 0.18, clamp(up / len, 0.0, 1.0)) : 1.0;
		vec3 s = col * (0.62 + 0.34 * clamp(p.y / r, -1.0, 1.0)) + spec * 0.8;
		o = vec4(s * a * thin + col * halo * halo * 0.40 * (1.0 - a), a * thin * 0.72) * amt;
	} else if (kind == K_FLAME) {
		// 바닥에 붙은 불길. 사각형 아랫변이 바닥이다. 진행도는 시간(0~1이 한 바퀴)이라 이음매 없이 돈다.
		float h = 0.5 - c.y * 0.5;
		float half_l = 1.0 / max(1e-5, length(vec2(dFdx(c.x), dFdy(c.x))));
		float x = c.x * half_l / 150.0;
		float n = texture(noise_tex, vec2(x + seed * 0.37, h * 0.30 - u)).r;
		float n2 = texture(noise_tex, vec2(x * 2.3 - seed * 0.71, h * 0.62 - u * 2.0)).g;
		float ends = smoothstep(1.0, 0.86, abs(c.x) + (n2 - 0.5) * 0.10);
		float f = (n * 0.95 + n2 * 0.55 - 0.18) * ends - h * 0.92;
		float a = smoothstep(0.0, 0.20, f);
		float heat = 0.34 + f * 0.85 + (1.0 - h) * (1.0 - h) * 0.26;
		float bed = smoothstep(0.26, 0.0, h) * ends;
		o = vec4(fire_ramp(heat) * a + col * bed * 0.35, a * mix(0.30, 0.62, smoothstep(0.4, 0.8, heat))) * amt;
	} else if (kind == K_JET) {
		// 물줄기. 왼쪽 끝이 배관 입구, 오른쪽 끝이 떨어지는 자리다. 진행도는 흐르는 정도(0~1이 한 바퀴)다.
		float half_l = 1.0 / max(1e-5, length(vec2(dFdx(c.x), dFdy(c.x))));
		float x = c.x * 0.5 + 0.5;
		float along = x * half_l * 2.0;
		float sag = c.y - 0.16 * x * x;
		float n = texture(noise_tex, vec2(along / 760.0 - u, sag * 0.34 + seed * 0.31)).r;
		float n2 = texture(noise_tex, vec2(along / 380.0 - u * 2.0, sag * 0.95 - seed * 0.17)).g;
		float wide = mix(0.36, 0.60, smoothstep(0.0, 0.6, x)) * (0.72 + 0.60 * n);
		float body = smoothstep(wide, wide * 0.70, abs(sag));
		float core = smoothstep(wide * 0.62, 0.0, abs(sag));
		float foam = smoothstep(0.50, 0.74, n2 * 0.72 + n * 0.34);
		float tip = smoothstep(1.0, 0.90, x + (n2 - 0.5) * 0.14);
		float mist = max(0.0, 1.0 - abs(sag));
		vec3 s = col * mix(0.42, 0.86, core) + vec3(0.92, 1.0, 1.0) * foam * (0.25 + 0.30 * core);
		o = vec4(s * body + col * mist * mist * 0.16 * (1.0 - body), body * 0.66) * tip * amt;
	} else if (kind == K_BUBBLE) {
		// 몸을 감싸는 얇은 막. 가장자리만 옅게 빛나고 안은 비어 있어 인물을 가리지 않는다. 진행도는 결이 흐르는 정도다.
		float n = texture(noise_tex, c * 0.16 + vec2(0.0, -u)).r;
		float rim = smoothstep(0.66, 0.965, d) * smoothstep(1.0, 0.970, d);
		float sheen = smoothstep(0.26, 0.0, abs(c.x * 0.5 + c.y * 0.86 - mix(-1.7, 1.7, u))) * smoothstep(0.35, 0.95, d) * smoothstep(1.0, 0.96, d);
		o = vec4(col * (rim * rim * (0.35 + 1.0 * n) + sheen * 0.35), rim * 0.08) * amt;
#endif
	}

	if (kind == K_SMOKE || kind == K_STEAM || kind == K_WIND) {
		o.rgb *= 1.0 - 0.62 * lights_out;
	}

#ifdef FX_BURST
	// 바닥 아래로 번진 몫. 불과 연기는 끊고, 빛은 바닥 앞면에 옅게 남긴다.
	if (v_under > -1.0) {
		if (kind == K_SMOKE || kind == K_FIRE || kind == K_STEAM || kind == K_CORE) {
			o *= 1.0 - smoothstep(0.0, 5.0, v_under);
		} else if (kind == K_RING) {
			o *= 1.0 - smoothstep(0.0, 7.0, v_under);
		}
	}
#endif
	COLOR = o;
#ifdef FX_HELD
	}
#endif
}
