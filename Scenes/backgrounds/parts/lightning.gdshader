// 먼 하늘의 번개 줄기 (Lightning 의 자식 Bolt). 640×360 격자에 맞춘 꺾인 선 하나와 가지 둘
shader_type canvas_item;
render_mode unshaded;
uniform vec2 grid = vec2(640.0, 360.0);
uniform float seed = 0.0; // 줄기 모양
uniform float x0 = 410.0; // 가로 자리 (격자 칸)
uniform float power = 0.0; // 진하기 0~1
float h(float p) { return fract(sin(p * 127.1 + seed * 31.7) * 43758.5453); }
float n(float p) { float i = floor(p); return mix(h(i), h(i + 1.0), fract(p)) - 0.5; }
float path(float y) { return floor(x0 + n(y / 26.0) * 70.0 + n(y / 7.0 + 50.0) * 16.0); }
// 줄기 s 줄에서 갈라져 dir 쪽으로 뻗는 가지
float limb(float y, float s, float dir) { return floor(path(s) + (y - s) * dir + n(y / 6.0 + s) * 12.0); }
float dist(float x, float a, float b) { return max(max(min(a, b) - x, x - max(a, b)), 0.0); }
void fragment() {
	vec2 c = floor(UV * grid);
	float d = dist(c.x, path(c.y), path(c.y + 1.0));
	float a = d == 0.0 ? 1.0 : (d == 1.0 ? 0.35 : (d < 4.0 ? 0.1 : 0.0));
	for (int i = 0; i < 2; i++) {
		float s = 18.0 + float(i) * 34.0 + floor(h(float(i) + 90.0) * 14.0);
		float dir = (i == 0 ? 1.0 : -1.0) * (0.7 + h(float(i) + 70.0) * 0.6);
		if (c.y >= s && c.y < s + 46.0) {
			float e = dist(c.x, limb(c.y, s, dir), limb(c.y + 1.0, s, dir));
			a = max(a, (e == 0.0 ? 0.6 : (e == 1.0 ? 0.15 : 0.0)) * (1.0 - (c.y - s) / 60.0));
		}
	}
	COLOR = vec4(vec3(0.85, 0.92, 1.0) * (d == 0.0 ? 1.8 : 1.1), a * power);
}
