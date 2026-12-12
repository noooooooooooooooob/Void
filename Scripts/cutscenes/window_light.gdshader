shader_type canvas_item;
// 고아원 밤 그림의 불 켜진 창문을 끄는 조각. 씬 1 Illustration/Canvas/LitWindow(ColorRect)에 쓴다.
// 그림에는 창문 하나가 켜져 있고, 이 조각이 그 위에 옆의 꺼진 창문을 덮는다.
// 얼마나 덮을지는 ColorRect 의 color 로 정한다: 빨강 1 = 켜짐(안 덮음), 어두울수록 꺼짐. 컷신 애니메이션 play 가 color 를 움직인다.

// 고아원 밤 그림 (Art/backgrounds/cutscenes/orphanage_night.png)
uniform sampler2D art : source_color, filter_linear;

// 아래 좌표는 원본 그림(1672×941) 픽셀. 그림을 바꾸면 같이 고친다
const vec2 ART_SIZE = vec2(1672.0, 941.0);
// 이 조각이 덮는 크기
const vec2 PATCH_SIZE = vec2(136.0, 184.0);
// 대신 보여 줄 꺼진 창문의 가운데
const vec2 DARK_WINDOW = vec2(1161.8, 525.0);

void fragment() {
	vec2 delta = (UV - vec2(0.5)) * PATCH_SIZE;
	vec2 q = abs(delta);
	// 창문과 위 처마의 불빛까지 1, 가장자리는 부드럽게 0
	float mask = (1.0 - smoothstep(42.0, 66.0, q.x)) * (1.0 - smoothstep(76.0, 91.0, q.y));
	float off = clamp((1.0 - COLOR.r) / 0.93, 0.0, 1.0);
	COLOR = vec4(texture(art, (DARK_WINDOW + delta) / ART_SIZE).rgb, mask * off);
}
