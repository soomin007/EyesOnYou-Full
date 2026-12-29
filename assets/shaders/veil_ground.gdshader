shader_type canvas_item;
render_mode unshaded, blend_add;

// 불이 꺼진 방에서 VEIL 이 그려 주는 바닥과 발판의 끝(scripts/stage/StageDark.gd).
// 요원의 둘레는 또렷하고 멀어질수록 옅다. 처음에는 요원의 자리에서 퍼져 나가는 물결이 지나간 데부터 켜진다.
// 구운 방에서는 바닥의 앞 모서리가 요원의 줄보다 앞에 있다. 줄은 그 모서리를 따라 긋고, UV.x 에 모서리의 깊이가 들어 있다.

uniform vec2 me = vec2(0.0);
uniform vec2 wave_at = vec2(0.0);
uniform float wave_r = 0.0;
uniform vec3 tone : source_color = vec3(0.42, 0.86, 1.0);
uniform float shown = 1.0;          // VEIL 과 이어진 정도. 방해 장치에 가까워지면 0 이 된다(StageNight)
uniform float keep = 1.0;           // 물결이 지나간 자리에 줄이 남는 정도. 눈을 잃은 VEIL 은 소리가 닿은 순간만 짚는다(NightRail)

uniform vec3 taken = vec3(0.0);     // 옛 VEIL 이 차지한 자리의 한가운데와 반지름. 그 속의 줄은 보랏빛이다(FinalClose)
const vec3 OLD = vec3(0.72, 0.42, 1.0);      // FinalWork.VIOLET

global uniform float view_lift;      // baked.gdshader 와 같은 값
const float EYE_D = 1300.0;
const float EYE_UP = 190.0;

varying vec2 v_w;

void vertex() {
	v_w = VERTEX;
	vec2 eye = (inverse(SCREEN_MATRIX * CANVAS_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xy - vec2(0.0, EYE_UP + view_lift);
	VERTEX += (VERTEX - eye) * (UV.x / (EYE_D - UV.x));
}

void fragment() {
	float y = abs(UV.y) * 5.0;
	float px = fwidth(UV.y) * 5.0;
	float line = 1.0 - smoothstep(0.75, 0.75 + max(px, 0.7), y);
	float glow = exp(-y / 1.9) * 0.24;
	float gone = distance(v_w, wave_at) - wave_r;
	float on = 1.0 - smoothstep(-30.0, 0.0, gone);
	float front = exp(-pow((gone + 34.0) / 70.0, 2.0));
	float near = 1.0 - smoothstep(220.0, 780.0, distance(v_w, me));
	float a = (line + glow) * COLOR.a * (on * (0.15 + 0.62 * near) * keep + 0.75 * front * on);
	float stolen = taken.z <= 0.0 ? 0.0 : 1.0 - smoothstep(taken.z - 60.0, taken.z, distance(v_w, taken.xy));
	COLOR = vec4(mix(tone, OLD, stolen) * a * shown, 1.0);
}
