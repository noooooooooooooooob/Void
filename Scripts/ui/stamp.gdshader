shader_type canvas_item;
// 종이에 찍힌 도장 (Stamp 씬들). 곱게 그린 글과 테두리를 도트로 찍는다: 도트 하나를 SAMPLES×SAMPLES 번 재서 반쯤 차면 찍고,
// 잉크가 덜 묻은 자리를 비운 뒤 노드 색(Self Modulate)으로 칠한다.

/** 이 도트 수마다 한 도트씩 오른쪽이 올라간다 (0 = 반듯하게) */
uniform float rise_every = 0.0;
/** 잉크가 덜 묻은 정도 (0 = 꽉 참) */
uniform float worn : hint_range(0.0, 1.0) = 0.3;
/** 비는 자리의 무늬 번호 */
uniform float seed = 1.0;

// 도트 하나를 가로·세로로 재는 횟수 (stamp.gd 의 SAMPLES 와 같게)
const int SAMPLES = 3;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p + seed * 7.31, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + 1.0), f.x), f.y);
}

void fragment() {
	// 이 자리의 도트
	vec2 dots = round(1.0 / TEXTURE_PIXEL_SIZE / float(SAMPLES));
	vec2 at = floor(UV * dots);
	// 오른쪽으로 갈수록 한 도트씩 올린다
	vec2 from = at;
	if (rise_every > 0.0) {
		from.y -= floor((dots.x - 1.0) / rise_every) - floor(at.x / rise_every);
	}
	// 도트 안이 얼마나 찼는지
	float ink = 0.0;
	if (from.y >= 0.0) {
		for (int i = 0; i < SAMPLES * SAMPLES; i++) {
			vec2 spot = from + (vec2(float(i % SAMPLES), float(i / SAMPLES)) + 0.5) / float(SAMPLES);
			ink += texture(TEXTURE, spot / dots).a / float(SAMPLES * SAMPLES);
		}
	}
	// 넓은 얼룩 + 자잘한 점으로 잉크를 뺀다
	float cover = noise(at / 5.0) + 0.7 * hash(at + 3.7);
	COLOR = vec4(tint.rgb, tint.a * step(0.44, ink) * step(worn, cover));
}
