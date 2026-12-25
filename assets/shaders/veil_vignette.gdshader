shader_type canvas_item;
render_mode blend_mix;

// VEIL 화면 비네트: 중앙 투명 → 가장자리 시안(기본) / 검정·축소(degradation).
// 텍스처 업스케일 대신 픽셀 단위 계산 + 미세 디더로 밴딩(단계 경계)을 없앤다.
// vig: 0=기본(시안 테두리) → 1=붕괴(검정 + 반경 축소). VeilSight가 매 프레임 갱신.

uniform float vig : hint_range(0.0, 1.0) = 0.0;
uniform float time = 0.0;
uniform vec4 calm_color : source_color = vec4(0.46, 0.86, 1.0, 0.10);
uniform vec4 dark_color : source_color = vec4(0.0, 0.0, 0.02, 0.66);
uniform float radius_far = 0.62;   // 기본: 반경 큼(얇은 가장자리 테두리)
uniform float inner_far = 0.0;     // 기본: 이 거리까지는 완전히 투명(배경 색을 덮지 않게)
uniform float radius_near = 0.34;  // 붕괴: 반경 작음(중앙만 보이는 시야 축소)
// 비네트 중심(UV). 기본 화면 중심(0.5,0.5). 붕괴 시 VeilSight가 플레이어 캐릭터 위치로 옮긴다.
uniform vec2 vig_center = vec2(0.5, 0.5);
// 화면 종횡비(가로/세로). UV는 축마다 0~1이라 그대로 재면 타원(가로로 납작)이 된다 → x를 aspect로
// 보정해 픽셀 기준 원에 가깝게. VeilSight가 매 프레임 갱신.
uniform float aspect = 1.777;
// 평상시 마감. 1이면 모서리의 옅은 어둠과 화면 가장자리의 가는 시안 띠만 그린다(가운데는 손대지 않는다).
// 재밍이 시작되면 VeilSight가 0으로 내려 위의 계산으로 돌아간다.
uniform float calm_rim : hint_range(0.0, 1.0) = 1.0;
uniform vec2 screen_px = vec2(1280.0, 720.0);
uniform float rim_px = 34.0;       // 가장자리 띠의 폭. 맞았을 때의 붉은 띠(Stage._edge_flash)는 이 값을 넓혀 쓴다.
uniform float corner_dark = 0.34;
// 어둠 속에서 스스로 빛나는 것 하나(14-1 의 옛 VEIL). 자리(UV), 반지름(화면 높이의 몫), 그 둘레에서 어둠을 걷어 내는 몫.
uniform vec4 lamp = vec4(0.5, 0.5, 0.3, 0.0);

// 정렬 안 된 해시 디더. 밴딩을 1/255 수준 노이즈로 흩뜨려 그라데이션을 매끄럽게.
float dither(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
}

void fragment() {
	vec2 d = UV - vig_center;
	d.x *= aspect;   // 픽셀 기준 원에 가깝게(가로 납작 보정)
	float dist = length(d);
	float radius = mix(radius_far, radius_near, vig);
	// 중앙 투명 → 반경에서 불투명. smoothstep으로 부드러운 falloff.
	float a = smoothstep(mix(inner_far, 0.0, vig), radius, dist);
	vec4 col = mix(calm_color, dark_color, vig);
	// 붕괴 중엔 약한 맥동으로 불안정함.
	float pulse = 1.0 + 0.08 * sin(time * 4.0) * vig;
	a = a * col.a * pulse;
	if (lamp.w > 0.0) {
		vec2 to = UV - lamp.xy;
		to.x *= aspect;
		a *= 1.0 - lamp.w * vig * smoothstep(lamp.z, lamp.z * 0.3, length(to));
	}
	vec3 rgb = col.rgb * a;
	float quiet = calm_rim * (1.0 - vig);
	if (quiet > 0.0) {
		vec2 px = UV * screen_px;
		float corner = length((UV - vec2(0.5)) * vec2(aspect, 1.0));
		float dark = smoothstep(0.62, 1.12, corner) * corner_dark;
		vec2 near = pow(1.0 - clamp(min(px, screen_px - px) / rim_px, 0.0, 1.0), vec2(2.2));
		float rim = (near.x + near.y - near.x * near.y) * calm_color.a * 1.6;
		rgb = mix(rgb, calm_color.rgb * rim, quiet);
		a = mix(a, dark + rim, quiet);
	}
	float n = dither(FRAGCOORD.xy) / 255.0;
	COLOR = vec4(rgb / max(a, 0.0001), clamp(a + n, 0.0, 1.0));
}
