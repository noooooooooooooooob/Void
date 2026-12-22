// 매달린 천 (ClothSway). 천만 있는 그림에서 rects 칸들을 저마다 흔들어 그린다. 노멀맵도 같이 옮겨 석등 빛이 맞는다.
shader_type canvas_item;

#include "res://Scenes/backgrounds/parts/cloth_sway.gdshaderinc"

// ClothSway 가 넣는 값
uniform int count = 0;
uniform vec4 rects[12];
uniform vec4 motions[12];
uniform float winds[12];
uniform float fold = 0.0; // 주름 명암
uniform vec4 haze : source_color = vec4(0.0); // 깊이 안개 색
uniform float haze_amount = 0.0;

varying vec4 tint; // 노드 modulate

void vertex() {
	tint = COLOR;
}

// 천 칸 안의 픽셀 하나 (알파를 곱한 색 — 투명한 이웃과 섞여도 가장자리가 어두워지지 않게). 칸 밖은 없음
vec4 cloth_pixel(sampler2D art, vec2 at, vec4 rect) {
	if (any(lessThan(at, rect.xy)) || any(greaterThanEqual(at, rect.xy + rect.zw))) {
		return vec4(0.0);
	}
	vec4 c = texelFetch(art, ivec2(at), 0);
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 px = floor(p);
	vec2 screen_px = fwidth(p); // 화면 픽셀 하나가 그림 픽셀로 얼마인지
	vec4 c = vec4(0.0); // 알파를 곱한 색
	for (int i = 0; i < count && c.a < 0.01; i++) {
		vec4 rect = rects[i];
		vec4 motion = motions[i];
		// 1. 이 천의 칸 (흔들려 나가는 만큼 넓게) 밖은 건너뛴다
		if (px.x < rect.x - CLOTH_REACH || px.x >= rect.x + rect.z + CLOTH_REACH || px.y < rect.y || px.y >= rect.y + rect.w + 3.0) {
			continue;
		}
		// 2. 옮긴 자리의 그림. 그림 픽셀끼리 만나는 금에서만 화면 1픽셀 폭으로 섞는다 → 또렷하면서 부드럽게 움직인다
		vec2 from = p + cloth_offset(px, rect, motion, winds[i]);
		vec2 seam = floor(from + 0.5);
		vec2 f = clamp((from - seam) / screen_px + 0.5, 0.0, 1.0);
		c = mix(
				mix(cloth_pixel(TEXTURE, seam - 1.0, rect), cloth_pixel(TEXTURE, seam + vec2(0.0, -1.0), rect), f.x),
				mix(cloth_pixel(TEXTURE, seam + vec2(-1.0, 0.0), rect), cloth_pixel(TEXTURE, seam, rect), f.x), f.y);
		NORMAL_MAP = texelFetch(NORMAL_TEXTURE, ivec2(from), 0).rgb;
		// 3. 주름: 물결을 따라 흘러내리는 밝고 어두운 띠
		c.rgb *= 1.0 + cos(cloth_phase(px, rect, motion)) * fold * cloth_gust(motion) * smoothstep(0.0, 0.35, (px.y - rect.y) / rect.w);
	}
	if (c.a < 0.01) {
		discard;
	}
	// 4. 앞마당과 같은 깊이 안개
	COLOR = vec4(mix(c.rgb / c.a, haze.rgb, haze_amount), c.a) * tint;
}
