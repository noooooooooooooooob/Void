# 배경 흔들림 (깃발·나무·물웅덩이) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 산 신사 테라스 그림의 깃발·나무·물웅덩이를 마스크 + 셰이더로 640×360 픽셀 단위로 흔들어 빛 없이도 생동감을 준다.

**Architecture:** 파이썬 스크립트가 테라스 원본 색으로 RGB 마스크(R 깃발, G 잎, B 웅덩이)를 만든다. canvas_item 셰이더가 Terrace 의 CanvasTexture(그림·노멀맵)를 칸 중심에 맞춘 좌표에서 마스크 세기 × 시간 파형만큼 정수 칸 옮겨 읽는다. Terrace 노드에 ShaderMaterial 로 붙인다.

**Tech Stack:** Godot 4.7.2 GDScript/셰이더, GUT 9.7.1, Python 3 (PIL·numpy·scipy)

**Spec:** `docs/superpowers/specs/2026-12-22-background-sway-design.md`

## Global Constraints

- 마스크·셰이더 좌표는 테라스와 같은 640×360 격자, 옮김은 **정수 칸**만 (번짐 없음), 텍스처 필터 Nearest
- 기본값: 깃발 최대 2칸, 잎 1칸, 웅덩이 1칸
- 노멀맵(`mountain_shrine_4_terrace_n.png`)·석등 빛·발광(`Terrace/Emission`) 은 그대로 동작
- 에디터가 켜져 있으면 바깥에서 `res://` 의 파일을 쓰지 않는다 (씬은 MCP, 끈 상태면 헤드리스 `--editor` + 원래 PackedScene 에 pack)
- 스크립트·셰이더에 한국어 주석 (테스트 제외)
- 커밋은 사용자가 요청할 때만

## Review Focus

- 흔들리는 깃발 앞쪽 가장자리가 1~2칸 비거나 잘림 → 마스크 R·G 를 최대 흔들림만큼 넓혀야 함 (Task 1 검사)
- 깃발 매단 곳(위 끝)이 움직여 깃대에서 떨어져 보임 → 위 끝 R = 0 (Task 1 검사)
- 웅덩이 바깥 돌·이끼가 일렁임 → B 는 웅덩이 3덩어리만 (Task 1 검사)
- 노멀맵이 그림과 어긋나 석등 음영이 따로 놂 → 같은 옮긴 좌표로 노멀 읽기 (Task 2 캡처)
- 패럴랙스로 Terrace 폭이 늘어도 칸 맞춤 유지 → UV 기준으로 640×360 칸 계산 (Task 2 캡처)

---

### Task 1: 마스크 그림

**Files:**
- Create: `Art_src/backgrounds/mountain_shrine/make_terrace_mask.py`
- Create: `Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace_m.png` (스크립트 출력, 가져오기 = Lossless·Nearest·밉맵 없음, 테라스와 같게)

**Interfaces:**
- Produces: 640×360 RGB PNG. R = 깃발·매단 천 세기 0~255 (매단 곳 0 → 끝 255, 바깥 2칸까지 넓힘), G = 잎 세기 0~255 (바깥 1칸 넓힘), B = 웅덩이 0/255

- [ ] **Step 1: 스크립트에 자체 검사 `check(mask, src)` 를 먼저 쓴다** — 실패하면 AssertionError:
  - 크기 (640, 360)
  - B 의 연결 덩어리 3개, 합계 1,400~1,800 px, 모두 y ≥ 190
  - 깃발 3개 각각: 덩어리 맨 윗줄 R 평균 < 30, 맨 아랫줄 R 평균 > 200
  - R 이나 G 가 있는 픽셀의 원본 알파가 0 인 비율 < 40% (넓힌 테두리만 투명 위에)
  - R·G·B 가 겹치는 픽셀 0
