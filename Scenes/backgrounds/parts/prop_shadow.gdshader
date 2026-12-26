// 배경 그림 속 물체(나무·토리이·석등·울타리)의 바닥 그림자 (PropShadow).
// 바닥 픽셀마다 "이 자리에 그림자를 드리우는 물체의 높이"를 거꾸로 찾아 모양 그림을 읽는다.
// 눕히는 법은 유닛 그림자(GroundShadow.shadow_basis)와 같다. 바닥과 석등 몸통에만 그린다 (계단·바위에는 안 그림).
shader_type canvas_item;

#include "res://Scenes/backgrounds/parts/cloth_sway.gdshaderinc"
#include "res://Scenes/backgrounds/parts/tree_sway.gdshaderinc"

uniform sampler2D casters : filter_nearest, hint_default_black; // R 나무, G 토리이, B 석등, 노랑(R+G) 울타리, 흰색 = 바닥
uniform sampler2D cloth_art : filter_nearest, hint_default_transparent; // 천만 있는 그림

// PropShadow 가 넣는 값 (자리는 모두 그림 픽셀)
uniform vec4 shadow_color : source_color = vec4(0.0);
uniform float fade = 0.6;
uniform float tilt = 0.5;
uniform float shadow_length = 1.0;
uniform bool has_sun = false;
uniform vec2 sun = vec2(0.0);
uniform vec2 tree_foot = vec2(85.0, 190.0);
uniform vec2 torii_foot = vec2(530.0, 192.0);
uniform vec2 lantern_left_foot = vec2(47.0, 198.0);
uniform vec2 lantern_right_foot = vec2(600.0, 198.0);
uniform vec2 fence_foot = vec2(290.0, 189.0);
uniform float lantern_shade = 1.0; // 석등 몸통에 걸리는 그늘의 진하기 (바닥 대비)
uniform int cloth_count = 0;
uniform vec4 cloth_rects[20];
uniform vec4 cloth_motions[20];
uniform float cloth_winds[20];

// 바닥 자리 px 에 그림자를 드리우는 물체 픽셀과 그 높이 비율 (x, y, 비율). 없으면 비율 -1
vec3 source_of(vec2 px, vec2 foot) {
	vec2 d = vec2(0.0, 1.0);
	if (has_sun) {
		d = normalize(foot - sun);
		d.y *= tilt;
	}
	float h = (px.y - foot.y) / max(shadow_length * d.y, 0.001);
	vec2 from = vec2(px.x - h * shadow_length * d.x, foot.y - h);
	bool ok = h >= 0.0 && h < foot.y && from.x >= 0.0 && from.x < float(textureSize(casters, 0).x);
	return vec3(from, ok ? h / foot.y : -1.0);
}

// 끝으로 갈수록 옅게. 그림 위에서 잘린 물체는 끝이 뚝 끊기지 않게 다 사라진다
float strength_at(float t) {
	return (1.0 - fade * t) * (1.0 - smoothstep(0.75, 1.0, t));
}

float shape(vec2 at, vec3 channel) {
	vec3 m = texelFetch(casters, ivec2(at), 0).rgb;
	return dot(m, channel) * (1.0 - step(1.5, m.r + m.g + m.b)); // 두 색이 섞인 울타리와 흰 바닥은 뺀다
}

// 울타리(노랑) 픽셀이면 1
float fence_shape(vec2 at) {
	vec3 m = texelFetch(casters, ivec2(at), 0).rgb;
	return step(1.5, m.r + m.g) * (1.0 - step(0.5, m.b));
}

float cloth_shape(vec2 at) {
	vec2 px = floor(at);
	float a = 0.0;
	for (int i = 0; i < cloth_count; i++) {
		vec4 r = cloth_rects[i];
		if (px.x < r.x - CLOTH_REACH || px.x >= r.x + r.z + CLOTH_REACH || px.y < r.y || px.y >= r.y + r.w + 3.0) {
			continue;
		}
		vec2 from = floor(px + 0.5 + cloth_offset(px, r, cloth_motions[i], cloth_winds[i]));
		if (all(greaterThanEqual(from, r.xy)) && all(lessThan(from, r.xy + r.zw))) {
			a = max(a, texelFetch(cloth_art, ivec2(from), 0).a);
		}
	}
	return a;
}

// 석등 몸통의 픽셀에 닿는 햇빛이, 석등이 없었다면 닿았을 바닥 자리.
// 그 자리의 그림자를 읽으면 나무·토리이 그늘이 몸통에도 바닥과 이어져 걸린다
vec2 behind_lantern(vec2 px, vec2 foot) {
	vec2 d = vec2(0.0, 1.0);
	if (has_sun) {
		d = normalize(foot - sun);
		d.y *= tilt;
	}
	return vec2(px.x, foot.y) + max(foot.y - px.y, 0.0) * shadow_length * d;
}

void fragment() {
	vec2 size = vec2(textureSize(casters, 0));
	vec2 px = floor(UV * size) + 0.5;
	vec3 here = texelFetch(casters, ivec2(px), 0).rgb;
	float s = 0.0;
	// 겹친 그림자는 더 어두워지지 않게 가장 진한 것 하나만
	bool on_floor = here.r + here.g + here.b > 2.5;
	bool on_lantern = !on_floor && here.b > 0.5;
	if (on_lantern) {
		px = behind_lantern(px, px.x < size.x * 0.5 ? lantern_left_foot : lantern_right_foot);
	}
	if (on_floor || on_lantern) {
		vec3 q = source_of(px, tree_foot);
		if (q.z >= 0.0) {
			q.xy = clamp(q.xy + tree_offset(q.xy), vec2(0.0), size - 1.0); // 흔들리는 가지 그대로
			s = max(s, max(shape(q.xy, vec3(1.0, 0.0, 0.0)), q.x < size.x * 0.5 ? cloth_shape(q.xy) : 0.0) * strength_at(q.z));
		}
		q = source_of(px, torii_foot);
		if (q.z >= 0.0) {
			s = max(s, max(shape(q.xy, vec3(0.0, 1.0, 0.0)), q.x >= size.x * 0.5 ? cloth_shape(q.xy) : 0.0) * strength_at(q.z));
		}
		q = source_of(px, fence_foot);
		if (on_floor && q.z >= 0.0) {
			s = max(s, fence_shape(q.xy) * strength_at(q.z));
		}
		q = source_of(px, lantern_left_foot);
		if (on_floor && q.z >= 0.0 && q.x < size.x * 0.5) { // 석등이 자기 몸에 지우는 그늘은 그림에 이미 있다
			s = max(s, shape(q.xy, vec3(0.0, 0.0, 1.0)) * strength_at(q.z));
		}
		q = source_of(px, lantern_right_foot);
		if (on_floor && q.z >= 0.0 && q.x >= size.x * 0.5) {
			s = max(s, shape(q.xy, vec3(0.0, 0.0, 1.0)) * strength_at(q.z));
		}
	}
	COLOR = vec4(shadow_color.rgb, shadow_color.a * s * (on_lantern ? lantern_shade : 1.0));
}
