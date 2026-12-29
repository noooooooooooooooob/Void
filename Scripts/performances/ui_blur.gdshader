// UI 를 한 묶음으로 흐리고 옅게 (UltimateFocus). 캔버스 그룹의 재질이라 screen_tex 에는 UI 만 들어 있다.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;
uniform float blur = 10.5;
uniform float dim = 0.6;
uniform float dark = 0.0;
uniform float grey = 0.0;

void fragment() {
	float r = amount * blur / 1080.0 / SCREEN_PIXEL_SIZE.y;
	vec4 sum = vec4(0.0);
	float total = 0.0;
	// 그룹 그림은 색에 알파가 이미 곱해져 있어 그대로 섞으면 된다
	for (int i = 0; i < 48; i++) {
		float d = sqrt((float(i) + 0.5) / 48.0) * 2.2;
		float a = float(i) * 2.39996;
		float w = exp(-d * d * 0.5);
		sum += textureLod(screen_tex, SCREEN_UV + vec2(cos(a), sin(a)) * d * r * SCREEN_PIXEL_SIZE, 0.0) * w;
		total += w;
	}
	vec4 c = sum / total;
	c.rgb /= max(c.a, 0.0001);
	c.rgb = mix(c.rgb, vec3(dot(c.rgb, vec3(0.21, 0.72, 0.07))), grey) * pow(1.0 - dark, 2.2);
	// 조금 옅게도 해서 뒤의 밝은 이펙트가 비친다 (하늘로 쏘는 피가 차례 줄에서 뚝 끊기지 않게)
	COLOR = vec4(c.rgb * pow(1.0 - dim * amount, 2.2), c.a * (1.0 - 0.25 * amount));
}
