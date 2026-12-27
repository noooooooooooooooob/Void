shader_type canvas_item;
render_mode unshaded;
// 에너지 쉴드 막 (2026-12-28, ShieldEffect 가 값을 넣는다). 타원 안의 육각 칸. 조명을 받지 않아 밤에도 보인다.
// 얻을 때: 칸이 발밑부터 켜짐 → 옅은 막 → 칸이 하나씩 흩어짐
// 막을 때: 맞은 쪽이 진하고 반대쪽으로 갈수록 매끄럽게 투명해짐 (사용자 결정, 테두리 없음)

// 재생 정도 (0 ~ 1)
uniform float progress : hint_range(0.0, 1.0) = 0.0;
// 켜면 막을 때 모양
uniform bool blocking = false;
// 맞은 쪽 (1 오른쪽, -1 왼쪽)
uniform float side = 1.0;
// 판 크기·막 반지름 (막의 픽셀 칸 수)
uniform vec2 grid = vec2(60.0, 80.0);
uniform vec2 radius = vec2(24.0, 30.0);
// 육각 칸 크기 (픽셀 칸 수)
uniform float hex_size : hint_range(4.0, 20.0) = 10.0;
// 얻을 때 막의 채움 진하기
uniform float gain_fill : hint_range(0.0, 1.0) = 0.06;
// 얻을 때 육각 선 진하기
uniform float gain_line : hint_range(0.0, 1.0) = 0.3;
// 칸이 켜지는 순간 더해지는 밝기 (크면 캐릭터를 가린다)
uniform float gain_flash : hint_range(0.0, 1.0) = 0.25;
// 얻을 때 막 외곽선 진하기와 두께 (픽셀 칸 수)
uniform float rim_strength : hint_range(0.0, 1.0) = 0.85;
uniform float rim_width : hint_range(0.0, 4.0) = 1.3;
// 외곽선 둘레로 번지는 빛의 진하기와 폭 (픽셀 칸 수, 6 까지는 판에 안 잘림)
uniform float glow_strength : hint_range(0.0, 1.0) = 0.3;
uniform float glow_width : hint_range(1.0, 6.0) = 5.0;
// 외곽선 색 (밝은 파랑). 빛 번짐이 있는 배경에서는 rim_boost 배로 밝아져 번진다
uniform vec3 rim_color : source_color = vec3(0.34, 0.62, 1.0);
uniform float rim_boost : hint_range(1.0, 4.0) = 1.6;
// 막을 때 칸 채움 진하기
uniform float block_fill : hint_range(0.0, 1.0) = 0.62;
// 막을 때 반대쪽으로 옅어지는 정도 (클수록 빨리 투명해짐)
uniform float block_falloff : hint_range(0.5, 4.0) = 1.4;
uniform vec3 mid_color : source_color = vec3(0.33, 0.62, 1.0);
uniform vec3 lite_color : source_color = vec3(0.80, 0.94, 1.0);

const vec2 HEX = vec2(1.0, 1.7320508);

float random(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	vec2 px = floor(UV * grid) + 0.5 - grid * 0.5;
	float alpha = 0.0;
	float white = 0.0;
	float rim = 0.0;
	float d = length(px / radius);
	// 막 둘레까지의 거리 (픽셀 칸, 바깥이 +)
	float edge = (d - 1.0) * length(px) / max(d, 0.001);
	if (d < 1.0 || (!blocking && edge < glow_width)) {
		// 1. 이 픽셀이 든 육각 칸의 가운데와 칸 테두리 선인지
		vec2 q = px / hex_size;
		vec4 h = floor(vec4(q, q - vec2(0.5, 1.0)) / HEX.xyxy) + 0.5;
		vec4 r = vec4(q - h.xy * HEX, q - (h.zw + 0.5) * HEX);
		bool first = dot(r.xy, r.xy) < dot(r.zw, r.zw);
		vec2 from_center = abs(first ? r.xy : r.zw);
		vec2 cell = (first ? h.xy : h.zw + 0.5) * HEX * hex_size;
		float line = step(0.41, max(dot(from_center, HEX * 0.5), from_center.x));
		if (blocking) {
			// 2-1. 막을 때: 맞은 쪽 끝 0 → 반대쪽 끝 1
			float away = clamp(0.5 - side * px.x / (2.0 * radius.x), 0.0, 1.0);
			float fade = pow(1.0 - away, block_falloff);
			float age = progress - away * 0.12;
			float lit = 1.0 - smoothstep(0.35, 1.0, age);
			alpha = lit * fade * mix(block_fill, 1.0, line);
			white = max(line * lit, 0.5 * step(age, 0.18) * lit) * fade;
		} else {
			// 2-2. 얻을 때: 발밑 0 → 꼭대기 1 순서로 켜지고, 끝에는 칸마다 다른 때에 꺼진다
			float up = clamp(0.5 - cell.y / (2.0 * radius.y), 0.0, 1.0);
			float age = progress - up * 0.21;
			float gone = 0.69 + 0.25 * random(floor(cell * 3.0));
			float on = step(0.0, age) * (1.0 - smoothstep(gone, gone + 0.06, progress));
			float inside = step(d, 1.0);
			float flash = 1.0 - smoothstep(0.0, 0.16, age);
			alpha = inside * on * (mix(gain_fill, gain_line, line) + gain_flash * flash);
			white = inside * on * max(line * 0.5, flash);
			// 외곽선과 그 둘레의 빛 (칸과 같이 켜지고 꺼진다)
			float near = clamp(1.0 - abs(edge) / glow_width, 0.0, 1.0);
			rim = on * max(rim_strength * step(-rim_width, edge) * inside, glow_strength * near * near);
		}
		// 3. 단계로 끊어 픽셀 그림처럼
		alpha = floor(alpha * 16.0 + 0.5) / 16.0;
		white = floor(white * 4.0 + 0.5) / 4.0;
		rim = floor(rim * 16.0 + 0.5) / 16.0;
	}
	vec3 color = mix(mid_color, lite_color, white) * (1.0 + 0.6 * white);
	// 막 위에 외곽선 빛을 덧그린다
	float total = rim + alpha * (1.0 - rim);
	color = mix(color, rim_color * rim_boost, rim / max(total, 0.001));
	COLOR = vec4(color, clamp(total, 0.0, 1.0));
}
