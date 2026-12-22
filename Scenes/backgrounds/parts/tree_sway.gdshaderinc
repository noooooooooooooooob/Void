// 나무 흔들림 (TreeSway 가 값을 넣는다). 바닥 그림·나무에 걸린 줄·바닥 그림자가 같이 써서 함께 움직인다.
// 가지는 뿌리를 축으로 통째로 한꺼번에 돈다. 자리마다 때가 다르면 깃발처럼 물결친다 (사용자 지적)
uniform float tree_turn = 0.0;                    // 지금 가지 끝이 내려간 폭 (그림 픽셀)
uniform vec2 tree_pivot = vec2(150.0, 60.0);      // 가지가 줄기에 붙은 자리
uniform float tree_reach = 195.0;                 // 거기서 가지 끝까지의 거리

// 그림 자리 px 에 그릴 픽셀은 px + 이 값에서 읽는다
vec2 tree_offset(vec2 px) {
	float far = clamp((px.x - tree_pivot.x) / tree_reach, 0.0, 1.0);
	// 가지보다 아래(난간·바닥)와 가지 끝 너머(토리이)는 그대로
	far *= (1.0 - smoothstep(tree_pivot.y + 35.0, tree_pivot.y + 55.0, px.y)) * step(px.x, tree_pivot.x + tree_reach + 15.0);
	return vec2((px.y - tree_pivot.y) / tree_reach * smoothstep(0.0, 0.3, far), -pow(far, 1.25)) * tree_turn;
}
