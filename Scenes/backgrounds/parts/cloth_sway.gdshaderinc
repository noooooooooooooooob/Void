// 매달린 천의 흔들림 계산. 천(cloth_sway.gdshader)과 바닥 그림자(prop_shadow.gdshader)가 같이 써서 둘이 똑같이 움직인다.
// rect = 천이 있는 칸 (그림 픽셀 x, y, 너비, 높이), motion = 방식(0 살랑임, 1 펄럭임)·세기(픽셀)·빠르기·어긋남,
// wind = 바람에 밀리는 픽셀 수 (끝에서, 음수 = 화면 왼쪽)

// 흔들리고 밀린 천이 칸 밖으로 나갈 수 있는 최대 픽셀 (ClothSway.MAX_REACH 와 같다)
const float CLOTH_REACH = 7.0;

// 천의 물결. 위쪽(매단 곳)에서 아래로 흘러내린다
float cloth_phase(vec2 px, vec4 rect, vec4 motion) {
	return (px.y - rect.y) * 0.16 + (px.x - rect.x) * 0.22 - TIME * motion.z + motion.w;
}

// 바람 세기가 천천히 변하는 정도
float cloth_gust(vec4 motion) {
	return 0.65 + 0.35 * sin(TIME * motion.z * 0.3 + motion.w);
}

// 그림에서 읽을 자리가 옮겨지는 픽셀 수 (소수 = 칸 사이를 부드럽게 미끄러짐, 사용자 결정). 매단 줄은 안 움직인다.
// px 는 그림 픽셀 칸(정수)이라 한 칸은 통째로 움직여 네모난 모양이 남는다. 이웃한 줄끼리 1픽셀 넘게 어긋나지 않게 물결을 완만하게 둔다 (더 급하면 찢어진 것처럼 보인다)
vec2 cloth_offset(vec2 px, vec4 rect, vec4 motion, float wind) {
	float down = clamp((px.y - rect.y) / rect.w, 0.0, 1.0);
	// 바람: 끝으로 갈수록 더, 셀 때 더 밀린다. 읽는 자리라 부호가 반대
	float lean = -wind * cloth_gust(motion) * down;
	if (motion.x < 0.5) {
		// 살랑임: 통째로 부드럽게 (godotshaders.com "2d Flag wave animetion shader", buddhanomad, CC0 의 식)
		float wave = sin(down * 3.0 + TIME * motion.z + motion.w) * motion.y;
		return vec2(wave * smoothstep(0.0, 0.2, down) + lean, 0.0);
	}
	// 펄럭임: 두 물결을 겹치고, 끝이 살짝 들린다
	float a = cloth_phase(px, rect, motion);
	float wave = (sin(a) + 0.5 * sin(a * 0.53 + 1.3)) * motion.y * cloth_gust(motion) * down;
	float lift = max(cos(a * 0.5), 0.0) * motion.y * 1.2 * down * down;
	return vec2(wave + lean, lift);
}
