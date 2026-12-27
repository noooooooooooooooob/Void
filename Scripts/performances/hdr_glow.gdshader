shader_type canvas_item;
render_mode unshaded;
// 이펙트 그림의 밝은 픽셀만 HDR(1 이상)로 끌어올린다 (2026-12-27, 덧난 상처의 X자 흉터·주먹).
// 빛 번짐이 있는 배경(BattleMood 의 bloom, 지금은 산 신사)에서 그 픽셀이 번진다. 번짐이 없는 배경에서는 조금 밝아지기만 한다.
// unshaded: 밤·비로 화면이 어두워져도 스스로 빛나는 것처럼 보이게 조명을 받지 않는다.

// 밝은 픽셀에 곱하는 배율 (1 = 원래 그림)
uniform float boost : hint_range(1.0, 6.0, 0.1) = 2.5;
// 이 밝기부터 끌어올리기 시작 (선형 밝기, 가장 밝은 채널 기준). 어두운 피색·외곽선은 그대로 둔다
uniform float from : hint_range(0.0, 1.0, 0.01) = 0.55;

void fragment() {
	float peak = max(COLOR.r, max(COLOR.g, COLOR.b));
	COLOR.rgb *= mix(1.0, boost, smoothstep(from, 1.0, peak));
}
