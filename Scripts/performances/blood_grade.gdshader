// 핏빛 비의 화면 색 (BloodRain 의 Grade). 유닛까지 그려진 화면을 읽어 흑백(짙은 빨강만 남김)과 붉은 기를 입힌다.
// UI 는 다른 층이라 걸리지 않는다.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float grey = 0.0; // 흑백 (0~1)
uniform float red = 0.0;  // 붉은 기 (0~1)
uniform vec3 red_tint = vec3(1.08, 0.8, 0.84); // 붉은 기가 다 들었을 때 곱하는 색

void fragment() {
	vec3 c = texture(screen_tex, SCREEN_UV).rgb;
	float lum = dot(pow(max(c, vec3(0.0)), vec3(0.4545)), vec3(0.3, 0.59, 0.11));
	// 짙은 빨강(피, 홍연의 머리·넥타이)만 남긴다. 살색처럼 옅은 붉은색은 흑백이 된다
	float keep = (1.0 - smoothstep(0.16, 0.26, max(c.g, c.b) / max(c.r, 0.0001))) * smoothstep(0.004, 0.02, c.r);
	c = mix(c, mix(vec3(pow(pow(lum, 1.15) * 0.85, 2.2)), c, keep), grey);
	COLOR = vec4(c * pow(mix(vec3(1.0), red_tint, red), vec3(2.2)), 1.0);
}
