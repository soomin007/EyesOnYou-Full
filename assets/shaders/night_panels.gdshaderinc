// 어두운 방에서 켜져 있는 감시 화면(scripts/night/NightScreen.gd). 구운 방 그림(baked.gdshader)만 쓴다.
// 등은 갓에서 바닥으로 벌어지는 빛이지만 화면은 벽 한 면이 통째로 빛나므로, 빛이 드는 자리도 벽 앞의 네모난 칸이다.
// 켜진 화면이 하나도 없으면 panels() 가 0 이고, 부르는 쪽의 값은 조금도 달라지지 않는다.

uniform vec4 panel_at[6];                 // x 왼쪽 끝, y 오른쪽 끝, z 화면의 윗변, w 빛이 닿는 바닥
uniform float panel_on[6];                // 켜진 정도(0~1)
uniform int panel_n = 0;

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
		k = max(k, max(box, halo) * up * panel_on[i]);
	}
	return k;
}
