shader_type canvas_item;
// 도트 그림을 더 작은 도트 수로 줄여 그린다 (보상 화면의 작은 가방 칸).
// 그냥 줄이면 화면 픽셀마다 다른 자리를 읽어 도트 크기가 들쭉날쭉해지므로, 줄인 도트의 가운데에서만 색을 읽는다.

// 줄인 뒤의 도트 수 (가로, 세로). 노드 크기 = 이 값 × 3px
uniform vec2 dots = vec2(10.0, 12.0);

void fragment() {
	COLOR = texture(TEXTURE, (floor(UV * dots) + 0.5) / dots);
}
