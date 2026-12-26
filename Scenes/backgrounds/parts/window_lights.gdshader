shader_type canvas_item;
// unshaded = 밤에 화면이 어두워져도 불빛은 그대로. premul = 창문은 덮고, 번지는 빛은 그림 위에 더한다
render_mode unshaded, blend_premul_alpha;
// 먼 누각의 창문 불빛. TEXTURE = 창문 지도 (R 밝기, G 켜지는 순서, B 번지는 빛 — make_peak_windows.py 가 만든다).
// 값은 WindowLights 가 시각에 맞춰 넣는다.
uniform vec4 core : source_color = vec4(1.0, 0.86, 0.55, 1.0); // 창문 가운데 색
uniform vec4 light : source_color = vec4(1.0, 0.62, 0.26, 1.0); // 번지는 빛의 색
uniform float strength : hint_range(0.0, 1.0) = 0.9; // 불빛 세기
uniform float glow : hint_range(0.0, 2.0) = 0.8; // 둘레로 번지는 빛의 세기
uniform float progress : hint_range(0.0, 1.0) = 0.0; // 켜진 정도 (0 = 모두 꺼짐, 1 = 모두 켜짐)
uniform float flicker : hint_range(0.0, 1.0) = 0.1; // 일렁이는 폭

void fragment() {
	vec4 m = texture(TEXTURE, UV);
	float on = clamp((progress - m.g * 0.85) / 0.15, 0.0, 1.0); // 순서대로 하나씩
	float sway = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * (1.5 + m.g * 2.0) + m.g * 60.0));
	float power = strength * on * sway;
	COLOR = vec4(core.rgb * m.r * power + light.rgb * m.b * glow * power, m.r * power);
}
