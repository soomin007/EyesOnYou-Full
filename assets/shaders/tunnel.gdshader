shader_type canvas_item;
render_mode unshaded;

// 14-2 코어로 가는 복도(scripts/gfx/TunnelView.gd). 화면 전체를 덮는 사각형 하나에서 픽셀마다 광선을 쏘아
// 벽, 바닥, 천장, 기둥, 끝 방에 닿는 자리를 식으로 구하고 그 자리의 재질과 빛을 계산한다. 메시가 없어 가볍다.
// 좌표는 CoreTunnel 과 같다: x 오른쪽, y 아래, z 앞. 눈높이가 0 이고 단위는 월드 픽셀이다.
// 밝기가 한 번에 크게 바뀌거나 빠르게 깜빡이는 표현은 넣지 않는다(광과민 기준).

uniform vec2 size = vec2(1280.0, 720.0);
uniform vec2 center = vec2(640.0, 374.0);
uniform float focal = 620.0;
uniform float cam_z = 0.0;
uniform float lamps[6];
uniform float end_lamp = 0.0;  // 끝 방의 등(0~1). 걸음을 멈추면 켜진다
uniform float fade = 0.0;
uniform float clock = 0.0;
uniform int samples = 2;       // 계단을 없애려고 한 픽셀에 쏘는 광선 수(1, 2, 4)
uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud_tex : repeat_enable, filter_linear_mipmap;

const vec3 LAMP = vec3(0.80, 0.88, 1.0);
const vec3 CYAN = vec3(0.30, 0.86, 1.0);

const float HW = 250.0;        // 복도 반폭
const float TOP = -165.0;
const float BOT = 185.0;
const float RIB = 280.0;       // 기둥 간격
const float RIB0 = 140.0;
const float RIB_W = 32.0;      // 기둥의 앞뒤 두께
const float RW = 226.0;        // 기둥 안쪽 반폭
const float RT = -143.0;       // 기둥 안쪽 높이
const float PORTAL = 3400.0;   // 끝 방의 입구
const float CHW = 470.0;       // 끝 방
const float CHT = -360.0;
const float END_Z = 3960.0;
const float LAMP_Y = -156.0;

// 받침에 꽂힌 드라이브(CoreEnd.DRIVE_Z). 너비 28, 높이 17 이고 그림의 192x116 px 에 해당한다
const vec3 DRIVE = vec3(0.0, 40.83, 3526.0);
const float UNIT = 6.857;
const vec3 END_LAMP = vec3(0.0, -230.0, 3516.0);

float sq(float v) { return v * v; }

// 텍스처의 어느 축소본을 읽을지. 반복문 속에서 기울기를 쓰지 않으려고 직접 고른다
// (웹에서 셰이더를 옮길 때 반복문이 통째로 펼쳐지는 일을 막는다). uv 는 한 픽셀이 덮는 텍스처 길이다.
float grain(vec2 at, float uv) { return textureLod(grain_tex, at, max(0.0, log2(uv * 256.0) - 0.4)).r; }
float cloud(vec2 at, float uv) { return textureLod(cloud_tex, at, max(0.0, log2(uv * 128.0) - 0.4)).r; }

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

// 간격마다 서는 가는 줄. fw 는 그 자리에서 한 픽셀이 덮는 길이라, 멀어져도 자글거리지 않고 옅어진다.
float groove(float v, float period, float w, float fw) {
	float d = abs(fract(v / period - 0.5) - 0.5) * period;
	float ww = max(w, fw);
	return (1.0 - smoothstep(ww * 0.5, ww * 0.5 + fw, d)) * (w / ww);
}

