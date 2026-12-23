// 구름 그림자 (CloudShadow). 바닥 원근에 맞춰 눕힌 구름 얼룩을 검게 덮는다.
// 색을 입히지 않고 어둡게만 한다 (푸른색을 섞으면 막을 씌운 것처럼 보이고 검은 옷이 뜬다).
shader_type canvas_item;
render_mode unshaded;

// CloudShadow 가 넣는 값
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float speed = 0.05;
uniform float cover : hint_range(0.0, 1.0) = 0.47;
uniform sampler2D depth_map : filter_nearest, hint_default_white;
uniform vec2 visible_part = vec2(1.0); // 그림 중 화면에 보이는 비율

// 배경 그림에 맞추는 값 (그림 픽셀 줄)
uniform float horizon_y = 110.0; // 바닥이 모이는 지평선
uniform float back_y = 195.0;    // 바닥 맨 뒤 줄
uniform float back_depth = 0.64; // 그 줄의 뎁스맵 밝기
uniform float rows_per_depth = 434.0; // 밝기 1 에 해당하는 줄 수 (뎁스맵 바닥의 기울기)
uniform float scale = 1.15;      // 클수록 구름이 잘아진다

varying vec4 tint; // 노드 modulate (임팩트 프레임 때 알파 0)

void vertex() {
	tint = COLOR;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	// 1. 그림 픽셀 칸 (배경 그림이 잘린 만큼 맞춘다)
	vec2 art = vec2(textureSize(depth_map, 0));
	vec2 px = floor(((UV - 0.5) * visible_part + 0.5) * art);
	float depth = texture(depth_map, (px + 0.5) / art).r;
	// 뎁스맵의 자잘한 얼룩이 그늘 경계에서 점으로 튀지 않게, 거리가 비슷한 둘레와 고르게 섞는다
	float sum = depth;
	float count = 1.0;
	for (int i = 0; i < 8; i++) {
		float a = float(i) * 0.7854;
		float d = texture(depth_map, (px + 0.5 + round(vec2(cos(a), sin(a)) * 3.0)) / art).r;
		float near = step(abs(d - depth), 0.03);
		sum += d * near;
		count += near;
	}
	float smooth_depth = sum / count;
	// 2. 이 픽셀이 딛고 선 바닥 줄: 바닥은 자기 줄, 서 있는 물체는 뎁스맵에서
	float row = px.y > back_y + 10.0 ? px.y : clamp(back_y + (smooth_depth - back_depth) * rows_per_depth, back_y - 5.0, art.y);
	// 3. 바닥 위 자리로 바꿔 구름 무늬를 읽는다
	float far = 160.0 / (row - horizon_y);
	vec2 g = vec2((px.x - art.x * 0.5) / 160.0 * far, far * 2.6) * scale;
	// 서 있는 물체는 높은 곳일수록 햇빛이 비스듬히 지나온 다른 구름에 가린다 (없으면 큰 나무에 세로 줄이 선다)
	g += vec2(0.45, -0.8) * max(row - px.y, 0.0) / 160.0 * far * scale;
	g += vec2(1.0, 0.25) * TIME * speed;
	float cloud = noise(g) * 0.6 + noise(g * 2.1 + 7.3) * 0.27 + noise(g * 4.3 + 3.1) * 0.13;
	// 4. 가장자리는 다섯 단계 (픽셀 그림에 맞게)
	// 높은 곳은 경계가 넓게 번지고 옅다 (단계도 잘게)
	float high = smoothstep(20.0, 110.0, row - px.y);
	float soft = mix(0.035, 0.16, high);
	float steps = mix(5.0, 16.0, high);
	float shade = smoothstep(1.0 - soft - cover, 1.0 + soft - cover, cloud);
	shade = floor(shade * steps + 0.5) / steps * mix(1.0, 0.7, high);
	COLOR = vec4(0.0, 0.0, 0.0, shade * strength * step(0.004, depth) * tint.a);
}
