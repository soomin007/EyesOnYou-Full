// 어두운 방에서 켜져 있는 감시 화면(scripts/night/NightScreen.gd). 구운 방 그림(baked.gdshader)만 쓴다.
// 등은 갓에서 바닥으로 벌어지는 빛이지만 화면은 벽 한 면이 통째로 빛나므로, 빛이 드는 자리도 벽 앞의 네모난 칸이다.
// 켜진 화면이 하나도 없으면 panels() 가 0 이고, 부르는 쪽의 값은 조금도 달라지지 않는다.

uniform vec4 panel_at[6];                 // x 왼쪽 끝, y 오른쪽 끝, z 화면의 윗변, w 빛이 닿는 바닥
uniform int panel_n = 0;
uniform vec4 glass_at[18];                // 구운 그림에서 켜져 있는 화면 하나하나의 유리: x 왼쪽, y 위, z 오른쪽, w 아래. 방 파일의 rig()["screens"] 가 적는다
uniform float glass_on[18];               // 그 화면이 켜진 정도(0~1)
uniform int glass_n = 0;

const float PANEL_WALL = -335.0;          // 이보다 뒤에 있는 면은 화면이 걸린 벽이다. 앞은 조작대와 바닥이다

// 한 벌의 화면 가운데 아직 켜져 있는 몫(0~1). 유리는 저마다 제 밝기를 따르고, 화면 앞의 바닥과 조작대는 가까운 화면들의 밝기를 고르게 섞어 받는다.
// 그래서 화면이 하나씩 꺼지는 동안 바닥에 세로로 자른 듯한 금이 생기지 않는다.
float panel_left(vec4 p, vec3 at) {
	bool wall = at.z < PANEL_WALL;
	float sum = 0.0;
	float all = 0.0001;
	for (int j = 0; j < glass_n; j++) {
		vec4 g = glass_at[j];
		float mid = (g.x + g.z) * 0.5;
		if (mid > p.x && mid < p.y) {
			vec2 d = max(max(g.xy - at.xy, at.xy - g.zw), 0.0);
			float far = wall ? length(d) / 5.0 : d.x / 90.0;
			float w = (g.z - g.x) * (g.w - g.y) / ((1.0 + far * far) * (1.0 + far * far));
			sum += w * glass_on[j];
			all += w;
		}
	}
	return sum / all;
}

// 켜진 화면이 이 자리를 밝히는 정도(0 어둠, 1 구운 그대로). 바닥에 놓인 빛의 끝은 게임에서 드러나고 숨는 경계이므로 딱 끊는다.
// 화면에서 멀어져 앞으로 나올수록 조금 옅고, 벽에서는 화면 둘레로 빛이 번진다.
float panels(vec3 at) {
	float k = 0.0;
	for (int i = 0; i < panel_n; i++) {
		vec4 p = panel_at[i];
		float out_ = max(p.x - at.x, at.x - p.y);
		float deep = clamp(-at.z / 390.0, 0.0, 1.0);
		float box = smoothstep(4.0, -4.0, out_) * mix(0.72, 1.0, deep);
		float halo = 0.34 * exp(-max(out_, 0.0) / 46.0) * smoothstep(0.35, 0.95, deep);
		float up = exp(-max(p.z - at.y, 0.0) / 34.0) * exp(-max(at.y - p.w, 0.0) / 13.0);
		k = max(k, max(box, halo) * up * panel_left(p, at));
	}
	return k;
}

// 비치던 방이 사라지고 어두운 유리로 남은 정도. 꺼진 화면의 유리에는 천장의 모서리만 비스듬히 비친다. glass 에 유리의 색을 담는다.
float panel_dead(vec3 at, out vec3 glass) {
	glass = vec3(0.0);
	if (at.z > PANEL_WALL) {
		return 0.0;
	}
	for (int j = 0; j < glass_n; j++) {
		vec4 g = glass_at[j];
		vec2 d = max(g.xy - at.xy, at.xy - g.zw);
		float in_ = smoothstep(0.6, -0.6, max(d.x, d.y));
		if (in_ > 0.0) {
			vec2 u = (at.xy - g.xy) / (g.zw - g.xy);
			float slant = u.x + u.y * 0.62 - 0.55 - 0.13 * sin(float(j) * 2.4);
			glass = vec3(0.096, 0.112, 0.142) * (0.45 + (1.0 - 0.8 * u.y) * (0.35 + 2.3 * smoothstep(0.24, 0.05, abs(slant))));
			return in_ * (1.0 - glass_on[j]);
		}
	}
	return 0.0;
}
