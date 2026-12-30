shader_type canvas_item;
// 도트 그림 둘레에 테두리를 두른다. TextureRect(가운데 맞춤, 늘이지 않음)·Sprite2D 에 붙인다.
// 그림이 칸에 딱 맞게 잘려 있어도 되게 그리는 네모를 테두리만큼 바깥으로 키운다.
// 쓰는 곳: 장면 위에 바로 놓는 기호(먹색, ink_outline.tres), 마우스를 올리거나 고른 종이(paper_hover.tres·paper_selected.tres)

/** 테두리 색 */
uniform vec4 line_color : source_color = vec4(0.043, 0.043, 0.055, 1.0);
/** 도트 하나의 크기 (px) */
uniform float dot = 3.0;
/** 테두리 굵기 (도트 수). 2 부터는 모서리를 깎아 둥글게 두른다 */
uniform float thickness : hint_range(0.0, 3.0, 1.0) = 1.0;
/** 이만큼 진한 곳부터 그림으로 본다. 그림자까지 그려진 종이는 0.95 로 두어 그림자 위로 테두리를 두른다 */
uniform float solid_from : hint_range(0.0, 1.0) = 0.5;

varying vec4 tint;

void vertex() {
	vec2 side = sign(UV - 0.5);
	VERTEX += side * dot * thickness;
	UV += side * dot * thickness * TEXTURE_PIXEL_SIZE;
	tint = COLOR;
}

float alpha_at(sampler2D tex, vec2 uv) {
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return 0.0;
	}
	return texture(tex, uv).a;
}

void fragment() {
	float here = alpha_at(TEXTURE, UV);
	vec4 picture = here > 0.0 ? texture(TEXTURE, UV) * tint : vec4(0.0);
	float near = 0.0;
	vec2 step_uv = dot * TEXTURE_PIXEL_SIZE;
	float corner = thickness > 1.5 ? thickness * 2.0 : 99.0;
	for (float x = -thickness; x <= thickness; x += 1.0) {
		for (float y = -thickness; y <= thickness; y += 1.0) {
			if (abs(x) + abs(y) < corner) {
				near = max(near, alpha_at(TEXTURE, UV + vec2(x, y) * step_uv));
			}
		}
	}
	// 그림이 있는 곳은 그림, 바로 옆은 테두리
	COLOR = here >= solid_from ? picture : mix(picture, vec4(line_color.rgb, line_color.a * tint.a), step(solid_from, near));
}
