// 바닥에 고인 핏물 (BloodRain 의 Pool). 640×360 픽셀 격자. 모양과 두께는 blood_pool_shape 가 그린 그림(shape)에서 읽는다.
// 가장자리는 얇고 안쪽은 깊다. 앞서 그려진 배경이 검붉게 비치고, 앞쪽 가장자리를 따라 가는 윤기가 끊어지며 돈다.
// 유닛이 비치는 것은 UnitReflection 이 따로 그린다. 값은 BloodRain 스크립트가 넣는다.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D shape : filter_nearest, repeat_disable;
uniform vec2 shape_from;        // shape 의 왼쪽 위가 놓이는 자리 (격자 칸)
uniform vec2 origin;            // 이 노드의 자리 (바닥 좌표, px)
uniform float dot_size = 3.0;
uniform float top_y;            // 바닥이 시작되는 줄 (격자 칸). 배경은 이 줄에서 뒤집혀 비친다
uniform float time = 0.0;
uniform float heavy = 0.0;      // 비의 세기 (잔물결 수)
uniform float reflect_strength = 0.22; // 배경이 비치는 세기
uniform vec4 thin : source_color = vec4(0.40, 0.03, 0.07, 0.72);   // 가장자리
uniform vec4 body : source_color = vec4(0.27, 0.012, 0.045, 0.93); // 중간
uniform vec4 deep : source_color = vec4(0.17, 0.004, 0.03, 0.97);  // 깊은 곳
uniform vec4 shine : source_color = vec4(0.80, 0.20, 0.23, 1.0);   // 윤기
uniform vec4 ripple : source_color = vec4(0.85, 0.12, 0.19, 1.0);  // 잔물결

varying vec2 at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float thickness(vec2 p) {
	return texelFetch(shape, ivec2(p - shape_from), 0).r;
}

void vertex() {
	at = VERTEX + origin;
}

void fragment() {
	// 바닥 1px 이 화면 UV 로 얼마인지 (줌·흔들림과 상관없이 맞게)
	vec2 per_px = vec2(dFdx(SCREEN_UV.x) / dFdx(at.x), dFdy(SCREEN_UV.y) / dFdy(at.y));
	vec2 p = floor(at / dot_size);
	float t = thickness(p);
	float up = thickness(p - vec2(0.0, 1.0));
	if (t <= 0.0) {
		// 1. 웅덩이 바로 아래 바닥에 지는 한 칸 그늘 = 고인 두께
		if (up <= 0.0) {
			discard;
		}
		COLOR = vec4(0.012, 0.0, 0.004, 0.5);
	} else {
		// 2. 두께에 따라 세 가지 색
		vec4 c = t < 0.012 ? thin : (t < 0.075 ? body : deep);
		// 3. 비친 배경: 칸 단위로 번지게 읽고, 하늘처럼 밝은 것은 눌러서 핏빛으로
		vec3 seen = vec3(0.0);
		for (int j = -2; j <= 2; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 q = vec2(p.x + float(i) * 1.5, top_y - (p.y - top_y) * 0.8 + float(j) * 1.5);
				vec2 uv = clamp(SCREEN_UV + ((q + 0.5) * dot_size - at) * per_px, vec2(0.002), vec2(0.998));
				seen += texture(screen_tex, uv).rgb * (3.0 - abs(float(j))) * (2.0 - abs(float(i)));
			}
		}
		seen /= 36.0;
		float lum = dot(seen, vec3(0.3, 0.59, 0.11));
		seen = mix(vec3(lum), seen, 0.35) / (1.0 + 3.5 * lum);
		c.rgb += seen * vec3(0.85, 0.13, 0.17) * reflect_strength * smoothstep(0.0, 0.03, t);
		// 4. 잔물결: 칸마다 제각각의 때에 빗방울이 떨어져 고리가 번진다 (핏물 위에만)
		vec2 cell = floor(p / vec2(48.0, 18.0));
		float turn = time * 5.0 + hash(cell + 7.0);
		vec2 drop_id = cell + floor(turn) * vec2(17.0, 31.0);
		if (hash(drop_id) < 0.3 * sqrt(heavy)) {
			float age = floor(fract(turn) * 5.0);
			vec2 mid = floor((cell + vec2(0.2) + 0.6 * vec2(hash(drop_id + 1.0), hash(drop_id + 2.0))) * vec2(48.0, 18.0));
			float off = abs(length((p - mid) * vec2(1.0, 2.6)) - (1.0 + age * 1.8));
			if (off < 0.8) {
				c.rgb = mix(c.rgb, ripple.rgb, 0.75 - age * 0.14);
			}
		}
		// 5. 윤기: 앞쪽 가장자리에서 두 칸 안쪽을 따라 끊어진 가는 선
		float gate = noise(p * vec2(0.07, 0.11) + 5.0);
		if (gate > 0.56 && up > 0.0 && thickness(p + vec2(0.0, 1.0)) > 0.0 && thickness(p + vec2(0.0, 2.0)) > 0.0 && thickness(p + vec2(0.0, 3.0)) <= 0.0) {
			c = mix(c, shine, gate > 0.68 ? 0.85 : 0.4);
		}
		COLOR = c;
	}
}
