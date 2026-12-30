shader_type canvas_item;
render_mode unshaded;
/* 보드에 꽂힌 공허 지도의 종이. 지도 그림(TextureRect, 도트 하나 = 3px)을 오래된 종이색으로 바꾸고
   장소마다 공허의 먹을 번지게 하거나, 정화한 곳은 원래 색이 돌아오게 한다.
   지도 그림을 바꿔도 따로 만들 것이 없다. 장소는 VoidMap 이 넣고, 나머지 값은 인스펙터의 Shader Parameters 에서 고친다. */

/** 장소마다 (가운데 x, y, 번지는 반지름, 무엇인지). 단위 px. 무엇인지: 0 = 없음, 1 = 먹, 2 = 색이 돌아옴 */
uniform vec4 spots[24];

group_uniforms paper; // 오래된 종이색
/** 어두운 곳부터 밝은 곳까지 네 단계 */
uniform vec4 tone_dark : source_color = vec4(0.204, 0.141, 0.086, 1.0);
uniform vec4 tone_mid : source_color = vec4(0.494, 0.384, 0.235, 1.0);
uniform vec4 tone_light : source_color = vec4(0.776, 0.667, 0.463, 1.0);
uniform vec4 tone_paper : source_color = vec4(0.925, 0.867, 0.706, 1.0);
/** 원래 색이 남아 있는 정도 */
uniform float color_left : hint_range(0.0, 1.0) = 0.2;
/** 색이 돌아온 곳의 가장자리에서 원래 색의 정도 */
uniform float color_rim : hint_range(0.0, 1.0) = 0.6;

group_uniforms ink; // 번진 먹
uniform vec4 ink_color : source_color = vec4(0.043, 0.043, 0.055, 1.0);
/** 먹 가장자리에서 종이가 남는 정도 */
uniform float soak : hint_range(0.0, 1.0) = 0.42;
/** 가장자리의 두께 (px) */
uniform float rim = 12.0;
/** 큰 굴곡 / 잔 굴곡 / 도트 하나하나의 거칠기 (px) */
uniform float big = 18.0;
uniform float small = 12.0;
uniform float grain = 4.2;
/** 무늬를 바꾸는 번호 */
uniform float seed = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

/* 종이색은 눈에 보이는 색(sRGB)에서 섞는다. 화면은 빛의 양(linear)으로 그린다 */
vec3 seen(vec3 c) {
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
}

vec3 light_of(vec3 c) {
	return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(0.04045, c));
}

float hash(vec2 p, float s) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973) + (s + seed) * 0.1371);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z) * 2.0 - 1.0;
}

/* 부드러운 잡음 -1..1 */
float noise(vec2 p, float s) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i, s), hash(i + vec2(1.0, 0.0), s), f.x),
			mix(hash(i + vec2(0.0, 1.0), s), hash(i + vec2(1.0, 1.0), s), f.x), f.y);
}

void fragment() {
	vec2 at = floor(local / 3.0);
	vec2 p = (at + 0.5) * 3.0;
	// 1. 밝기를 네 단계 종이색으로
	vec3 raw = seen(COLOR.rgb);
	float bright = dot(raw, vec3(0.3, 0.59, 0.11)) * 2.88;
	vec3 dark = seen(tone_dark.rgb);
	vec3 mid = seen(tone_mid.rgb);
	vec3 pale = seen(tone_light.rgb);
	vec3 paper = seen(tone_paper.rgb);
	vec3 aged = bright < 1.0 ? mix(dark, mid, bright) : bright < 2.0 ? mix(mid, pale, bright - 1.0) : mix(pale, paper, min(bright - 2.0, 1.0));
	// 2. 가장 가까운 먹과 색
	float rough = big * noise(at / 17.0, 5.0) + small * noise(at / 7.0, 6.0) + grain * noise(at / 3.0, 7.0);
	float ink = -99.0;
	float color = -99.0;
	for (int i = 0; i < 24; i++) {
		if (spots[i].w < 0.5) {
			continue;
		}
		float inside = spots[i].z - length((p - spots[i].xy) * vec2(0.92, 1.0)) + rough;
		if (spots[i].w < 1.5) {
			ink = max(ink, inside);
		} else {
			color = max(color, inside);
		}
	}
	// 3. 섞기
	vec3 c = mix(aged, raw, color > 0.0 ? 1.0 : color > -rim ? color_rim : color_left);
	if (ink > 0.0) {
		c = seen(ink_color.rgb);
	} else if (ink > -rim) {
		c = c * soak + 0.0235;
	}
	COLOR.rgb = light_of(c);
}
