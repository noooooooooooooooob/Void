// 비가 바닥에 튀는 모양 (Rain 의 Splash). 돌에는 튀는 물방울, 웅덩이에는 퍼지는 물결.
// 바닥을 block 크기로 나눠 구역마다 제 박자로 하나씩, 매번 다른 자리에 그린다.
// 마스크는 WetFloor 와 같은 그림 (R = 웅덩이, G = 돌). density·tint 는 Rain 스크립트가 넣는다.
shader_type canvas_item;

uniform sampler2D mask : filter_nearest;
uniform vec2 block = vec2(15.0, 9.0); // 구역 크기 (칸)
uniform float density = 1.0; // 물방울이 튀는 구역의 비율
uniform vec4 tint : source_color = vec4(0.85, 0.92, 1.0, 0.8);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 grid = vec2(textureSize(mask, 0));
	vec2 c = floor(UV * grid);
	vec2 b = floor(c / block);
	// 1. 구역의 박자: n = 몇 번째 물방울인지, f = 그 물방울의 장 번호 (9장 중 앞쪽만 보임)
	float t = TIME / (0.45 + 0.5 * hash(b)) + hash(b + 7.0);
	float n = floor(t);
	float f = floor(fract(t) * 9.0);
	vec2 pos = b * block + floor(vec2(3.0) + vec2(hash(b + n), hash(b - n + 3.0)) * (block - 6.0));
	vec2 d = c - pos;
	vec4 at_drop = texture(mask, (pos + 0.5) / grid);
	float a = 0.0;
	if (hash(b + 13.0) < density) {
		if (at_drop.r > 0.5) {
			// 2. 웅덩이: 납작한 고리가 다섯 장 동안 커지며 옅어짐 (웅덩이 밖으로는 안 나감)
			float r = length(d * vec2(1.0, 2.0));
			if (f < 5.0 && abs(r - (f + 1.0)) < 0.6) {
				a = (1.0 - f / 6.0) * texture(mask, (c + 0.5) / grid).r;
			}
		} else if (at_drop.g > 0.5) {
			// 3. 돌: 점 → 양옆으로 튐 → 흩어짐 (세 장)
			if (f == 0.0 && d == vec2(0.0)) {
				a = 1.0;
			} else if (f == 1.0 && (d == vec2(0.0) || (abs(d.x) == 1.0 && d.y == -1.0))) {
				a = 0.9;
			} else if (f == 2.0 && abs(d.x) == 2.0 && d.y == -1.0) {
				a = 0.6;
			}
		}
	}
	COLOR = vec4(tint.rgb, tint.a * a);
}
