// 조준 아웃라인 (TargetOutline). 유닛 그림을 단색으로 칠한다. 조명·시간대 색을 받지 않아 밤에도 보인다.
shader_type canvas_item;
render_mode unshaded;

instance uniform vec4 color : source_color = vec4(1.0);

void fragment() {
	// 반투명 가장자리는 버린다 — 픽셀 그림의 또렷한 선을 지키려고
	COLOR = vec4(color.rgb, step(0.5, texture(TEXTURE, UV).a));
}
