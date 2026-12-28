// 궁극기 공통 시작의 배경 덮개 (UltimateFocus 의 Veil). 지금까지 그려진 화면(배경)을 읽어 흐리고 어둡게 다시 그린다.
// 유닛은 이 덮개보다 나중에 그려져서 또렷하게 남는다. 값은 UltimateFocus 스크립트가 넣는다.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;  // 0 = 그대로, 1 = 다 흐려짐
uniform float blur = 10.5;   // 다 흐려졌을 때의 번짐 (1080 줄 화면의 px)
uniform float dim = 0.65;     // 다 흐려졌을 때 어두워지는 비율
uniform float dark = 0.0;    // 여기에 더해 순간적으로 어두워지는 비율
uniform float grey = 0.0;    // 흑백 (0~1)

void fragment() {
	// 1. 둘레 48곳을 소용돌이 모양으로 골라 가운데가 진하게 섞는다
	float r = amount * blur / 1080.0 / SCREEN_PIXEL_SIZE.y;
	vec3 sum = vec3(0.0);
	float total = 0.0;
	for (int i = 0; i < 48; i++) {
		float d = sqrt((float(i) + 0.5) / 48.0) * 2.2;
		float a = float(i) * 2.39996;
		float w = exp(-d * d * 0.5);
		sum += textureLod(screen_tex, SCREEN_UV + vec2(cos(a), sin(a)) * d * r * SCREEN_PIXEL_SIZE, 0.0).rgb * w;
		total += w;
	}
	vec3 c = sum / total;
	// 2. 어둡게, 흑백으로 (눈에 보이는 밝기 기준이라 제곱해서 곱한다)
	float lum = dot(pow(max(c, vec3(0.0)), vec3(0.4545)), vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(pow(pow(lum, 1.15) * 0.85, 2.2)), grey);
	// 원래 어두운 배경(밤)은 덜 어둡게 — 유닛의 검은 옷이 배경에 묻히지 않게
	float bright = mix(0.3, 1.0, smoothstep(0.05, 0.3, lum));
	COLOR = vec4(c * pow((1.0 - dim * amount * bright) * (1.0 - dark * bright), 2.2), 1.0);
}
