// 젖은 바닥 유닛 반사 (UnitReflection). 뒤집힌 유닛 그림을 바닥 마스크 안에서만 보이게 한다.
// 웅덩이(마스크 R)에선 진하게, 돌(G)에선 젖은 만큼 옅게, 이끼·돌 틈·마스크 밖은 안 보임. 발에서 멀수록 옅어진다.
// 빛·장면 어둠은 유닛과 똑같이 받는다. 값은 UnitReflection 스크립트가 WetFloor 에서 읽어 넣는다.
shader_type canvas_item;

uniform sampler2D mask : filter_nearest;
uniform vec2 mask_pos; // 마스크가 놓인 자리 (캔버스 좌표)
uniform vec2 mask_size = vec2(1920.0, 1080.0);
uniform float puddle_strength = 0.6;
uniform float stone_strength = 0.0; // 젖음이 곱해진 값
uniform float fade = 0.6; // 머리 쪽이 옅어지는 정도 (0 = 끝까지 같음, 1 = 끝에서 사라짐)
instance uniform float top_y = -100.0; // 그림 맨 위 y (뒤집기 전, 발밑 = 0)

varying vec2 canvas_pos;
varying float local_y;

void vertex() {
	local_y = VERTEX.y;
	canvas_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 uv = (canvas_pos - mask_pos) / mask_size;
	vec4 m = texture(mask, uv);
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	float s = (m.r * puddle_strength + m.g * stone_strength) * inside.x * inside.y;
	float t = clamp(local_y / min(top_y, -0.001), 0.0, 1.0);
	COLOR.a *= s * (1.0 - fade * t);
}
