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
uniform float core = 0.0;      // 코어가 드러난 정도(0~1)
uniform float look = 0.0;      // 목격 진행(0~1). 눈동자가 열리고 그 안의 드라이브가 켜진다
uniform float fade = 0.0;
uniform float clock = 0.0;
uniform int samples = 2;       // 계단을 없애려고 한 픽셀에 쏘는 광선 수(1, 2, 4)
uniform sampler2D grain_tex : repeat_enable, filter_linear_mipmap;
uniform sampler2D cloud_tex : repeat_enable, filter_linear_mipmap;

const vec3 LAMP = vec3(0.80, 0.88, 1.0);
const vec3 VIOLET = vec3(0.46, 0.24, 1.0);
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

const vec3 EYE = vec3(0.0, 4.0, 3660.0);
const float ER = 128.0;        // 눈의 기준 반지름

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

// 전등과 코어가 그 자리에 주는 빛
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
	if (core > 0.0) {
		vec3 l = EYE - vec3(0.0, 0.0, 30.0) - p;
		float d2 = dot(l, l);
		float nl = max(dot(n, l) * inversesqrt(d2), 0.0);
		sum += mix(VIOLET, CYAN, 0.10 + 0.20 * look) * core * nl * (1.7 + 1.3 * look) / (1.0 + d2 / 52000.0);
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

// 코어. 벽에 박힌 기계 눈이다. 눈꺼풀은 반쯤 감겨 있다가 목격하는 순간 천천히 뜨이고,
// 눈동자 자리에 회수할 드라이브가 물려 있는 것이 그때 드러난다. 다음 화면에서 어떻게 할지 고르는 바로 그 물건이다.
// q 는 반지름을 1 로 본 좌표, fw 는 한 픽셀의 크기. 돌려주는 w 가 0 이면 눈 바깥이다.
vec3 iris(vec2 q, float r, float a, float fw, float glowing) {
	float turn = clock * 0.05;
	float seam = fw * 1.4;
	vec3 col = vec3(0.003, 0.003, 0.006);
	if (r > 0.80) {
		// 천천히 도는 눈금 고리
		float b = a + turn;
		float g = grain(vec2(b * 1.3, r * 1.4), fw * 1.5);
		float bevel = smoothstep(0.80, 0.83, r) * (1.0 - smoothstep(0.955, 0.985, r));
		col = vec3(0.050, 0.052, 0.070) * (0.5 + g) * (0.35 + 0.65 * bevel);
		col += vec3(0.050, 0.052, 0.070) * VIOLET * 4.0 * glowing * (1.0 - smoothstep(0.80, 0.90, r));
		float fine = groove(b, 0.08727, 0.010, seam) * step(0.875, r) * step(r, 0.930);
		float bold = groove(b, 0.5236, 0.020, seam) * step(0.850, r) * step(r, 0.950);
		return col + VIOLET * 0.42 * glowing * max(fine * 0.5, bold);
	}
	// 홍채. 판이 네 겹으로 겹치고 안쪽일수록 뜨겁다.
	float open = mix(0.200, 0.340, smoothstep(0.25, 1.0, look));
	if (r > open) {
		float k = (r - open) / (0.80 - open);
		float ringi = floor(k * 4.0);
		float rk = fract(k * 4.0);
		float n = 14.0 + ringi * 5.0;
		float b = a + turn * (mod(ringi, 2.0) < 0.5 ? -1.6 : 1.1) + ringi * 0.7;
		float seg = 6.2832 / n;
		float cell = floor(b / seg);
		float plate = 0.70 + 0.40 * hash(cell + ringi * 17.0);
		float fib = grain(vec2(b * 2.6, k * 0.20 + ringi * 0.31), fw * 3.6);
		float heat = exp(-k * 3.1);
		vec3 glow = mix(VIOLET * 0.80, vec3(0.80, 0.62, 1.0), sq(heat) * 0.66);
		col = glow * (0.055 + 0.95 * heat) * plate * (0.45 + 0.95 * fib) * glowing;
		float edge = groove(b, seg, 0.014, seam);
		edge = max(edge, 1.0 - smoothstep(0.0, 0.09, min(rk, 1.0 - rk)));
		col *= 1.0 - 0.78 * edge;
		return col + vec3(0.74, 0.58, 1.0) * glowing * 0.75 * (1.0 - smoothstep(0.0, 0.014 + seam, r - open));
	}
	// 눈동자 구멍과 드라이브. 회수할 것은 손에 쥐는 납작한 쇠 카트리지다. 치수는 구운 그림의 것(StoryScene.gd 의 _drive)을 그대로 줄였다.
	col = VIOLET * 0.10 * glowing * smoothstep(open * 0.80, open, r);
	vec2 u = q / 0.00214;                                          // 드라이브의 자리(px). 가운데가 0 이고 반 크기가 (96, 58)이다
	float pw = fw / 0.00214;
	float rim = max(max(abs(u.x) - 96.0, abs(u.y) - 58.0), (u.x + u.y - 140.0) * 0.707);
	if (rim < 0.0) {
		float on = 0.10 + 0.90 * look;
		float dim_ = 0.30 + 0.70 * look;
		float g = grain(vec2(u.x * 0.0030, u.y * 0.034), pw * 0.012);      // 가로로 깎은 결
		float sky = 1.0 - 0.0055 * (u.y + 58.0);                   // 위쪽이 조금 밝다
		vec3 shell = vec3(0.030, 0.033, 0.040) * (0.8 + 0.4 * g) * dim_;       // 검게 구운 틀
		shell += vec3(0.17, 0.19, 0.23) * (1.0 - smoothstep(0.0, 1.6 + pw, -rim)) * (u.y < 0.0 ? 1.0 : 0.30) * dim_;
		float face_ = max(abs(u.x) - 88.0, max(-52.0 - u.y, u.y - 41.0));      // 앞판
		vec3 plate = vec3(0.190, 0.203, 0.226) * (0.55 + 0.90 * g) * sky * dim_;
		plate += vec3(0.26, 0.29, 0.34) * (1.0 - smoothstep(0.0, 1.4 + pw, -face_)) * (u.y < 0.0 ? 1.0 : 0.25) * dim_;
		float bolt = length(abs(vec2(u.x, u.y + 5.5)) - vec2(80.0, 38.5));
		plate *= 1.0 - 0.65 * (1.0 - smoothstep(4.0, 4.0 + pw, bolt));
		shell = mix(shell, plate, 1.0 - smoothstep(-pw, 0.0, face_));
		// 아래의 금빛 단자
		float pin = max(max(-58.0 - u.x, u.x - 30.0), max(47.0 - u.y, u.y - 57.0));
		float gap_ = 1.0 - groove(u.x + 58.0, 7.3, 1.8, pw);
		shell = mix(shell, vec3(0.42, 0.29, 0.10) * dim_, (1.0 - smoothstep(-pw, 0.0, pin)) * gap_ * 0.9);
		// 가운데의 좁은 틈. 빛의 실이 촘촘히 들어 있고 숨 쉬듯 밝아졌다 어두워진다
		float slot = length(vec2(max(abs(u.x) - 64.0, 0.0), u.y + 3.5)) - 7.5;
		float breath = 0.80 + 0.20 * sin(clock * 1.35);
		shell += CYAN * 0.20 * on * breath * exp(-max(slot, 0.0) / 9.0);
		if (slot < 0.0) {
			float wire = 0.30 + 1.20 * grain(vec2(u.x * 0.055, 0.37), pw * 0.055);
			float band = smoothstep(5.2 + pw, 4.0, abs(u.y + 3.5)) * smoothstep(66.0, 60.0, abs(u.x));
			vec3 c = vec3(0.004, 0.012, 0.016);
			c += mix(CYAN, vec3(0.80, 0.97, 1.0), 0.55 * smoothstep(0.7, 1.3, wire)) * wire * band * 1.25 * breath;
			shell = mix(shell, c * on, 1.0 - smoothstep(-1.2 - pw, -1.2, slot));
		}
		col = mix(col, shell, 1.0 - smoothstep(-pw, 0.0, rim));
	}
	return col;
}

vec4 machine_eye(vec2 q, float fw) {
	float r = length(q);
	if (r > 1.34) return vec4(0.0);
	float a = atan(q.y, q.x);
	vec2 dir = q / max(r, 1e-4);
	float glowing = 0.30 + 0.70 * core;
	float seam = fw * 1.4;
	vec3 col = vec3(0.002, 0.002, 0.004);
	// 뜬 정도. 멀리서는 가는 틈이고 목격하는 동안 크게 열린다.
	float lift = smoothstep(0.0, 0.85, look);
	float up = mix(0.250, 0.800, lift);
	float dn = mix(0.150, 0.640, lift);
	float curve = 1.0 - sq(q.x / 1.06);
	float du = -up * curve - q.y;          // 윗눈꺼풀 가장자리에서 위로 떨어진 거리
	float dd = q.y - dn * curve;           // 아랫눈꺼풀
	if (r > 1.03) {
		// 바깥 틀. 둥근 단면이라 위쪽만 희미하게 빛을 받는다.
		float h = clamp((r - 1.185) / 0.155, -1.0, 1.0);
		float nz = sqrt(max(0.0, 1.0 - h * h));
		float g = grain(vec2(a * 1.6, r * 0.9), fw * 1.3);
		vec3 base = vec3(0.118, 0.126, 0.152) * (0.55 + 0.90 * g);
		col = base * (0.12 + 0.72 * max(0.0, -dir.y * h * 0.9 + nz * 0.36));
		col += base * VIOLET * 2.2 * glowing * lift * sq(max(0.0, -h));
		col *= 1.0 - 0.86 * groove(a, 0.3927, 0.016, seam);
		float ba = (fract(a / 0.3927) - 0.5) * 0.3927 * r;
		vec2 bv = vec2(ba, r - 1.215);
		col = mix(col, vec3(0.012), 1.0 - smoothstep(0.024, 0.024 + seam, length(bv)));
		col += vec3(0.06, 0.066, 0.082) * (1.0 - smoothstep(0.012, 0.012 + seam, length(bv + vec2(0.004, -0.006))));
	} else if (r < 1.0 && max(du, dd) < 0.0) {
		col = iris(q, r, a, fw, glowing);
		// 눈꺼풀이 드리우는 그늘
		col *= smoothstep(0.0, 0.17, -du) * smoothstep(0.0, 0.07, -dd);
	} else if (r < 1.0) {
		// 눈꺼풀. 공의 겉면을 따라 휜 강판이 세 겹으로 겹친다.
		float d = max(du, dd);
		bool top = du > dd;
		float nz = sqrt(max(0.0, 1.0 - r * r));
		float g = grain(vec2(q.x * 0.9, d * 1.3 + (top ? 0.0 : 0.5)), fw * 1.3);
		float c = cloud(q * 0.5, fw * 0.5);
		float band = d < 0.075 ? d / 0.075 : (d < 0.300 ? (d - 0.075) / 0.225 : clamp((d - 0.300) / 0.40, 0.0, 1.0));
		vec3 base = vec3(0.128, 0.137, 0.166) * (0.42 + 0.72 * g + 0.40 * c);
		float light = top ? 0.10 + 0.62 * max(0.0, -q.y) * (0.45 + 0.55 * nz) : 0.06 + 0.16 * nz * (1.0 - q.y);
		col = base * light;
		// 판마다 아래쪽 모서리가 빛을 받고 그 밑에 그늘이 진다
		float lipw = 0.012 + seam;
		float ws = d < 0.075 ? 0.075 : (d < 0.300 ? 0.225 : 0.40);
		col += vec3(0.115, 0.125, 0.150) * (1.0 - smoothstep(0.0, lipw, band * ws)) * (top ? 0.75 : 0.30);
		col *= 1.0 - 0.72 * smoothstep(1.0 - (0.030 + seam) / ws, 1.0, band) * step(d, 0.300);
		// 틈에서 새는 보랏빛이 가장자리를 물들인다
		col += VIOLET * glowing * (0.34 + 0.30 * lift) * exp(-d * 26.0) * smoothstep(1.0, 0.72, abs(q.x));
		// 세로 이음매와 볼트
		float sx = abs(abs(q.x + (top ? 0.06 : -0.10)) - (top ? 0.36 : 0.30));
		col *= 1.0 - 0.70 * (1.0 - smoothstep(0.003, 0.003 + seam, sx)) * step(0.075, d);
		vec2 bv = vec2(abs(abs(q.x) - 0.52), d - 0.19);
		col = mix(col, vec3(0.010), 1.0 - smoothstep(0.020, 0.020 + seam, length(bv)));
		col *= smoothstep(1.0, 0.965, r) * 0.7 + 0.3;
	}
	return vec4(col, 1.0 - smoothstep(1.34 - fw * 1.5, 1.34, r));
}

// 눈을 붙드는 굵은 전선과 버팀대. 눈보다 조금 뒤의 세로 평면에 놓인다.
float cable(vec2 p, vec2 a, vec2 b, float sag, float w, float fw, out float h) {
	float t = clamp((p.x - a.x) / (b.x - a.x + 1e-4), 0.0, 1.0);
	if (abs(b.x - a.x) < abs(b.y - a.y)) t = clamp((p.y - a.y) / (b.y - a.y + 1e-4), 0.0, 1.0);
	vec2 c = mix(a, b, t) + vec2(0.0, sag * 4.0 * t * (1.0 - t));
	vec2 along = normalize(b - a);
	float d = dot(p - c, vec2(-along.y, along.x));
	h = clamp(d / w, -1.0, 1.0);
	float ends = step(0.001, t) * step(t, 0.999);
	return (1.0 - smoothstep(w - fw, w + fw, abs(d))) * ends;
}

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
			float rr = length(p.xy - EYE.xy);
			col *= 1.0 - 0.60 * groove(rr, 74.0, 3.0, fp);
			col *= 1.0 - 0.50 * groove(atan(p.y - EYE.y, p.x), 0.5236, 0.012, fp / max(rr, 60.0));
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
		// 코어까지 이어지는 굵은 전선 다발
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

	// 젖은 바닥에 비친 등과 코어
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
		if (core > 0.0) {
			vec2 e = p.xy + rl.xy * (EYE.z - p.z) - EYE.xy + vec2(rough * 46.0, 0.0);
			float dd = length(e * vec2(1.0, 0.55)) / ER;
			vec3 refl = VIOLET * exp(-sq(dd * 0.95)) * 1.5 + CYAN * exp(-sq(dd * 4.2)) * (0.4 + 1.8 * look);
			res += refl * core * (0.45 + 0.55 * look) * fres * (0.30 + 0.90 * wet) * 0.85;
		}
	}

	// 코어와 그것을 붙든 전선
	float de = EYE.z - cam_z;
	if (t > de && core > 0.0) {
		vec2 e = rd.xy * de - EYE.xy;
		float fw = de / focal;
		if (kind >= 2) {
			float h;
			for (int j = 0; j < 8; j++) {
				float s = j < 4 ? -1.0 : 1.0;
				float m = float(j % 4);
				vec2 a = vec2(s * (118.0 + 16.0 * m), -96.0 + 38.0 * m);
				vec2 b = vec2(s * (470.0 - 60.0 * m * step(m, 1.5)), -360.0 + 128.0 * m);
				float w = 9.0 - 1.4 * m;
				float c = cable(e, a, b, 30.0 + 18.0 * m, w, fw, h);
				if (c > 0.0) {
					vec3 body = vec3(0.030, 0.031, 0.040) + VIOLET * 0.20 * core * exp(-length(e) / 260.0) * max(0.0, 0.3 + 0.7 * h);
					res = mix(res, body, c);
				}
			}
		}
		vec4 m = machine_eye(e / ER, fw / ER);
		res = mix(res, m.rgb * (0.40 + 1.30 * core), m.a);
		t = mix(t, de, m.a);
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
	if (core > 0.0) {
		float g = haze(o, dir, far, EYE - vec3(0.0, 0.0, 24.0));
		// 빛은 눈꺼풀 틈에서 새므로, 눈앞에서는 옅고 둘레로 갈수록 번진다
		vec2 e = (rd.xy * de - EYE.xy) / ER;
		float er = length(e);
		res += VIOLET * core * g * (1.1 + 1.3 * look) * (0.18 + 0.82 * smoothstep(0.35, 1.25, er));
		res += CYAN * core * look * 0.16 * exp(-sq(er / 0.30));
	}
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
