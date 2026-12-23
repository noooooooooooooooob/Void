// 공기원근 (BattleMood.haze_material). 먼 배경 그림을 haze 색 쪽으로 섞고 살짝 흐리게 해서 멀어 보이게 한다.
// - amount: haze 색을 섞는 비율 (0 = 원래 그림)
// - blur: 주변 픽셀을 섞는 거리 (텍스처 픽셀 단위, 0 = 흐림 없음)
// - far_mix: 뎁스맵에서 먼 곳일수록 far_color(뒤 하늘 색)에 묻히는 비율. 비가 올 때 BattleMood 가 올린다 (0 = 안 묻힘)
// - fall_strength: 폭포 자리(fall_map) 안에서 밝고 어두운 줄이 아래로 흐른다 (0 = 안 흐름)
shader_type canvas_item;

uniform vec4 haze : source_color = vec4(0.35, 0.4, 0.6, 1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.35;
uniform float blur : hint_range(0.0, 4.0) = 1.5;

group_uniforms far_hiding;
uniform float far_mix : hint_range(0.0, 1.0) = 0.0;
uniform vec4 far_color : source_color = vec4(0.6, 0.6, 0.7, 1.0); // 바로 뒤 하늘 그림의 색 (같은 조명을 받아 밤에도 맞는다)
uniform sampler2D depth_map : filter_nearest, hint_default_black; // 그림과 같은 크기, 밝을수록 가까움
uniform float far_depth : hint_range(0.0, 1.0) = 0.16;  // 이 밝기 아래 = 끝까지 묻힘
uniform float near_depth : hint_range(0.0, 1.0) = 0.85; // 이 밝기 위 = 안 묻힘

group_uniforms waterfall;
uniform sampler2D fall_map : filter_nearest, hint_default_black; // 그림과 같은 크기. R 폭포, G 빠르기
uniform float fall_strength : hint_range(0.0, 1.0) = 0.0; // 흐르는 줄의 진하기
uniform float fall_speed : hint_range(0.0, 60.0) = 24.0;  // 가장 빠른 폭포가 1초에 내려가는 칸 (그림 픽셀)

varying vec4 tint; // 노드 modulate (fragment 의 COLOR 에는 텍스처 색이 이미 곱해져 있어 따로 받는다)

void vertex() {
	tint = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// 먼 산 그림의 한 점. 폭포 자리면 흐르는 줄을 얹는다
vec4 art(sampler2D tex, vec2 uv, vec2 texel) {
	vec4 c = texture(tex, uv);
	vec2 fall = texture(fall_map, uv).rg;
	if (fall_strength > 0.0 && fall.r > 0.5) {
		vec2 p = floor(uv / texel);
		// 세로 줄마다 빠르기와 시작이 조금씩 다르고, 한 칸씩 내려간다
		float luck = hash(vec2(p.x, 3.0));
		float y = p.y - floor(TIME * fall_speed * fall.g * (0.8 + 0.4 * luck)) + floor(luck * 40.0);
		// 5칸 길이 덩어리마다 밝은 물 / 어두운 물 / 그대로
		float kind = hash(vec2(p.x, floor(y / 5.0)));
		vec3 water = kind > 0.62 ? vec3(0.97, 0.98, 1.0) : vec3(0.5, 0.56, 0.72);
		c.rgb = mix(c.rgb, water, fall_strength * step(0.0, max(kind - 0.62, 0.3 - kind)));
	}
	return c;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE * blur;
	// 가운데 + 상하좌우 네 점을 섞는 가벼운 흐림
	vec2 px1 = TEXTURE_PIXEL_SIZE;
	vec4 c = art(TEXTURE, UV, px1) * 0.4
		+ (art(TEXTURE, UV + vec2(px.x, 0.0), px1) + art(TEXTURE, UV - vec2(px.x, 0.0), px1)
		+ art(TEXTURE, UV + vec2(0.0, px.y), px1) + art(TEXTURE, UV - vec2(0.0, px.y), px1)) * 0.15;
	float away = 1.0 - clamp((texture(depth_map, UV).r - far_depth) / (near_depth - far_depth), 0.0, 1.0);
	vec3 rgb = mix(mix(c.rgb, haze.rgb, amount), far_color.rgb, far_mix * away);
	COLOR = vec4(rgb, c.a) * tint;
}
