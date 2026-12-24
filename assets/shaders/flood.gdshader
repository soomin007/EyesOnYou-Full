shader_type canvas_item;

// 차오른 물의 윗면. 앞의 수면 선은 WaterLevel 이 그리고, 이 판은 그 선에서 뒷벽까지 물러난다. 구운 방에서만 BakedRoom 이 단다.
//   UV      = 물 위의 자리(x, z)
//   CUSTOM0 = 벽에 난 통로의 왼쪽과 오른쪽, 들머리의 z. 통로 속의 물은 들머리 너머로 보이는 만큼만 남긴다. z 가 0 이면 막힘 없는 물이다

const float EYE_D = 1300.0;               // baked.gdshader 와 같은 눈
const float EYE_UP = 190.0;

global uniform float view_lift;           // baked.gdshader 와 같은 값
uniform sampler2D cloud_tex : repeat_enable, filter_linear;
uniform float level = 0.0;                // 수면의 높이
uniform float beat = 0.0;                 // WaterLevel 의 물결이 흐른 시간. 앞 끝이 그 선과 함께 오르내린다

uniform vec4 stand[6];                    // 물 위로 솟은 덩어리: 왼쪽, 오른쪽, 윗면, 아랫면
uniform vec2 stand_z[6];                  // 그 덩어리의 뒤와 앞
uniform int stand_n = 0;

varying vec2 at;
varying flat vec2 eye;

// 눈에서 물의 한 점까지 가는 길이 덩어리에 막힌 정도. 앞에 선 계단집이나 발판이 그 뒤의 물을 가리게 한다
float behind(vec3 p) {
	vec3 o = vec3(eye, EYE_D);
	vec3 d = p - o;
	d.x = abs(d.x) < 0.01 ? 0.01 : d.x;
	float shut = 0.0;
	for (int i = 0; i < stand_n; i++) {
		vec3 t0 = (vec3(stand[i].x, stand[i].z, stand_z[i].x) - o) / d;
		vec3 t1 = (vec3(stand[i].y, stand[i].w, stand_z[i].y) - o) / d;
		vec3 a = min(t0, t1);
		vec3 b = max(t0, t1);
		float from = max(a.x, max(a.y, a.z));
		float span = min(min(b.x, min(b.y, b.z)), 1.0) - from;
		shut = max(shut, clamp(span / max(fwidth(span), 0.000001) + 0.5, 0.0, 1.0));
	}
	return shut;
}

void vertex() {
	eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy - vec2(0.0, EYE_UP + view_lift);
	at = UV;
	float swell = 2.8 * sin(UV.x * 0.017 + beat * 1.5) + 1.6 * sin(UV.x * 0.043 - beat * 2.1);
	vec2 p = vec2(UV.x, level + swell * smoothstep(-130.0, 0.0, UV.y));
	p = eye + (p - eye) * EYE_D / (EYE_D - UV.y);
	if (CUSTOM0.z < -1.0) {
		float s = EYE_D / (EYE_D - CUSTOM0.z);
		p.x = clamp(p.x, eye.x + (CUSTOM0.x - eye.x) * s, eye.x + (CUSTOM0.y - eye.x) * s);
	}
	VERTEX = level > eye.y ? p : vec2(0.0);      // 눈이 물보다 낮으면 윗면은 보이지 않는다
}

void fragment() {
	vec2 g = vec2(at.x * 0.0026, at.y * 0.0060);
	float a = textureLod(cloud_tex, g + vec2(TIME * 0.023, TIME * 0.029), 0.0).r;
	float b = textureLod(cloud_tex, g * vec2(2.3, 1.6) + vec2(TIME * 0.036, TIME * -0.050), 0.0).r;
	float crest = max(1.0 - abs(a - b) * 7.0, 0.0);
	crest *= crest * smoothstep(0.42, 0.66, a);
	COLOR = vec4(COLOR.rgb * (0.88 + 1.5 * crest), min(COLOR.a * (1.0 + 0.5 * crest), 1.0) * (1.0 - behind(vec3(at.x, level, at.y))));
}
