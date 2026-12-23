// 깊이 안개 (BattleMood.depth_targets 에 넣은 바닥 그림의 재질). 멀수록 공기 색 haze 를 섞는다.
// 거리는 두 가지 중 하나로 정한다.
//  - 뎁스맵이 있으면(use_depth_map): 그 값. 밝을수록 가깝다. 나무·석등처럼 가까운 물체가 안 흐려진다
//  - 없으면: 그림의 세로 줄. near_y 아래 = 안 섞음, far_y 위 = 끝까지 섞음 (서 있는 물체는 모두 가장 먼 것으로 친다)
// 나무가 있는 그림이면 TreeSway 가 가지를 흔들고 잎 다발을 까딱인다 (없으면 그림 그대로).
shader_type canvas_item;

#include "res://Scenes/backgrounds/parts/tree_sway.gdshaderinc"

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

group_uniforms tree_leaves;
uniform sampler2D leaf_map : filter_nearest, hint_default_black; // R 다발마다 무작위, G 다발의 x, B 잎
uniform float leaf_amount = 0.0;  // 바람이 한창일 때 까딱이는 다발의 비율 (0 = 안 움직임)
uniform vec2 puffs[4];            // 최근 바람들: 불기 시작한 뒤 지난 초, 세기

varying vec4 tint; // 노드 modulate

void vertex() {
	tint = COLOR;
}

// 그림 자리 x 에 지금 부는 바람 (0~1). 오른쪽부터 왼쪽으로 0.5초쯤 걸려 지나간다
float puff_at(float x) {
	float sum = 0.0;
	for (int i = 0; i < 4; i++) {
		float t = puffs[i].x - (tree_pivot.x + tree_reach - x) / 700.0;
		sum += puffs[i].y * smoothstep(0.0, 0.45, t) * exp(-1.2 * max(t - 0.45, 0.0));
	}
	return min(sum, 1.0);
}

// 잎 다발이 지금 까딱인 칸 수. 다발마다 다른 세기에서 눕고, 그동안 몇은 가끔 고쳐 눕는다
vec2 leaf_step(vec3 tuft) {
	float luck = tuft.r;
	float beat = floor(TIME * 3.5 + luck * 7.0);
	float again = step(0.72, fract(sin(dot(vec2(luck * 255.0 + beat * 1.7, tuft.g * 255.0), vec2(127.1, 311.7))) * 43758.5453));
	float on = step(0.12 + 0.75 * luck, puff_at(tuft.g * 360.0) * leaf_amount) * (1.0 - again);
	return on * (luck < 0.55 ? vec2(-1.0, 0.0) : (luck < 0.8 ? vec2(-1.0, -1.0) : vec2(0.0, 1.0)));
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	vec2 uv = UV; // 이 자리에 그린 픽셀의 원래 자리 (뎁스맵·노멀맵도 여기서)
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 screen_px = fwidth(p); // 화면 픽셀 하나가 그림 픽셀로 얼마인지
	if ((tree_turn != 0.0 || leaf_amount > 0.0) && p.x < tree_pivot.x + tree_reach + 15.0 && p.y < tree_pivot.y + 55.0) {
		// 1. 가지: 옮긴 자리의 그림. 픽셀끼리 만나는 금에서만 화면 1픽셀 폭으로 섞어 또렷하면서 부드럽게 (ClothSway 와 같다)
		vec2 from = max(p + tree_offset(floor(p)), vec2(0.0));
		vec2 seam = floor(from + 0.5);
		vec2 f = clamp((from - seam) / screen_px + 0.5, 0.0, 1.0);
		c = vec4(0.0);
		for (int k = 0; k < 4; k++) {
			vec2 side = vec2(float(k & 1), float(k >> 1));
			vec4 t = texelFetch(TEXTURE, ivec2(max(seam - 1.0 + side, vec2(0.0))), 0);
			vec2 share = mix(1.0 - f, f, side);
			c += vec4(t.rgb * t.a, t.a) * share.x * share.y;
		}
		c.rgb /= max(c.a, 0.0001);
		vec2 at = floor(from);
		// 2. 잎: 둘레의 다발이 이 칸으로 까딱여 왔으면 그 픽셀로 덮는다. 원래 잎은 밑에 그대로라 가지에서 떨어지지 않는다
		vec2 here = at;
		for (int i = -1; i <= 1; i++) {
			for (int j = -1; j <= 1; j++) {
				vec2 move = vec2(float(i), float(j));
				vec2 q = here - move;
				if (move == vec2(0.0) || q.x < 0.0 || q.y < 0.0) {
					continue;
				}
				vec3 tuft = texelFetch(leaf_map, ivec2(q), 0).rgb;
				if (tuft.b > 0.5 && leaf_step(tuft) == move) {
					c = texelFetch(TEXTURE, ivec2(q), 0);
					at = q;
				}
			}
		}
		uv = (at + 0.5) * TEXTURE_PIXEL_SIZE;
		NORMAL_MAP = texelFetch(NORMAL_TEXTURE, ivec2(at), 0).rgb;
	}
	float near; // 0 = 가장 멂, 1 = 안개 없음
	if (use_depth_map) {
		near = (texture(depth_map, uv).r - far_depth) / (near_depth - far_depth);
	} else {
		near = (floor(UV.y / TEXTURE_PIXEL_SIZE.y) - far_y) / (near_y - far_y);
	}
	COLOR = vec4(mix(c.rgb, haze.rgb, amount * (1.0 - clamp(near, 0.0, 1.0))), c.a) * tint;
}
