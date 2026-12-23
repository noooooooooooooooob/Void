// 흩날리는 단풍잎 (AirParticles 의 층). 640×360 격자를 구역으로 나눠 구역마다 잎 하나, 구역 전체가 바람 방향으로 흘러간다
shader_type canvas_item;
uniform vec2 grid = vec2(640.0, 360.0);
uniform vec2 block = vec2(64.0, 48.0);
uniform vec2 wind = vec2(-16.0, 13.0); // 칸/초
uniform float density = 0.0; // 잎이 있는 구역의 비율
uniform float seed = 0.0;
uniform bool big = false; // 켜면 바닥 낙엽만 한 7×7 단풍 모양, 끄면 2~3픽셀
uniform vec4 dark : source_color = vec4(0.55, 0.12, 0.12, 1.0);
uniform vec4 light : source_color = vec4(0.92, 0.3, 0.22, 1.0);
float h(vec2 p) { return fract(sin(dot(p + seed, vec2(127.1, 311.7))) * 43758.5453); }
// 7×7 비트 그림 네 장 (도는 모습). d = 잎 가운데에서 떨어진 칸
float leaf(vec2 d, float f) {
	if (abs(d.x) > 3.0 || abs(d.y) > 3.0) return 0.0;
	int x = int(d.x) + 3; int y = int(d.y) + 3; int row = 0;
	if (f == 0.0) { int m[7] = { 8, 42, 28, 127, 62, 20, 8 }; row = m[y]; }
	else if (f == 1.0) { int m[7] = { 0, 16, 92, 62, 28, 10, 0 }; row = m[y]; }
	else if (f == 2.0) { int m[7] = { 0, 0, 73, 62, 8, 0, 0 }; row = m[y]; }
	else if (f == 3.0) { int m[7] = { 0, 4, 29, 62, 28, 40, 0 }; row = m[y]; }
	return float((row >> x) & 1);
}
void fragment() {
	vec2 c = floor(UV * grid) - floor(wind * TIME);
	vec2 b = floor(c / block);
	float r = h(b);
	vec2 d = vec2(99.0);
	if (r < density) {
		float t = TIME * (0.8 + h(b + 3.0)) + r * 40.0;
		vec2 pos = b * block + floor(vec2(14.0, 8.0) + vec2(h(b + 5.0), h(b + 9.0)) * (block - vec2(28.0, 16.0)) + vec2(sin(t) * 9.0, abs(cos(t)) * 4.0));
		d = c - pos;
	}
	// 도는 잎: 네 가지 모양을 차례로
	float f = floor(mod(TIME * (3.0 + 3.0 * h(b + 11.0)) + r * 8.0, 4.0));
	float a = 0.0; float hi = 0.0;
	if (f == 0.0) { a = float(d.y == 0.0 && d.x >= 0.0 && d.x <= 2.0); hi = float(d.x == 1.0); a = max(a, float(d == vec2(1.0, -1.0))); }
	else if (f == 1.0) { a = float(d == vec2(0.0) || d == vec2(1.0, -1.0) || d == vec2(1.0, 0.0)); hi = float(d.y == -1.0); }
	else if (f == 2.0) { a = float(d.x == 1.0 && d.y >= -1.0 && d.y <= 0.0); hi = 1.0; }
	else { a = float(d == vec2(0.0) || d == vec2(1.0, 1.0) || d == vec2(1.0, 0.0)); hi = float(d.x == 0.0); }
	if (big) { a = leaf(d, f); hi = float(d.x + d.y < 0.0); }
	// 양이 변할 때 툭 사라지지 않고 서서히
	vec4 col = mix(dark, light, hi);
	COLOR = vec4(col.rgb, col.a * a * clamp((density - r) * 12.0, 0.0, 1.0));
}
