# 첫 원정 Aseprite 원본

배경과 지도는 640×360, 대원과 적은 한 프레임에 64×64로 편집한다. 캐릭터 발밑 기준은 (32, 64)이다. 홍연은 그림체 기준으로만 쓰며 이 폴더에서 내보내지 않는다.

| 원본 | 캔버스 | 구성 |
| --- | --- | --- |
| office, village, square, crew, decapolis, outskirts | 640×360 | 원래 PNG의 손실 없는 단일 레이어 |
| reliquary | 640×360 | 광장, 저물녘, 받침대, 문양 레이어 |
| hero, holt, wes, ines | 64×64 | idle 8장, attack 8장, hit 6장 |
| void_hound, rift_watcher | 64×64 | idle, attack, hit 각 1장 |
| charms | 64×64 | feather, aegis, fang 각 1장 |

## 내보내기

Aseprite에서 원본을 저장한 뒤 저장소 최상위 폴더에서 실행한다. Aseprite가 PATH에 없으면 명령의 aseprite 대신 설치한 실행 파일의 전체 경로를 쓴다.

```powershell
aseprite -b --script Art_src/expedition/export.lua
aseprite -b --script-param check=1 --script Art_src/expedition/export.lua
```

첫 명령은 전체 크기와 태그, 빈 프레임을 검사한 뒤 달라진 PNG만 `Art/expedition`에 저장한다. 두 번째 명령은 파일을 쓰지 않고 현재 PNG가 원본과 맞는지 검사한다. 새로 만든 원본과 내보낸 PNG는 함께 커밋한다. Aseprite 1.3.18.7에서 확인했다.

대원 시트는 8열 3행이다. 피격 마지막 두 칸은 빈칸이다. 캐릭터 재생 속도와 프레임별 시간은 Godot의 `entities/units/*/*_frames.tres`에서 관리한다. 적의 공격과 피격은 `CrewArt.frames()`가 같은 칸을 순서에 따라 다시 사용한다. Aseprite에서 변경한 타이밍은 PNG에 저장되지 않는다.

전리품·민가·연못은 640×360의 가운데 496×279를 잘라 3배로 보여 준다. 주요 요소는 좌상단 (72, 39)에서 시작하는 이 영역 안에 둔다.
