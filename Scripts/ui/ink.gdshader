shader_type canvas_item;
render_mode unshaded;
/* 공허의 먹. ColorRect 하나에 붙이면 네모 전체를 덮고, 가장자리·뚫린 자리에서 번지듯 일렁인다.
   크기는 스스로 알아낸다 (스크립트 필요 없음). 도트 하나 = 3.
   재는 단위는 모두 1920×1080 화면의 px. 값은 인스펙터의 Material > Shader Parameters 에서 고친다. */

/** 설정 "먹 움직임" (1 = 일렁임, 0 = 멈춤). GameSettings 가 넣는다. */
global uniform float ink_motion;

/** 먹의 색 */
uniform vec4 ink_color : source_color = vec4(0.043, 0.043, 0.055, 1.0);

group_uniforms shape; // 어디에 먹이 있나
/** 변마다 먹의 두께: 왼쪽, 위, 오른쪽, 아래. 음수면 그 변에는 먹이 없다. */
uniform vec4 margin = vec4(0.0);
/** 위쪽 가장자리에 더할 두께 (CurveTexture: 가로 = 화면 왼쪽~오른쪽, 값 = px). 비우면 곧다. */
uniform sampler2D top_shape : hint_default_black, filter_linear, repeat_disable;
/** 아래쪽 가장자리에 더할 두께 */
uniform sampler2D bottom_shape : hint_default_black, filter_linear, repeat_disable;
/** 아래쪽 먹을 통째로 얇게 하는 정도(px). 아래쪽이 무언가를 가리지 않게 할 때 쓴다. */
uniform float bottom_lift = 0.0;
/** 뚫린 타원: 가운데 x, y, 반지름 가로, 세로. 반지름 0 = 없음 */
uniform vec4 hole = vec4(0.0);
/** 둘째 타원. 둘 다 있으면 합친 모양이 뚫린다. */
uniform vec4 hole_b = vec4(0.0);
/** 먹이 안쪽으로 더 들어온 정도(px). 음수면 물러난다. 등장·전환은 이 값을 움직인다. */
uniform float spread = 0.0;
/** 좌우 변의 거리에 곱하는 값. 1 보다 작으면 좌우에서 더 빨리 닫힌다. */
uniform float side_weight = 1.0;

group_uniforms edge; // 가장자리의 거칠기
/** 큰 굴곡의 높이(px) */
uniform float big = 27.0;
/** 잔 굴곡의 높이(px) */
uniform float small = 10.5;
/** 도트 하나하나의 거칠기(px) */
uniform float grain = 3.6;
/** 옅은 테두리의 두께(px) */
uniform float soft = 12.0;
/** 무늬를 바꾸는 번호 */
uniform float seed = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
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

float ellipse(vec2 p, vec4 e) {
	return e.z > 0.0 ? (1.0 - length((p - e.xy) / e.zw)) * min(e.z, e.w) : -1e6;
}

void fragment() {
	vec2 size = round(vec2(dFdx(local.x) / dFdx(UV.x), dFdy(local.y) / dFdy(UV.y)));
	vec2 dot_at = floor(local / 3.0);
	vec2 p = (dot_at + 0.5) * 3.0;
	// 1초에 여덟 번만 바뀐다 (도트 애니메이션처럼)
	float t = floor(TIME * 8.0) / 8.0 * ink_motion;
	// 가장자리까지의 거리. 0 보다 작으면 먹
	float d = 1e6;
	float u = p.x / size.x;
	if (margin.x >= 0.0) d = min(d, (p.x - margin.x) * side_weight);
	if (margin.z >= 0.0) d = min(d, (size.x - margin.z - p.x) * side_weight);
	if (margin.y >= 0.0) d = min(d, p.y - margin.y - texture(top_shape, vec2(u, 0.5)).r);
	if (margin.w >= 0.0) d = min(d, size.y - margin.w - p.y - texture(bottom_shape, vec2(u, 0.5)).r + bottom_lift);
	if (hole.z > 0.0 || hole_b.z > 0.0) d = min(d, max(ellipse(p, hole), ellipse(p, hole_b)));
	float v = d - spread;
	v += big * (noise(dot_at / 17.0, 5.0) * cos(t * 0.5) + noise(dot_at / 17.0, 105.0) * sin(t * 0.5));
	v += small * (noise(dot_at / 7.0, 6.0) * cos(t * 1.1) + noise(dot_at / 7.0, 106.0) * sin(t * 1.1));
	v += grain * noise(dot_at / 3.0, 7.0);
	COLOR = vec4(ink_color.rgb, ink_color.a * COLOR.a * (v < 0.0 ? 1.0 : (v < soft ? 0.5 : 0.0)));
}
