# Eyes on You 대사집 차례

이 폴더에는 플레이어가 읽거나 듣는 글이 모두 모여 있다. 기준은 코드이고, 이 책들은 게임에서 뽑아 쓴 것이다. 손으로 고치지 않는다.
대사나 번역을 고친 커밋에서 `python tools/dialogue_doc.py` 를 돌리면 책이 다시 써지고, 게임과 맞는지는 `--check` 로 본다.

말투는 [`../design/dialogue_voice.md`](../design/dialogue_voice.md) 를, 메뉴와 설명의 말투는 [`../design/ui_text.md`](../design/ui_text.md) 를 따른다.
대사를 고쳐 온 기록과 사용자가 확정한 줄은 [`../design/dialogue_review.md`](../design/dialogue_review.md) 에 있다.
다른 언어로 옮길 때는 한국어와 영어를 함께 본다. 게임이 읽는 번역은 `locale/<말>.po` 에 있고, 옮기는 방법은 [`../localization/guide.md`](../localization/guide.md) 에 있다.

## 어느 책에 무엇이 있는가

같은 글자열은 게임에서 처음 나오는 자리 한 곳에만 싣는다. "자리"는 그 말이 있는 함수나 상수의 이름이다.

<!-- 아래 표는 tools/dialogue_doc.py 가 쓴다 -->

| 책 | 실린 것 | 글자열 수 |
|---|---|---|
| [briefing_routes.md](briefing_routes.md) | 브리핑과 지도와 방에서 하는 말 | 443 |
| [dark_rooms.md](dark_rooms.md) | 불 꺼진 방에서 하는 말 | 40 |
| [rival.md](rival.md) | 옛 VEIL 과 최종 보스 | 32 |
| [endings.md](endings.md) | 드라이브를 고르는 일과 결말 | 166 |
| [story_docs.md](story_docs.md) | 문서와 숨은 방과 기록 재진입 | 64 |
| [veil_ingame.md](veil_ingame.md) | 방에서 하는 무전 | 103 |
| [ui.md](ui.md) | 화면의 문구 | 346 |

<!-- 여기까지 -->

## 누가 말하는가

| 화자 | 화면의 모습 | 말투 |
|---|---|---|
| VEIL | 하늘색 이름과 초상 | 첫 현장에 나온 성실한 신입이다. "-습니다"로 말하고 "-세요"로 부탁한다. 신뢰가 쌓여도 말투는 그대로이고, 막의 첫머리에서 한마디를 더한다. |
| '?', 옛 VEIL | 보라색 이름, 지직거리는 초상, 최종 보스전에서는 허공에 뜨는 글자 | 짧은 보고처럼 "-습니다"로 말한다. 묻거나 사과하지 않는다. 이름은 정체를 밝히기 전에는 '?', 밝힌 다음에는 'VEIL-1' 이다. |
| SENTINEL | 붉은 큰 글자 | 설비 통보문이다. 감지한 것과 할 동작만 적는다. |
| 문서와 화면 기록 | 종이나 단말기 | 기록체다. 날짜, 상태, 조치만 적고 감상을 적지 않는다. |

## 싣지 않은 것

- 개발할 때만 보이는 화면의 글과 주석, 로그 출력, 파일 경로처럼 플레이어가 보지 않는 글자열.
- `MISSION FAILED` 처럼 원문이 영어인 연출용 글.
- 배경 그림에 적힌 표지판. 그림에 이미 구워져 있고 원문은 `scripts/gfx` 와 `tools/bake` 의 방 자료에 있다.

## 앞으로 볼 것

- 스킬과 적의 설명에는 `Player.gd`, `Enemy.gd` 의 수치와 움직임이 적혀 있다. 수치를 바꾸면 `SkillTreeData.gd`, `BestiaryData.gd` 의 설명과 번역도 함께 고친다.
