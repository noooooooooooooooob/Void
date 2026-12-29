// 젖은 바닥 유닛 반사 (UnitReflection). 뒤집힌 유닛 그림을 바닥 마스크 안에서만 보이게 한다.
// 웅덩이(마스크 R)에선 진하게, 돌(G)에선 젖은 만큼 옅게, 이끼·돌 틈·마스크 밖은 안 보임. 발에서 멀수록 옅어진다.
// 핏빛 비의 핏물(blood_shape) 위에서는 마스크 대신 핏물 모양 안에 검붉게 비친다.
// 빛·장면 어둠은 유닛과 똑같이 받는다. 값은 UnitReflection 스크립트가 WetFloor 에서 읽어 넣는다.
shader_type canvas_item;

uniform sampler2D mask : filter_nearest;
uniform vec2 mask_pos; // 마스크가 놓인 자리 (캔버스 좌표)
uniform vec2 mask_size = vec2(1920.0, 1080.0);
uniform float puddle_strength = 0.6;
uniform float stone_strength = 0.0; // 젖음이 곱해진 값
uniform float blur = 0.0; // 상이 번지는 폭 (캔버스 px, 세로 기준. 가로는 절반). 배경 반사와 같게
uniform float fade = 0.6; // 머리 쪽이 옅어지는 정도 (0 = 끝까지 같음, 1 = 끝에서 사라짐)
uniform sampler2D blood_shape : filter_nearest, repeat_disable; // 핏물의 두께 (R, 격자 한 칸 = 1픽셀)
uniform vec2 blood_from;             // 그 왼쪽 위가 놓이는 자리 (격자 칸)
uniform vec2 blood_offset;           // 캔버스 좌표 → 핏물의 바닥 좌표 (px)
uniform float blood_dot = 3.0;       // 격자 한 칸 (px)
uniform float blood_strength = 0.0;  // 핏물에 비치는 세기 (0 = 핏물 없음)
instance uniform float top_y = -100.0; // 그림 맨 위 y (뒤집기 전, 발밑 = 0)

varying vec2 canvas_pos;
varying float local_y;
varying vec4 tint;

void vertex() {
	local_y = VERTEX.y;
	tint = COLOR;
	canvas_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	// 1. 둘레 25곳을 가운데가 진하게 섞는다 (배경 반사 wet_floor.gdshader 와 같은 모양)
	if (blur > 0.0) {
		vec2 per_px = vec2(dFdx(UV.x) / dFdx(canvas_pos.x), dFdy(UV.y) / dFdy(canvas_pos.y));
		vec4 sum = vec4(0.0);
		float total = 0.0;
		for (int i = -2; i <= 2; i++) {
			for (int j = -2; j <= 2; j++) {
				float w = (3.0 - abs(float(i))) * (3.0 - abs(float(j)));
				total += w;
				// 지금 장 밖은 없음 — 시트의 옆 장을 읽지 않게. 색은 알파를 곱해 섞는다
				vec2 at = UV + vec2(float(i) * 0.25, float(j) * 0.5) * blur * per_px;
				if (all(greaterThanEqual(at, REGION_RECT.xy)) && all(lessThan(at, REGION_RECT.xy + REGION_RECT.zw))) {
					vec4 c = textureLod(TEXTURE, at, 0.0);
					sum += vec4(c.rgb * c.a, c.a) * w;
				}
			}
		}
		COLOR = vec4(sum.rgb / max(sum.a, 0.0001), sum.a / total) * tint;
	}
	// 2. 바닥 마스크 안에서만, 발에서 멀수록 옅게
	vec2 uv = (canvas_pos - mask_pos) / mask_size;
	vec4 m = texture(mask, uv);
	vec2 inside = step(vec2(0.0), uv) * step(uv, vec2(1.0));
	float s = (m.r * puddle_strength + m.g * stone_strength) * inside.x * inside.y;
	// 3. 핏물 위: 밝기만 남겨 핏빛으로 비친다
	if (blood_strength > 0.0) {
		float deep = texelFetch(blood_shape, ivec2(floor((canvas_pos + blood_offset) / blood_dot) - blood_from), 0).r;
		if (deep > 0.0) {
			COLOR.rgb = dot(COLOR.rgb, vec3(0.3, 0.59, 0.11)) * vec3(1.0, 0.16, 0.2) + COLOR.rgb * vec3(0.3, 0.05, 0.06);
			s = smoothstep(0.0, 0.02, deep) * blood_strength;
		}
	}
	float t = clamp(local_y / min(top_y, -0.001), 0.0, 1.0);
	COLOR.a *= s * (1.0 - fade * t);
}
