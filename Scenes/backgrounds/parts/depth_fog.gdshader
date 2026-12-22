// 깊이 안개 (BattleMood.depth_targets 에 넣은 바닥 그림의 재질). 멀수록 공기 색 haze 를 섞는다.
// 거리는 그림의 세로 줄로 정한다: near_y 아래 = 안 섞음, far_y 위 = 끝까지 섞음.
// 난간·문처럼 바닥 뒤쪽에 서 있는 물체는 far_y 위에 그려져 있어 모두 가장 먼 것으로 친다.
shader_type canvas_item;

uniform vec4 haze : source_color = vec4(0.35, 0.4, 0.6, 1.0); // BattleMood 가 시간대 공기 색을 넣는다
uniform float amount : hint_range(0.0, 1.0) = 0.0; // 가장 먼 곳에 섞는 비율
uniform float far_y = 190.0;  // 바닥이 시작되는 줄 (그림 픽셀)
uniform float near_y = 280.0; // 안개가 다 걷히는 줄 (그림 픽셀)

varying vec4 tint; // 노드 modulate

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float y = floor(UV.y / TEXTURE_PIXEL_SIZE.y);
	float depth = 1.0 - clamp((y - far_y) / (near_y - far_y), 0.0, 1.0);
	COLOR = vec4(mix(c.rgb, haze.rgb, amount * depth), c.a) * tint;
}
