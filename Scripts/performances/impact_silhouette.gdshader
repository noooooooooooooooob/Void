// 임팩트 프레임 실루엣 셰이더 — 그림 모양 그대로 한 색으로 칠한다 (빛을 받지 않음).
// 전투 화면(BattleScreen._on_impact)·연출 화면 독이 임팩트 동안 행위자·맞은 대상 그림에 잠깐 씌웠다가 원래 material 로 되돌린다.
// (설계 docs/superpowers/specs/2026-12-07-impact-frame-design.md)
shader_type canvas_item;
render_mode unshaded;

// 실루엣 색 (알파는 그림 알파·modulate 알파에 곱함 — 쓰러져 반투명한 유닛은 실루엣도 반투명)
uniform vec4 color : source_color = vec4(1.0);

void fragment() {
	COLOR = vec4(color.rgb, texture(TEXTURE, UV).a * color.a * COLOR.a);
}