- [ ] **Step 2: 마스크 생성 전에 돌려 실패 확인** — `python -I Art_src/backgrounds/mountain_shrine/make_terrace_mask.py --check-only` → 마스크 파일이 없어 실패
- [ ] **Step 3: `build(src_path) -> np.ndarray` 구현** — 웅덩이는 물 색(#8f8ea6 #a3a6c1 #b0b3cc #c8cce0 #736770 #585157 #f6c772 #e2b875 #fff0c4) 덩어리 중 반사색이 닿는 것 (2×2 열림 후 구멍 메움, y ≥ 190). 깃발·매단 천은 붉은 천 색, 잎은 나무 초록 색으로 고르고 범위는 원본을 보고 정한다. 깃발 세기 = 덩어리 위 끝에서 아래로 0→1
- [ ] **Step 4: 실행 → 검사 통과, PNG 저장, 마스크를 원본 위에 겹친 확인 그림을 눈으로 확인**
- [ ] **Step 5: 에디터가 꺼진 상태에서 PNG 를 넣고 `--headless --import`**

### Task 2: 흔들림 셰이더 + 산 신사 연결

**Files:**
- Create: `Scenes/backgrounds/parts/terrace_sway.gdshader`
- Modify: `Scenes/backgrounds/mountain_shrine.tscn` (Terrace 에 `material = ShaderMaterial`, local to scene 아님)
- Test: `tests/backgrounds/test_mountain_shrine.gd`

**Interfaces:**
- Consumes: Task 1 마스크 PNG
- Produces: 셰이더 uniform — `sway_mask : sampler2D` (filter_nearest), `grid := vec2(640, 360)`, `flag_amp := 2.0` (칸), `flag_speed := 1.6`, `gust := 0.5`, `leaf_amp := 1.0`, `leaf_speed := 2.3`, `puddle_amp := 1.0`, `puddle_speed := 1.2`, `sparkle_rate := 0.6` (초당 반짝임 비율), `sparkle_gain := 1.6`

- [ ] **Step 1: 실패하는 테스트**

```gdscript
func test_terrace_sway_material():
	var r := bg.get_node("Terrace") as TextureRect
	var m := r.material as ShaderMaterial
	assert_not_null(m)
	assert_eq(m.shader.resource_path, "res://Scenes/backgrounds/parts/terrace_sway.gdshader")
	var mask := m.get_shader_parameter("sway_mask") as Texture2D
	assert_eq(mask.resource_path, "res://Art/backgrounds/battle/mountain_shrine/mountain_shrine_4_terrace_m.png")
	assert_eq(mask.get_size(), Vector2(640, 360))
	assert_eq(r.texture.get_size(), Vector2(640, 360))  # CanvasTexture 그대로
```

- [ ] **Step 2: GUT (프로젝트 복사본) 실행 → 위 테스트 FAIL**
- [ ] **Step 3: 셰이더 작성** — 칸 좌표 `c = floor(UV * grid)`; 옮김 칸 `dx = round(R*flag_amp*wave(TIME, c.y) + G*leaf_amp*wave2(...))`, 웅덩이는 `round(B*puddle_amp*sin(TIME*puddle_speed + c.y*1.7))`; 새 UV `(c + vec2(dx, 0) + 0.5) / grid` 로 `TEXTURE`·`NORMAL_TEXTURE` 를 읽어 `COLOR`·`NORMAL_MAP` 에. 반짝임: B 이고 그 픽셀 밝기 > 0.6 일 때 `hash(c, floor(TIME*sparkle_rate*…))` 로 드물게 `rgb *= sparkle_gain`. 파형은 sin 두 개 겹침 + gust 로 세기 변화 (만드는 사람 몫)
- [ ] **Step 4: 씬 연결** — 에디터 켜짐: MCP `node_set_property` Terrace.material = `{"__class__":"ShaderMaterial", "shader": ...}` 후 인스펙터 안내로 sway_mask 지정이 막히면 헤드리스로. 에디터 꺼짐: 헤드리스 `--editor` pack (BattleMood.haze_material = Peaks.material 다시 묶기 포함), 저장 전 백업과 diff 해서 Terrace material 말고 바뀐 것 없음 확인
- [ ] **Step 5: GUT 전체(`tests/backgrounds`) → PASS**
- [ ] **Step 6: 캡처 확인** — 1920×1080 로 밤 22시·낮 10시, 0.25초 간격 4장씩: 깃발 끝·잎·웅덩이만 1~2칸 움직임, 깃대·돌바닥·석등은 안 움직임, 가장자리 구멍 없음, 석등 음영이 그림과 같이 움직임. 비교 그림을 사용자에게 보여 줌
- [ ] **Step 7: `docs/progress.md` 에 한 줄, CLAUDE.md "연출"/배경 쪽에 셰이더·마스크 규약 한 줄**
