// 핏빛 비가 내리는 동안 밝은 배경만 살짝 어둡게 (BloodRain 의 Shade). 원래 어두운 배경은 거의 그대로다. 유닛 뒤에 그려진다.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float strength = 0.0; // 가장 밝은 곳이 어두워지는 비율

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float lum = dot(pow(max(c, vec3(0.0)), vec3(0.4545)), vec3(0.3, 0.59, 0.11));
	COLOR = vec4(c * pow(1.0 - strength * smoothstep(0.12, 0.4, lum), 2.2), 1.0);
}
