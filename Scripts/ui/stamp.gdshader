shader_type canvas_item;
// 종이에 찍힌 도장 (Stamp 씬들). 도트 크기로 작게 그린 글과 테두리를 받아, 잉크가 덜 묻은 자리를 비우고 노드 색(Self Modulate)으로 칠한다.

/** 이 도트 수마다 한 도트씩 오른쪽이 올라간다 (0 = 반듯하게) */
uniform float rise_every = 0.0;
/** 잉크가 덜 묻은 정도 (0 = 꽉 참) */
uniform float worn : hint_range(0.0, 1.0) = 0.3;
/** 비는 자리의 무늬 번호 */
uniform float seed = 1.0;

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
	vec2 dots = round(1.0 / TEXTURE_PIXEL_SIZE);
	vec2 at = floor(UV * dots);
	// 오른쪽으로 갈수록 한 도트씩 올린다
	vec2 from = at;
	if (rise_every > 0.0) {
		from.y -= floor((dots.x - 1.0) / rise_every) - floor(at.x / rise_every);
	}
	float ink = from.y < 0.0 ? 0.0 : texture(TEXTURE, (from + 0.5) / dots).a;
	// 넓은 얼룩 + 자잘한 점으로 잉크를 뺀다
	float cover = noise(at / 5.0) + 0.7 * hash(at + 3.7);
	COLOR = vec4(tint.rgb, tint.a * step(0.46, ink) * step(worn, cover));
}
