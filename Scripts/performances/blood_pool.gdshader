// 바닥에 차오르는 핏물 (BloodRain 의 Pool). 640×360 픽셀 격자. 바닥 원근에 맞춘 얼룩 무늬에서 level 보다 높은 곳만 핏물이다.
// 방울이 떨어진 자리(spots)에는 그 순간 핏자국이 생겨 0.6초 동안 번진다 (다시 줄지 않는다). 값은 BloodRain 스크립트가 넣는다.
shader_type canvas_item;
render_mode unshaded;

uniform vec2 origin;        // 이 노드의 자리 (바닥 좌표, px)
uniform float dot_size = 3.0;
uniform float top_y;        // 바닥이 시작되는 줄과 끝나는 줄 (격자 칸)
uniform float bottom_y = 360.0;
uniform float time = 0.0;
uniform float level = 1.0;  // 낮을수록 핏물이 넓다
uniform vec4 spots[40];     // x, y (격자 칸), 생기는 시각, 반지름
uniform int spot_count = 0;
uniform vec4 blood : source_color = vec4(0.216, 0.008, 0.032, 0.8);
uniform vec4 shine : source_color = vec4(0.62, 0.09, 0.13, 0.9);

varying vec2 at;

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

void vertex() {
	at = VERTEX + origin;
}

void fragment() {
	vec2 p = floor(at / dot_size);
	// 1. 원근: 멀수록 무늬가 잘고 납작하다
	float depth = clamp((p.y - top_y) / (bottom_y - top_y), 0.0, 1.0);
	vec2 g = vec2((p.x - 320.0) / (0.35 + depth) / 46.0 + 30.0, log(0.12 + depth) * 9.0 + 40.0);
	float h = noise(g) * 0.68 + noise(g * vec2(2.3, 2.1) + 50.0) * 0.24 + noise(g * vec2(5.0, 4.0) + 90.0) * 0.08;
	bool pool = h > level;
	// 2. 방울이 떨어진 자리의 핏자국
	float rough = (noise(p * 0.18) - 0.5) * 9.0;
	for (int i = 0; i < spot_count; i++) {
		vec2 d = (p - spots[i].xy) * vec2(1.0, 2.6);
		float grown = spots[i].w * mix(0.4, 1.0, smoothstep(0.0, 0.6, time - spots[i].z));
		pool = pool || (time > spots[i].z && length(d) + rough < grown);
	}
	if (!pool) {
		discard;
	}
	// 3. 깊은 곳에 가로로 길게 빛이 비친다
	bool lit = h > 0.6 && noise(g * vec2(1.2, 7.0) + 20.0) > 0.74;
	COLOR = lit ? shine : blood;
}
