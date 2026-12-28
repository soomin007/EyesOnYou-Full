shader_type canvas_item;

// 최종 보스의 방에 떠오르는 옛 VEIL 의 글씨(scripts/final/FinalVoice.gd). 낡은 화면의 주사선처럼 글자를 이루는 점 줄 사이가 어둡다.
// 글자에 붙은 자리로 재므로, 부서져 돌아가도 줄이 글자를 따라간다. 창이 작아 한 줄이 두 점보다 얇아지면 넣지 않는다.
uniform float dot_tall = 4.0;       // 점 하나의 높이(글자의 자리로 잰 것)
uniform float thin = 0.30;          // 그 가운데 어두운 몫
uniform float dim = 0.80;

varying float v_y;

void vertex() {
	v_y = VERTEX.y / dot_tall;
}

void fragment() {
	float e = fwidth(v_y);
	float row = fract(v_y);
	float slit = smoothstep(1.0 - thin - e * 0.5, 1.0 - thin + e * 0.5, row);
	COLOR.rgb *= 1.0 - dim * slit * (1.0 - smoothstep(0.42, 0.62, e));
}
