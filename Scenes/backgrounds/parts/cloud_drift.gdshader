// 천천히 흐르는 구름 띠. 좌우가 이어지는 그림(make_cloud_strip.py)을 바람 방향(오른쪽 → 왼쪽)으로 민다.
// 그림 전체가 한 덩어리로 움직이고 모양은 바뀌지 않는다.
shader_type canvas_item;

uniform float speed : hint_range(-20.0, 20.0) = 0.0; // 1초에 흐르는 그림 픽셀 (양수 = 왼쪽으로, 0 = 멈춤)

varying vec4 tint; // 노드 modulate

void vertex() {
	tint = COLOR;
}

void fragment() {
	ivec2 size = textureSize(TEXTURE, 0);
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec2 from = vec2(p.x + mod(TIME * speed, float(size.x)), p.y);
	// 픽셀 금에서만 화면 1픽셀 폭으로 섞는다: 또렷하면서, 느리게 흘러도 한 칸씩 튀지 않는다
	vec2 seam = floor(from + 0.5);
	vec2 f = clamp((from - seam) / fwidth(p) + 0.5, 0.0, 1.0);
	vec4 c = vec4(0.0);
	for (int k = 0; k < 4; k++) {
		vec2 side = vec2(float(k & 1), float(k >> 1));
		ivec2 q = ivec2(seam - 1.0 + side);
		q.x = (q.x + size.x) % size.x; // 끝을 넘으면 처음으로
		q.y = clamp(q.y, 0, size.y - 1);
		vec4 t = texelFetch(TEXTURE, q, 0);
		vec2 share = mix(1.0 - f, f, side);
		c += vec4(t.rgb * t.a, t.a) * share.x * share.y;
	}
	c.rgb /= max(c.a, 0.0001);
	COLOR = c * tint;
}
