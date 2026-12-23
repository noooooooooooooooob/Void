// 비의 빗줄기 (Rain 의 Far·Near). 640×360 픽셀 격자의 칸 단위로 그린다. 열마다 빗줄기 하나가 되풀이해 떨어진다.
// 장면 어둠을 같이 받아 밤에는 옅어진다. density·tint·grid 는 Rain 스크립트가 넣는다.
shader_type canvas_item;
uniform vec2 grid = vec2(640.0, 360.0); // 화면에 보이는 칸 수
uniform float density = 0.2;  // 비가 내리는 열의 비율
uniform float len = 12.0;     // 빗줄기 길이 (칸)
uniform float speed = 520.0;  // 떨어지는 빠르기 (칸/초)
uniform float slant = 0.18;   // 한 칸 내려갈 때 왼쪽으로 가는 칸 수
uniform vec4 tint : source_color = vec4(0.75, 0.83, 1.0, 0.4);
uniform float seed = 0.0;
float h(float n) { return fract(sin(n * 127.1 + seed * 31.7) * 43758.5453); }
void fragment() {
	vec2 c = floor(UV * grid);
	float col = c.x + floor(c.y * slant);
	float a = 0.0;
	if (h(col) < density) {
		float p = grid.y * (0.6 + h(col + 0.3)) + len;
		float head = floor(mod(TIME * speed * (0.85 + 0.3 * h(col + 0.7)) + h(col + 0.5) * p, p));
		float d = mod(head - c.y, p);
		if (d < len) { a = d < len * 0.4 ? 1.0 : (d < len * 0.75 ? 0.6 : 0.3); }
	}
	COLOR = vec4(tint.rgb, tint.a * a);
}