// 전등과 끝 방의 등과 드라이브가 그 자리에 주는 빛
vec3 lit(vec3 p, vec3 n) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 6; i++) {
		if (lamps[i] <= 0.0) continue;
		vec3 l = vec3(0.0, LAMP_Y + 14.0, 500.0 + 500.0 * float(i)) - p;
		float d2 = dot(l, l);
		if (d2 > 640000.0) continue;
		float nl = max(dot(n, l) * inversesqrt(d2), 0.0);
		float win = sq(max(0.0, 1.0 - d2 / 640000.0));
		sum += LAMP * lamps[i] * nl * win * 5.4 / (1.0 + d2 / 26000.0);
	}
	if (p.z > PORTAL - 500.0) {
		vec3 l = END_LAMP - p;
		float d2 = dot(l, l);
		float away = -l.y * inversesqrt(d2);        // 바로 아래로 쏟아지는 빛이라 옆으로는 금세 어두워진다
		sum += LAMP * end_lamp * max(dot(n, l) * inversesqrt(d2), 0.0) * (0.06 + smoothstep(0.80, 0.97, away)) * 9.0 / (1.0 + d2 / 60000.0);
		l = DRIVE - vec3(0.0, 0.0, 8.0) - p;
		d2 = dot(l, l);
		sum += CYAN * max(dot(n, l) * inversesqrt(d2), 0.0) * 0.55 / (1.0 + d2 / 1400.0);
	}
	return sum;
}

// 공기 속 먼지에 번지는 빛. 점광원에서 오는 빛을 시선을 따라 적분한 값이다.
float haze(vec3 o, vec3 d, float dist, vec3 l) {
	vec3 q = o - l;
	float b = dot(d, q);
	float s = inversesqrt(max(dot(q, q) - b * b, 90.0));
	return s * (atan((dist + b) * s) - atan(b * s));
}

vec3 steel(vec2 uv, float tone, float w) {
	float g = grain(uv / vec2(620.0, 260.0), w / 330.0) - 0.5;
	float c = cloud(uv / 900.0, w / 900.0) - 0.5;
	return vec3(0.215, 0.232, 0.262) * tone * (1.0 + g * 0.42 + c * 0.70);
}

// 회수할 드라이브. 손에 쥐는 납작한 쇠 카트리지다. 치수는 구운 그림의 것(StoryScene.gd 의 _drive)을 그대로 줄였다.
// u 는 드라이브의 자리(px). 가운데가 0 이고 반 크기가 (96, 58)이다. 돌려주는 w 가 0 이면 바깥이다.
vec4 drive(vec2 u, float pw) {
	float rim = max(max(abs(u.x) - 96.0, abs(u.y) - 58.0), (u.x + u.y - 140.0) * 0.707);
	if (rim > 0.0) return vec4(0.0);
	float dim_ = 0.03 + 0.97 * end_lamp;
	float g = grain(vec2(u.x * 0.0030, u.y * 0.034), pw * 0.012);      // 가로로 깎은 결
	float sky = 1.0 - 0.0055 * (u.y + 58.0);                   // 위쪽이 조금 밝다
	vec3 shell = vec3(0.030, 0.033, 0.040) * (0.8 + 0.4 * g) * dim_;       // 검게 구운 틀
	shell += vec3(0.17, 0.19, 0.23) * (1.0 - smoothstep(0.0, 1.6 + pw, -rim)) * (u.y < 0.0 ? 1.0 : 0.30) * dim_;
	float face_ = max(abs(u.x) - 88.0, max(-52.0 - u.y, u.y - 41.0));      // 앞판
	vec3 plate = vec3(0.190, 0.203, 0.226) * (0.55 + 0.90 * g) * sky * dim_;
	plate += vec3(0.26, 0.29, 0.34) * (1.0 - smoothstep(0.0, 1.4 + pw, -face_)) * (u.y < 0.0 ? 1.0 : 0.25) * dim_;
	shell = mix(shell, plate, 1.0 - smoothstep(-pw, 0.0, face_));
	// 가운데의 좁은 틈. 빛의 실이 촘촘히 들어 있고 숨 쉬듯 밝아졌다 어두워진다
	float slot = length(vec2(max(abs(u.x) - 64.0, 0.0), u.y + 3.5)) - 7.5;
	float breath = 0.80 + 0.20 * sin(clock * 1.35);
	shell += CYAN * 0.20 * breath * exp(-max(slot, 0.0) / 9.0);
	if (slot < 0.0) {
		float wire = 0.30 + 1.20 * grain(vec2(u.x * 0.055, 0.37), pw * 0.055);
		float band = smoothstep(5.2 + pw, 4.0, abs(u.y + 3.5)) * smoothstep(66.0, 60.0, abs(u.x));
		vec3 c = vec3(0.004, 0.012, 0.016);
		c += mix(CYAN, vec3(0.80, 0.97, 1.0), 0.55 * smoothstep(0.7, 1.3, wire)) * wire * band * 1.25 * breath;
		shell = mix(shell, c, 1.0 - smoothstep(-1.2 - pw, -1.2, slot));
	}
	return vec4(shell, 1.0 - smoothstep(-pw, 0.0, rim));
}

