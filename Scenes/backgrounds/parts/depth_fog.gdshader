// 깊이 안개 (BattleMood.depth_targets 에 넣은 바닥 그림의 재질). 멀수록 공기 색 haze 를 섞는다.
// 거리는 두 가지 중 하나로 정한다.
//  - 뎁스맵이 있으면(use_depth_map): 그 값. 밝을수록 가깝다. 나무·석등처럼 가까운 물체가 안 흐려진다
//  - 없으면: 그림의 세로 줄. near_y 아래 = 안 섞음, far_y 위 = 끝까지 섞음 (서 있는 물체는 모두 가장 먼 것으로 친다)
shader_type canvas_item;

uniform vec4 haze : source_color = vec4(0.35, 0.4, 0.6, 1.0); // BattleMood 가 시간대 공기 색을 넣는다
uniform float amount : hint_range(0.0, 1.0) = 0.0; // 가장 먼 곳에 섞는 비율

group_uniforms depth_map_mode;
uniform bool use_depth_map = false;
uniform sampler2D depth_map : filter_nearest, hint_default_black; // 그림과 같은 크기, 회색조
uniform float far_depth : hint_range(0.0, 1.0) = 0.27;  // 이 밝기 아래 = 끝까지 섞음
uniform float near_depth : hint_range(0.0, 1.0) = 0.85; // 이 밝기 위 = 안 섞음

group_uniforms row_mode;
uniform float far_y = 190.0;  // 바닥이 시작되는 줄 (그림 픽셀)
uniform float near_y = 280.0; // 안개가 다 걷히는 줄 (그림 픽셀)

varying vec4 tint; // 노드 modulate

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float near; // 0 = 가장 멂, 1 = 안개 없음
	if (use_depth_map) {
		near = (texture(depth_map, UV).r - far_depth) / (near_depth - far_depth);
	} else {
		near = (floor(UV.y / TEXTURE_PIXEL_SIZE.y) - far_y) / (near_y - far_y);
	}
	COLOR = vec4(mix(c.rgb, haze.rgb, amount * (1.0 - clamp(near, 0.0, 1.0))), c.a) * tint;
}
