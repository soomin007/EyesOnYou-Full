// 폭발, 총구, 전기처럼 잠깐 켜지는 빛. 벽(backdrop)과 인물(actor) 셰이더가 함께 읽는다.
// scripts/gfx/FxLight.gd 가 가까이 있는 밝은 빛부터 여섯 자리를 채운다. 빛이 없으면 첫 자리의 거리가 0 이라 바로 빠져나간다.
//   fxl_pN = xy 월드 자리, z 빛이 닿는 거리(px), w 벽에서 앞으로 나온 높이(px)
//   fxl_cN = rgb 세기

global uniform vec4 fxl_p0;
global uniform vec4 fxl_p1;
global uniform vec4 fxl_p2;
global uniform vec4 fxl_p3;
global uniform vec4 fxl_p4;
global uniform vec4 fxl_p5;
global uniform vec4 fxl_c0;
global uniform vec4 fxl_c1;
global uniform vec4 fxl_c2;
global uniform vec4 fxl_c3;
global uniform vec4 fxl_c4;
global uniform vec4 fxl_c5;

// wrap 이 크면 빛이 옆과 뒤로도 조금 돌아 들어간다. 벽은 0, 둥근 몸은 0.3 쯤이 알맞다.
vec3 fxl_one(vec4 p, vec3 col, vec2 at, vec3 n, float wrap) {
	vec2 d = p.xy - at;
	float r2 = dot(d, d) / max(p.z * p.z, 1.0);
	if (r2 >= 1.0) {
		return vec3(0.0);
	}
	float fall = (1.0 - r2) * (1.0 - r2);
	float facing = (dot(n, normalize(vec3(d, p.w))) + wrap) / (1.0 + wrap);
	return col * fall * max(facing, 0.0);
}

// at 은 월드 자리, n 은 화면 기준 법선(x 오른쪽, y 아래, z 보는 사람 쪽)
vec3 fx_light(vec2 at, vec3 n, float wrap) {
	if (fxl_p0.z < 1.0) {
		return vec3(0.0);
	}
	vec3 sum = fxl_one(fxl_p0, fxl_c0.rgb, at, n, wrap);
	sum += fxl_one(fxl_p1, fxl_c1.rgb, at, n, wrap);
	sum += fxl_one(fxl_p2, fxl_c2.rgb, at, n, wrap);
	sum += fxl_one(fxl_p3, fxl_c3.rgb, at, n, wrap);
	sum += fxl_one(fxl_p4, fxl_c4.rgb, at, n, wrap);
	sum += fxl_one(fxl_p5, fxl_c5.rgb, at, n, wrap);
	return sum;
}
