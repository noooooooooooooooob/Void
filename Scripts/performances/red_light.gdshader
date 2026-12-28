shader_type canvas_item;
render_mode unshaded;
// 이펙트의 붉은 빛이 캐릭터에 비친 모습 (2026-12-28, 홍연 각성 연출).
// 쓰는 법: Actor 아래에 EmissionOverlay 스크립트를 붙인 AnimatedSprite2D 를 두고(본체의 동작·장을 따라감) 이 재질을 넣는다.
// 빛의 세기는 그 노드의 modulate 알파를 타임라인에서 움직인다 (0 = 안 비침).
// unshaded: 낮이든 밤이든 이펙트와 같은 색으로 보이게 배경 조명을 받지 않는다.

// 어두운 곳(옷)이 물드는 색
uniform vec4 dark_color : source_color = vec4(0.33, 0.02, 0.07, 1.0);
// 밝은 곳(머리·얼굴)이 물드는 색
uniform vec4 light_color : source_color = vec4(1.0, 0.5, 0.46, 1.0);
// 몸 전체가 물드는 정도
uniform float tint : hint_range(0.0, 1.0, 0.01) = 0.6;
// 가장자리에 걸리는 빛의 색
uniform vec4 rim_color : source_color = vec4(1.0, 0.19, 0.25, 1.0);
// 가장자리 빛의 밝기 (1 보다 크면 빛 번짐이 있는 배경에서 번진다)
uniform float rim_boost : hint_range(1.0, 4.0, 0.1) = 1.6;
// 가장자리 빛이 아래에서 위로 일렁이는 빠르기
uniform float flicker_speed = 13.0;
// 그림 1픽셀의 크기 (64px 그림을 2배로 키운 그림이라 2)
uniform float dot_size = 2.0;

void fragment() {
	// COLOR 를 덮어쓰면 modulate 가 사라지므로 알파(그림 알파 × modulate 알파 = 빛의 세기)를 먼저 챙겨 둔다
	float light = COLOR.a;
	vec4 src = texture(TEXTURE, UV);
	vec2 d = TEXTURE_PIXEL_SIZE * dot_size;
	// 위아래좌우 중 하나라도 비어 있으면 가장자리
	float inside = min(min(texture(TEXTURE, UV + vec2(d.x, 0.0)).a, texture(TEXTURE, UV - vec2(d.x, 0.0)).a),
			min(texture(TEXTURE, UV + vec2(0.0, d.y)).a, texture(TEXTURE, UV - vec2(0.0, d.y)).a));
	float edge = step(inside, 0.5);
	// 테두리가 한 줄로 고르게 둘리지 않게, 불꽃처럼 세고 약한 곳이 위로 올라간다 (그림 픽셀 단위)
	vec2 px = floor(UV / d);
	float wave = 0.5 + 0.5 * sin(px.y * 0.32 + sin(px.x * 0.45) * 1.6 + TIME * flicker_speed);
	float rim = edge * mix(0.12, 1.0, smoothstep(0.25, 0.8, wave));
	float lum = dot(src.rgb, vec3(0.3, 0.59, 0.11));
	vec3 body = mix(dark_color.rgb, light_color.rgb, smoothstep(0.0, 0.5, lum));
	COLOR = vec4(mix(body, rim_color.rgb * rim_boost, rim), light * mix(tint, 1.0, rim));
}