// 드라이브를 꽂아 둔 받침. 앞면이 x 21.6, 윗면이 y 49.9 이고 드라이브보다 11.4 앞으로 나와 있다
const vec3 STAND_LO = vec3(-21.6, 49.9, 3514.6);
const vec3 STAND_HI = vec3(21.6, 185.0, 3550.5);

vec3 trace(vec2 px) {
	vec3 rd = vec3((px - center) / focal, 1.0);
	vec3 o = vec3(0.0, 0.0, cam_z);
	float ax = max(abs(rd.x), 1e-5);
	float ay = max(abs(rd.y), 1e-5);
	float t = min(HW / ax, (rd.y > 0.0 ? BOT : -TOP) / ay);
	float door = PORTAL - cam_z;
	vec3 n = vec3(0.0);
	vec3 col = vec3(0.0);
	bool room = t > door;
	int kind = 0;                 // 1 옆벽, 2 바닥, 3 천장, 4 기둥, 5 끝 방의 벽, 6 끝 벽
	if (room) {
		t = min(min(CHW / ax, (rd.y > 0.0 ? BOT : -CHT) / ay), END_Z - cam_z);
	}
	// 기둥. 가까운 것부터 살핀다.
	int k0 = int(ceil((cam_z + 4.0 - RIB0) / RIB));
	for (int i = 0; i < 13; i++) {
		float z0 = RIB0 + RIB * float(k0 + i);
		float d0 = z0 - cam_z;
		if (z0 > PORTAL || d0 > t) break;
		vec2 p = rd.xy * d0;
		if (abs(p.x) > RW || p.y < RT) {
			t = d0;
			n = vec3(0.0, 0.0, -1.0);
			kind = 4;
			break;
		}
		float side = RW / ax;
		float over = rd.y < 0.0 ? -RT / ay : 1e9;
		float ti = min(side, over);
		if (ti < d0 + RIB_W && ti < t) {
			t = ti;
			n = side < over ? vec3(-sign(rd.x), 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
			kind = 4;
			break;
		}
	}
	vec3 p = o + rd * t;
	float fz = t * t / (focal * 200.0);          // 앞뒤로 누운 면에서 한 픽셀이 덮는 길이
	float fp = t / focal;                         // 마주 보는 면에서 한 픽셀이 덮는 길이
	float fm = sqrt(max(fz, fp) * fp);
	vec3 emit = vec3(0.0);
	if (kind == 4) {
		vec2 uv = abs(n.x) > 0.5 ? p.zy : p.xy;
		col = steel(uv + vec2(0.0, 300.0), 0.92, fp);
		if (n.z < -0.5) {
			// 기둥 앞면의 가장자리와 볼트
			float e = min(abs(p.x) - RW, 1e9);
			float inner = max(abs(p.x) - RW, RT - p.y);
			col *= 1.0 + 0.9 * (1.0 - smoothstep(1.2, 1.2 + fp, inner));
			float by = abs(fract(p.y / 74.0) - 0.5) * 74.0;
			float bolt = length(vec2(abs(p.x) - (RW + 12.0), by));
			col *= 1.0 - 0.55 * (1.0 - smoothstep(2.6, 2.6 + fp, bolt)) * step(RT, p.y);
			e = 0.0;
		}
	} else if (room) {
		if (rd.z * t >= END_Z - cam_z - 0.5) {
			kind = 6;
			n = vec3(0.0, 0.0, -1.0);
			col = steel(p.xy * 1.1, 0.70, fp);
			vec2 cell = abs(fract(vec2(p.x / 34.4, p.y / 23.0)) - 0.5) * vec2(34.4, 23.0);
			float hole = max(cell.x - 15.0, cell.y - 9.6);
			col *= mix(0.16, 1.0, smoothstep(-0.5 * fp, 0.5 * fp, hole)) * step(p.y, 150.0) + 0.5 * step(150.0, p.y);
		} else if (abs(p.x) > CHW - 1.0) {
			kind = 5;
			n = vec3(-sign(p.x), 0.0, 0.0);
			col = steel(p.zy, 0.72, fm) * (1.0 - 0.6 * groove(p.z, 140.0, 4.0, fz)) * (1.0 - 0.5 * groove(p.y, 130.0, 3.0, fp));
		} else {
			kind = rd.y > 0.0 ? 2 : 5;
			n = vec3(0.0, rd.y > 0.0 ? -1.0 : 1.0, 0.0);
			col = steel(p.xz, 0.66, fm) * (1.0 - 0.6 * groove(p.z, 140.0, 4.0, fz));
		}
	} else if (abs(p.x) > HW - 1.0) {
		kind = 1;
		float s = sign(p.x);
		n = vec3(-s, 0.0, 0.0);
		float bay = floor((p.z - RIB0) / RIB);
		float u = p.z - RIB0 - bay * RIB;          // 기둥 사이에서의 자리(0~280)
		float key = hash(bay * 3.1 + s * 7.7);
		col = steel(p.zy + vec2(s * 400.0, 0.0), 1.0, fm);
		// 아래쪽 판은 어둡고 때가 탔다
		col *= mix(1.0, 0.66, smoothstep(64.0, 66.0 + fp, p.y));
		col *= 1.0 - 0.7 * (1.0 - smoothstep(1.6, 1.6 + fp, abs(p.y - 66.0)));
		col *= 1.0 - 0.6 * groove(p.y + 34.0, 200.0, 2.4, fp) * step(p.y, 30.0);
		float mid = abs(u - 156.0);
		col *= 1.0 - 0.6 * (1.0 - smoothstep(1.4, 1.4 + fz, mid)) * (1.6 / max(1.6, fz));
		// 어떤 칸에는 잠긴 문이 들어가 있다
		if (key < 0.46) {
			vec2 dp = vec2(abs(u - 156.0) - 62.0, max(-74.0 - p.y, 0.0));
			float inside = max(dp.x, dp.y > 0.0 ? dp.y : -1.0);
			if (inside < 0.0) {
				float shade = smoothstep(-62.0, -30.0, p.y + 14.0) * 0.55 + 0.30;
				col = steel(p.zy * 1.4 + 90.0, 0.62, fm * 1.4) * shade;
				col *= 1.0 - 0.75 * (1.0 - smoothstep(1.4, 1.4 + fz, abs(u - 156.0))) * (1.6 / max(1.6, fz));
				col *= 1.0 - 0.45 * groove(p.y, 52.0, 2.0, fp);
			}
			float rim = 1.0 - smoothstep(2.0, 2.0 + fz, abs(max(abs(u - 156.0) - 62.0, -74.0 - p.y)));
			col += vec3(0.040, 0.044, 0.052) * rim * (2.0 / max(2.0, fz));
			// 문 옆의 작은 표시등. 전등이 켜진 칸에서만 살아 있다.
			float led = length(vec2((u - 236.0), p.y + 8.0));
			col = mix(col, vec3(0.030, 0.032, 0.038), 1.0 - smoothstep(6.0, 6.4 + fz, max(abs(u - 236.0), abs(p.y + 8.0) * 0.6)));
			emit += vec3(1.0, 0.62, 0.20) * (1.0 - smoothstep(1.5, 2.0 + fz, led)) * 0.8 * min(1.0, lit(vec3(0.0, 0.0, p.z), vec3(0.0, -1.0, 0.0)).b * 1.6);
		}
		// 위쪽을 따라가는 관 두 줄. 둥근 면이라 아래가 어둡다.
		for (int j = 0; j < 2; j++) {
			float py = -112.0 + 30.0 * float(j);
			float pr = 11.0 - 3.0 * float(j);
			float h = (p.y - py) / pr;
			if (abs(h) < 1.0) {
				n = normalize(vec3(-s * sqrt(1.0 - h * h), h, 0.0));
				col = steel(vec2(p.z, p.y * 3.0), 0.92, fm * 1.6) * (1.0 - 0.6 * groove(p.z + 40.0 * float(j), 420.0, 9.0, fz));
			} else {
				col *= 1.0 - 0.55 * (1.0 - smoothstep(0.0, 11.0, p.y - py - pr)) * step(py + pr, p.y);
			}
		}
		// 허리 높이의 손잡이 레일
		float rh = (p.y - 40.0) / 4.0;
		if (abs(rh) < 1.0) {
			n = normalize(vec3(-s * sqrt(1.0 - rh * rh), rh, 0.0));
			col = vec3(0.26, 0.28, 0.32);
		}
	} else if (rd.y > 0.0) {
		kind = 2;
		n = vec3(0.0, -1.0, 0.0);
		col = steel(p.xz * vec2(1.0, 0.8), 0.86, fm);
		col *= 1.0 - 0.62 * groove(p.z, 140.0, 3.0, fz);
		col *= 1.0 - 0.50 * (1.0 - smoothstep(1.6, 1.6 + fp, abs(abs(p.x) - 118.0)));
		// 가장자리 배수로
		col *= mix(1.0, 0.34, smoothstep(196.0, 199.0, abs(p.x)));
		col += vec3(0.020) * (1.0 - smoothstep(1.2, 1.2 + fp, abs(abs(p.x) - 196.0)));
	} else {
		kind = 3;
		n = vec3(0.0, 1.0, 0.0);
		col = steel(p.xz, 0.66, fm) * (1.0 - 0.55 * groove(p.z, 140.0, 3.0, fz));
		// 끝 방까지 이어지는 굵은 전선 다발
		for (int j = 0; j < 5; j++) {
			float cx = -150.0 + 62.0 * float(j) + (j > 1 ? 52.0 : 0.0) + 5.0 * sin(p.z * 0.006 + float(j) * 2.0);
			float h = (p.x - cx) / (7.0 + 3.0 * hash(float(j) + 3.0));
			if (abs(h) < 1.0) {
				n = normalize(vec3(h, sqrt(1.0 - h * h), 0.0));
				col = vec3(0.060, 0.063, 0.074) * (1.0 - 0.5 * groove(p.z + 90.0 * float(j), 280.0, 12.0, fz));
			}
		}
		// 전등. 긴 등관 한 쌍이 철제 갓에 들어 있다.
		float li = round((p.z - 500.0) / 500.0);
		if (li >= 0.0 && li <= 5.0) {
			float lz = abs(p.z - (500.0 + 500.0 * li));
			if (lz < 74.0 && abs(p.x) < 34.0) {
				n = vec3(0.0, 1.0, 0.0);
				col = vec3(0.110, 0.118, 0.134);
				float tube = 1.0 - smoothstep(5.0, 6.0 + fp, abs(abs(p.x) - 13.0));
				tube *= 1.0 - smoothstep(64.0, 65.0 + fz, lz);
				emit += (vec3(0.85, 0.93, 1.0) * 3.2 * tube + LAMP * 0.35) * lamps[int(li)];
			}
		}
	}

	vec3 res = col * (lit(p, n) + vec3(0.010, 0.012, 0.018)) + emit;

	// 젖은 바닥에 비친 등
	if (kind == 2) {
		vec3 rl = vec3(rd.x, -rd.y, 1.0);
		float wet = smoothstep(0.34, 0.66, cloud(p.xz / 760.0 + 0.3, sqrt(fz * fp) / 760.0));
		float rough = grain(p.xz / vec2(180.0, 420.0), sqrt(fz * fp) / 260.0) - 0.5;
		float up = (BOT - LAMP_Y) / ay;
		vec3 h = p + rl * up;
		float fres = 0.10 + 0.90 * pow(1.0 - ay / length(rd), 4.0);
		float sheen = 0.0;
		for (int i = 0; i < 6; i++) {
			if (lamps[i] <= 0.0) continue;
			float dz = h.z - (500.0 + 500.0 * float(i));
			sheen += lamps[i] * exp(-sq((h.x + rough * 70.0) / 40.0) - sq((dz + rough * 300.0) / (150.0 + 0.16 * up)));
		}
		res += LAMP * sheen * fres * (0.55 + 1.15 * wet) * 1.05;
		// 멀리 드라이브의 빛이 바닥에 길게 어린다
		if (p.z < DRIVE.z) {
			vec2 e = p.xy + rl.xy * (DRIVE.z - p.z) - DRIVE.xy;
			float gap = DRIVE.z - p.z;
			vec2 wide = vec2(9.0 + gap * 0.012, 14.0 + gap * 0.075);
			e.x += rough * wide.x * 1.6;
			res += CYAN * exp(-dot(e / wide, e / wide)) * fres * (0.25 + 0.75 * wet) * 420.0 / (wide.x * wide.y + 120.0);
		}
	}

	// 받침과 드라이브
	if (room) {
		vec3 inv = 1.0 / vec3(abs(rd.x) < 1e-5 ? 1e-5 : rd.x, abs(rd.y) < 1e-5 ? 1e-5 : rd.y, 1.0);
		vec3 a = (STAND_LO - o) * inv, b = (STAND_HI - o) * inv;
		vec3 lo = min(a, b), hi = max(a, b);
		float in_ = max(lo.x, max(lo.y, lo.z));
		if (in_ > 0.0 && in_ < min(hi.x, min(hi.y, hi.z)) && in_ < t) {
			t = in_;
			p = o + rd * t;
			n = lo.z >= in_ ? vec3(0.0, 0.0, -1.0) : (lo.y >= in_ ? vec3(0.0, -1.0, 0.0) : vec3(-sign(rd.x), 0.0, 0.0));
			col = steel(p.xy * 5.0 + 40.0, n.y < 0.0 ? 0.9 : 0.5, t / focal * 5.0);
			if (n.z < 0.0) col *= 1.0 - 0.6 * (1.0 - smoothstep(0.25, 0.25 + t / focal, abs(p.y - 53.4)));
			res = col * (lit(p, n) + vec3(0.004, 0.005, 0.007) + LAMP * 0.05 * end_lamp);
		}
		float de = DRIVE.z - cam_z;
		if (de > 0.0 && de < t + 24.0) {
			vec4 m = drive((rd.xy * de - DRIVE.xy) * UNIT, de / focal * UNIT);
			res = mix(res, m.rgb, m.a);
			t = mix(t, de, m.a);
		}
	}

	// 공기에 번지는 빛
	float far = t * length(rd);
	vec3 dir = rd / length(rd);
	for (int i = 0; i < 6; i++) {
		if (lamps[i] <= 0.0) continue;
		vec3 l = vec3(0.0, LAMP_Y + 10.0, 500.0 + 500.0 * float(i));
		if (l.z < cam_z - 500.0) continue;
		res += LAMP * lamps[i] * haze(o, dir, far, l) * 2.6;
	}
	res += CYAN * haze(o, dir, far, DRIVE - vec3(0.0, 0.0, 6.0)) * 0.085;
	res += LAMP * end_lamp * haze(o, dir, far, END_LAMP) * 1.6;
	return res;
}

void fragment() {
	vec2 px = UV * size;
	vec2 dx = vec2(size.x * dFdx(UV.x), 0.0);
	vec2 dy = vec2(0.0, size.y * dFdy(UV.y));
	vec3 sum = vec3(0.0);
	int n = clamp(samples, 1, 4);
	for (int i = 0; i < n; i++) {
		vec2 j = vec2(0.0);
		if (n == 2) j = i == 0 ? vec2(-0.25, -0.25) : vec2(0.25, 0.25);
		if (n > 2) j = vec2(i < 2 ? -0.125 : 0.125, i % 2 == 0 ? -0.375 : 0.125) + vec2(i % 2 == 0 ? 0.25 : -0.25, i < 2 ? 0.0 : 0.25);
		vec3 c = trace(px + dx * j.x + dy * j.y);
		sum += 1.0 - exp(-c * 1.35);       // 밝은 곳이 하얗게 뭉개지지 않게 누른 뒤에 평균을 낸다
	}
	vec3 col = sum / float(n);
	col = pow(col, vec3(0.92));
	col *= 1.0 - fade;
	// 어두운 화면의 띠 무늬를 없애는 미세한 흩뿌림
	col += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5) / 255.0;
	COLOR = vec4(max(col, 0.0), 1.0);
}
