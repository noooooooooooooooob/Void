// 반딧불 (AirParticles 의 층). 640×360 격자의 구역마다 하나가 제자리를 맴돌며 천천히 깜빡인다
shader_type canvas_item;
render_mode unshaded;
uniform vec2 grid = vec2(640.0, 360.0);
uniform vec2 block = vec2(40.0, 30.0);
uniform float density = 0.0; // 반딧불이 있는 구역의 비율
uniform float seed = 0.0;
uniform vec4 light : source_color = vec4(1.0);
uniform vec4 dark : source_color = vec4(1.0);
float h(vec2 p) { return fract(sin(dot(p + seed, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 c = floor(UV * grid);
	vec2 b = floor(c / block);
	float r = h(b);
	float a = 0.0; float core = 0.0;
	// 하늘 위쪽엔 없음, 난간 근처와 바닥에 많이
	float here = density * smoothstep(90.0, 180.0, b.y * block.y);
	if (r < here) {
		float t = TIME * (0.25 + 0.35 * h(b + 3.0)) + r * 50.0;
		vec2 pos = b * block + floor(block * 0.5 + vec2(sin(t) + sin(t * 2.3 + r * 6.0) * 0.5, cos(t * 1.3) + sin(t * 1.9) * 0.4) * (block * 0.5 - 4.0) * 0.6);
		vec2 d = abs(c - pos);
		float pulse = smoothstep(0.1, 0.9, sin(t * 3.1 + r * 20.0) * 0.5 + 0.5);
		core = float(d == vec2(0.0)) * pulse;
		a = core + (d.x + d.y == 1.0 ? 0.42 : (d.x + d.y == 2.0 ? 0.13 : 0.0)) * pulse;
	}
	// 양이 변할 때 툭 사라지지 않고 서서히
	vec4 col = core > 0.0 ? light : dark;
	COLOR = vec4(col.rgb * (1.0 + core * 1.2), col.a * a * clamp((here - r) * 12.0, 0.0, 1.0));
}
