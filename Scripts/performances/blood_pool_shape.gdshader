// 핏물의 모양과 두께 (BloodRain 의 Shape 안에서 그림). 640×360 격자 한 칸 = 1픽셀, R = 두께 (0 보다 크면 핏물, 클수록 깊다).
// 웅덩이(blood_pool)와 유닛 반사(unit_reflection)가 이 그림을 같이 읽는다. 차오르는 동안만 다시 그린다. 값은 BloodRain 이 넣는다.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform vec2 shape_from;    // 이 그림의 왼쪽 위가 놓이는 자리 (격자 칸)
uniform vec2 shape_size = vec2(1.0);
uniform float top_y;        // 바닥이 시작되는 줄과 끝나는 줄 (격자 칸)
uniform float bottom_y = 360.0;
uniform float time = 0.0;
uniform float level = 1.0;  // 낮을수록 핏물이 넓다
uniform vec4 spots[40];     // x, y (격자 칸), 생기는 시각, 반지름
uniform int spot_count = 0;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = floor(UV * shape_size) + shape_from;
	// 1. 원근: 멀수록 무늬가 잘고 납작하다
	float depth = clamp((p.y - top_y) / (bottom_y - top_y), 0.0, 1.0);
	vec2 g = vec2((p.x - 320.0) / (0.35 + depth) / 46.0 + 30.0, log(0.12 + depth) * 6.5 + 40.0);
	// 2. 큰 웅덩이: 자리를 한 번 비틀어 둥글둥글 이어진 모양으로
	vec2 w = g * 0.62 + (vec2(noise(g * 0.8 + 7.0), noise(g * 0.8 + 70.0)) - 0.5) * 1.3;
	float t = noise(w) * 0.76 + noise(w * 2.3 + 50.0) * 0.19 + noise(w * 5.3 + 90.0) * 0.05 - level;
	// 3. 웅덩이 둘레에만 튄 작은 방울 (칸마다 많아야 하나)
	vec2 c = g * 3.2;
	vec2 id = floor(c);
	if (t > -0.13 && hash(id + 41.0) < 0.42) {
		float r = 0.10 + 0.24 * hash(id + 3.0) * hash(id + 9.0);
		vec2 mid = vec2(0.36) + 0.28 * vec2(hash(id + 11.0), hash(id + 23.0));
		t = max(t, (r - length(c - id - mid)) * 0.16);
	}
	// 4. 큰 방울이 떨어진 자리: 그 순간 생겨 0.6초 동안 번진다
	float rough = (noise(p * 0.18) - 0.5) * 7.0;
	for (int i = 0; i < spot_count; i++) {
		if (time > spots[i].z) {
			float grown = spots[i].w * mix(0.4, 1.0, smoothstep(0.0, 0.6, time - spots[i].z));
			t = max(t, (grown - length((p - spots[i].xy) * vec2(1.0, 2.6)) - rough) * 0.012);
		}
	}
	COLOR = vec4(t, 0.0, 0.0, 1.0);
}
