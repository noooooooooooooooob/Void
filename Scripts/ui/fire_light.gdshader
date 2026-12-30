shader_type canvas_item;
render_mode unshaded;
/* 휴식 방의 모닥불 빛. ColorRect 뒤에 그려진 낮 풍경을 밤으로 바꾸고 불 둘레만 따뜻하게 남긴다.
   그려진 화면을 읽으므로 어느 의뢰의 배경이 와도 된다. 재는 단위는 px, ColorRect 의 왼쪽 위가 (0, 0), 도트 하나 = 3.
   값은 인스펙터의 Material > Shader Parameters 에서 고친다. */

/** 설정 "먹 움직임" (0 이면 불빛이 일렁이지 않는다). GameSettings 가 넣는다. */
global uniform float ink_motion;

uniform sampler2D behind : hint_screen_texture, filter_nearest, repeat_disable;

group_uniforms shape; // 불빛이 닿는 자리
/** 불빛의 타원: 가운데 x, y, 반지름 가로, 세로 */
uniform vec4 fire = vec4(558.0, 588.0, 510.0, 336.0);
/** 타원의 가장자리에서 이만큼 안쪽부터 환하다 (px) */
uniform float bright_from = 186.0;
/** 이만큼 안쪽부터는 어스름하다 (px). 그 밖은 밤 */
uniform float dim_from = 90.0;
/** 일렁일 때 불빛이 줄었다 늘었다 하는 정도 (px) */
uniform float sway = 6.0;

group_uniforms edge; // 가장자리의 거칠기
/** 큰 굴곡 / 잔 굴곡 / 도트 하나하나의 거칠기 (px) */
uniform float big = 21.0;
uniform float small = 12.0;
uniform float grain = 4.5;
/** 무늬를 바꾸는 번호 */
uniform float seed = 14.0;

group_uniforms colors; // 낮 풍경에 곱하는 색
/** 불빛 */
uniform vec3 warm = vec3(1.12, 0.82, 0.52);
/** 불빛에 더하는 색 (바닥이 거의 검은 곳에서도 불 둘레가 보이게) */
uniform vec3 warm_add = vec3(0.11, 0.055, 0.012);
/** 밤 */
uniform vec3 night = vec3(0.30, 0.34, 0.55);
/** 밤에 더하는 색 (가장 어두운 곳도 푸르게) */
uniform vec3 night_add = vec3(0.024, 0.031, 0.078);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

/* 색은 눈에 보이는 색(sRGB)에서 곱한다. 화면은 빛의 양(linear)으로 그린다 */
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
	vec2 dot_at = floor(local / 3.0);
	vec2 p = (dot_at + 0.5) * 3.0;
	// 1초에 여덟 번만 바뀐다 (불꽃 그림과 같은 빠르기)
	float beat = floor(TIME * 8.0);
	// 1. 불에서 얼마나 가까운가
	float near = (1.0 - length((p - fire.xy) / fire.zw)) * min(fire.z, fire.w);
	near += big * noise(dot_at / 19.0, 5.0) + small * noise(dot_at / 7.0, 6.0) + grain * noise(dot_at / 3.0, 7.0);
	near += sway * hash(vec2(beat, 3.0), 8.0) * ink_motion;
	// 2. 낮 풍경을 불빛과 밤으로
	vec3 day = min(seen(texture(behind, SCREEN_UV).rgb), vec3(1.0));
	vec3 lit = day * warm + warm_add;
	vec3 dark = day * night + night_add;
	vec3 c = near > bright_from ? lit : near > dim_from ? lit * 0.72 + dark * 0.2 : lit * 0.3 + dark * 0.75;
	COLOR = vec4(light_of(c), COLOR.a);
}
