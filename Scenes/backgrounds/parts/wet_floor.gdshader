// 젖은 바닥 배경 반사 (WetFloor). 이 노드보다 먼저 그려진 화면(하늘·해·달·산·테라스·석등 빛)을
// 마스크의 기준선에서 위아래로 뒤집어 읽는다. 흔들림은 없다 — 비치는 것이 움직일 때만 반사도 움직인다.
// 마스크: R = 웅덩이, G = 비치는 돌, B = 기준선 y (마스크 픽셀 값 그대로)
// unshaded: 읽은 화면은 이미 장면 어둠·빛이 들어간 색이라 한 번 더 곱하지 않는다
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform sampler2D mask : filter_nearest;
uniform float puddle_strength = 0.8;
uniform float blur = 0.0; // 비친 상이 번지는 폭 (마스크 픽셀, 세로 기준. 가로는 절반)
uniform float glare_from = 0.15; // 비친 색이 이보다 밝으면 (선형 밝기)
uniform float glare_cut = 0.0;   // 넘친 만큼을 이 비율로 깎는다 (밤에만, 시각이 곱해진 값)
uniform float stone_strength = 0.0; // 젖음이 곱해진 값
uniform float stone_darken = 0.0; // 젖음이 곱해진 값
// 물에 비친 색에 곱하는 색 (하늘보다 조금 어둡고 푸르게)
uniform vec3 water_tint = vec3(0.8, 0.85, 0.95);

void fragment() {
	vec4 m = texture(mask, UV);
	// 1. 픽셀 그림의 칸 가운데로 맞춰, 기준선에서 뒤집은 칸을 고른다
	vec2 size = vec2(textureSize(mask, 0));
	vec2 cell = floor(UV * size);
	vec2 mirrored = vec2(cell.x, clamp(2.0 * round(m.b * 255.0) - cell.y, 0.0, size.y - 1.0));
	// 2. 그 칸이 화면 어디인지: 마스크 UV 1 만큼이 화면 UV 로 얼마인지 곱한다 (줌·흔들림·화면 비율과 상관없이 맞음)
	vec2 per_uv = vec2(dFdx(SCREEN_UV.x) / dFdx(UV.x), dFdy(SCREEN_UV.y) / dFdy(UV.y));
	vec2 at = SCREEN_UV + ((mirrored + 0.5) / size - UV) * per_uv;
	//    잔물결에 번진 것처럼 둘레 25칸을 가운데가 진하게 섞는다. 칸 단위로 읽어 픽셀 그림 느낌은 남는다
	vec3 seen = vec3(0.0);
	float total = 0.0;
	for (int i = -2; i <= 2; i++) {
		for (int j = -2; j <= 2; j++) {
			vec2 step_px = vec2(float(i) * 0.25, float(j) * 0.5) * blur;
			float w = (3.0 - abs(float(i))) * (3.0 - abs(float(j)));
			seen += texture(screen_tex, at + step_px / size * per_uv).rgb * w;
			total += w;
		}
	}
	seen /= total;
	//    밤의 석등처럼 밝은 것은 눌러서, 웅덩이가 스스로 빛나는 것처럼 보이지 않게 한다 (색은 그대로)
	float top = max(seen.r, max(seen.g, seen.b));
	if (top > glare_from) {
		seen *= (glare_from + (top - glare_from) * (1.0 - glare_cut)) / top;
	}
	// 3. 웅덩이는 늘, 돌은 젖은 만큼. 돌은 젖으면 어두워지기도 한다
	//    원하는 색 = 바닥 × keep + 반사 × s → 알파 섞기에 맞게 나눠 넣는다
	float s = m.r * puddle_strength + m.g * stone_strength;
	float keep = (1.0 - s) * (1.0 - m.g * stone_darken);
	float a = 1.0 - keep;
	COLOR = vec4(seen * mix(vec3(1.0), water_tint, m.r) * s / max(a, 0.0001), a);
}
