extends GutTest
# 캐릭터 전투 그림: idle 은 홍연과 같은 8장·같은 속도, hit 1장·attack 2장 (2026-12-05).

# 유닛 폴더 → 그림 묶음 파일 (2026-12-22 유닛마다 폴더)
const FRAMES := {
	"bram": "bram_welburn/bram_frames", "serian": "serian/serian_frames", "protagonist": "protagonist/protagonist_frames",
	"kasper_holt": "kasper_holt/kasper_holt_frames", "wes_brandt": "wes_brandt/wes_brandt_frames", "ines_halver": "ines_halver/ines_halver_frames",
}

func test_idle_matches_hongyeon():
	var hong: SpriteFrames = load("res://entities/units/hongyeon/hongyeon_frames.tres")
	for n in FRAMES:
		var f: SpriteFrames = load("res://entities/units/%s.tres" % FRAMES[n])
		assert_eq(f.get_frame_count(&"idle"), hong.get_frame_count(&"idle"), n + " idle 장 수")
		assert_eq(f.get_animation_speed(&"idle"), hong.get_animation_speed(&"idle"), n + " idle 속도")
		assert_eq(f.get_frame_count(&"hit"), 1, n + " hit")
		assert_eq(f.get_frame_count(&"attack"), 2, n + " attack")
