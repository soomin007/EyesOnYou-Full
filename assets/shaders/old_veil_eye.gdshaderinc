// 옛 VEIL 의 눈. 작은 두건(old_veil)과 큰 두건(big_hood)이 함께 쓴다. 세로로 길고 모서리가 둥근 눈이고, 위쪽 끝만 천천히 피어오른다.

float hash(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }

float soft_noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i.x + i.y * 57.0), b = hash(i.x + 1.0 + i.y * 57.0), c = hash(i.x + (i.y + 1.0) * 57.0), d = hash(i.x + 1.0 + (i.y + 1.0) * 57.0);
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// 수 하나에 접어 둔 방향을 편다. 접는 쪽은 OldVeil.Hood._fold 다
vec3 unfold(float f) {
	float up = floor(f / 4096.0);
	vec2 e = vec2(f - up * 4096.0, up) / 4095.0 * 2.0 - 1.0;
	vec3 n = vec3(e, 1.0 - abs(e.x) - abs(e.y));
	float t = clamp(-n.z, 0.0, 1.0);
	return normalize(n + vec3(n.x >= 0.0 ? -t : t, n.y >= 0.0 ? -t : t, 0.0));
}

float lump(vec2 q, vec2 r) {
	vec2 u = pow(abs(q) / r, vec2(2.35));
	return (pow(u.x + u.y, 1.0 / 2.35) - 1.0) * min(r.x, r.y);
}

// x 몸, y 가운데의 흰빛, z 번진 빛. e 는 가운데와 반너비와 반높이, l 은 위 눈꺼풀이 내려온 몫과 그 기울기와 밝기와 일렁이는 정도다
vec3 eye(vec2 p, vec4 e, vec4 l, float px, float clock) {
	vec2 q = p - e.xy, r = max(e.zw, vec2(0.25));
	float up = clamp(-q.y / 12.0, 0.0, 1.4);
	q.y += max(l.w, 0.0) * up * up * 4.5 * soft_noise(vec2(q.x * 0.15 + 9.0, p.y * 0.075 + clock * 0.80));      // 위쪽 끝만 천천히 피어오른다
	float d = lump(q, r);
	float R = r.x * 3.2, top = length(vec2(q.x, q.y - l.y * q.x + r.y * (1.0 - 2.0 * l.x) - R)) - R;      // 위 눈꺼풀
	float near = max(3.0 - abs(d - top), 0.0);
	d = max(d, top) + near * near / 12.0;                // 눈꺼풀과 만나는 모서리를 둥글린다
	float open = clamp(r.y / 4.0, 0.0, 1.0), soft = max(0.6 * px, -l.w);
	float body = smoothstep(soft, -soft, d) * l.z * open;
	float core = body * smoothstep(0.0, -0.60 * min(r.x, r.y), d);
	float far = max(d, 0.0);
	return vec3(body, core, (0.42 * exp(-far / 3.6) + 0.30 * exp(-far / 15.0)) * l.z * open);
}
