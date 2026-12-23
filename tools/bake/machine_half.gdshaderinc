// 큰 기계를 UNIT 만큼 줄여 굽는 다리. 부품 파일은 form 과 coat 를 게임 픽셀로 적는다. 쓰는 까닭은 machine_parts.gdshaderinc 머리말에 있다.

vec2 shape(vec3 p) {
	vec2 r = form(p * UNIT);
	return vec2(r.x / UNIT, r.y);
}

void paint(vec3 p, vec3 n, float id, float worn, float pit, out vec3 col, out float shine, out float glow) {
	coat(p * UNIT, n, id, worn, pit, col, shine, glow);
}
