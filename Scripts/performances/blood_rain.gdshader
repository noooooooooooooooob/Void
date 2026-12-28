// 핏빛 빗줄기 (BloodRain 의 Rain). 640×360 픽셀 격자, 살짝 비스듬하게. 세기는 떨어지기 시작한 순간의 값으로 정해서
// 비가 세지는 동안 허공에서 줄기가 생기지 않는다. 먼 비는 바닥에 닿으면 사라지고 가까운 비는 화면 끝까지 간다.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 origin;
uniform float dot_size = 3.0;
uniform float top_y;
uniform float time = 0.0;
uniform float rain_time = 3.47;
uniform float pour_time = 4.57;
uniform float settle_time = 5.67;
uniform float rest = 0.18;       // 다 내린 뒤 남는 세기
uniform vec4 far_color : source_color = vec4(0.808, 0.094, 0.188, 1.0);
uniform vec4 near_color : source_color = vec4(1.0, 0.235, 0.29, 1.0);

varying vec2 at;

float hash(float a, float b) {
	return fract(sin(a * 127.1 + b * 311.7) * 43758.5453);
}

// BloodRain.heaviness 와 같은 식
float heavy_at(float t) {
	return pow(clamp((t - rain_time) / (pour_time - rain_time), 0.0, 1.0), 2.2) * (1.0 - (1.0 - rest) * smoothstep(pour_time + 0.7, settle_time, t));
}

void vertex() {
	at = VERTEX + origin;
}

void fragment() {
	vec2 p = floor(at / dot_size);
	float col = p.x + floor(p.y * 0.13);
	float heavy = heavy_at(time);
	vec4 best = vec4(0.0);
	for (float i = 0.0; i < 3.0; i += 1.0) {
		float v = 2.9 * mix(0.75, 1.25, hash(col, i + 0.1));
		float phase = hash(col, i + 0.2);
		bool near = hash(col, i + 0.3) > 0.82;
		float turn = phase + time * v;
		float start = (floor(turn) - phase) / v;
		// 열마다 정해진 순서대로 비가 세질수록 많은 열에서 떨어진다
		if (heavy_at(start) <= hash(col, i + 0.4) * 1.8) {
			continue;
		}
		float head = floor(fract(turn) * 440.0 - 60.0);
		float len = floor((near ? 30.0 : 17.0) * (0.9 + 0.6 * heavy));
		float ground = top_y + 12.0 + (360.0 - top_y) * hash(col, i + 0.5);
		float j = p.y - head;
		if (j < 0.0 || j >= len || (!near && head > ground)) {
			continue;
		}
		float a = (near ? 0.92 : 0.69) * (0.35 + 0.65 * j / len) * (0.62 + 0.38 * heavy);
		if (a > best.a) {
			best = vec4(near && j > len * 0.6 ? near_color.rgb : far_color.rgb, a);
		}
	}
	COLOR = best;
}
