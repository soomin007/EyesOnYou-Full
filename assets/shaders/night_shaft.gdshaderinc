// 천장의 창살로 떨어지는 빛줄기가 방을 밝히는 정도(scripts/night/NightShafts.gd). baked.gdshader 가 쓴다.
// 요원이 걷는 면에서는 규칙이 정한 띠를 화면에 보이는 자리로 재고, 그 뒤에서는 그림을 구울 때 빛이 지나간 자리를 3D 로 잰다.
// 요원이 빛을 건널 때의 카메라에서는 둘이 화면의 같은 자리에 겹친다.

uniform vec4 shaft_at[2];                 // 걷는 면: x 바닥에 닿은 빛의 가운데, y 그 바닥의 높이, z 한 칸 내려갈 때 오른쪽으로 가는 만큼, w 반너비
uniform vec4 shaft_sky[2];                // 구운 빛: x 천장에 뚫린 구멍의 가운데, y 그 높이, z 한 칸 내려갈 때 오른쪽으로 가는 만큼, w 반너비
uniform vec2 shaft_lift[2];               // 빛이 닿은 데를 구운 그림보다 얼마나 밝히는가: x 걷는 면, y 그 뒤
uniform int shaft_n = 0;
uniform float shaft_air = 0.0;            // 안개 속에 구워 둔 빛줄기가 어둠 속에서도 남는 몫

// x 빛 속인 정도(0~1), y 그 둘레에 번진 빛(0~1), z 밝히는 배수. seen 은 화면에 보이는 자리다.
vec3 shafts(vec3 at, vec2 seen) {
	vec3 sum = vec3(0.0, 0.0, 1.0);
	float front = smoothstep(-150.0, -75.0, at.z);
	for (int i = 0; i < shaft_n; i++) {
		vec4 f = shaft_at[i];
		vec4 s = shaft_sky[i];
		float off = mix(abs(at.x - s.x - s.z * (at.y - s.y)) - s.w, abs(seen.x - f.x - f.z * (seen.y - f.y)) - f.w, front);
		float low = mix(1.0, exp(-max(at.y - f.y, 0.0) / 12.0), front);      // 바닥판의 앞면은 빛을 등지고 있다
		float k = smoothstep(6.0, -6.0, off) * low;
		if (k > sum.x) {
			sum.x = k;
			sum.z = mix(shaft_lift[i].y, shaft_lift[i].x, front);
		}
		float gone = max(off, 0.0) / 90.0;
		sum.y = max(sum.y, 0.34 * exp(-gone * gone) * low * smoothstep(f.y - 330.0, f.y - 120.0, at.y));
	}
	return sum;
}
