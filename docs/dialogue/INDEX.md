# Eyes on You 대사집 차례

이 폴더에는 플레이어가 읽거나 듣는 글이 모두 모여 있다. 기준은 코드다. 코드에서 글을 고치면 여기도 같은 커밋에서 고친다.
한국어 칸은 코드의 글자열 그대로이고, 줄이 있는 자리는 줄 번호 대신 파일과 함수 이름으로 적는다.

영어 칸은 2026-12-23 에 모두 채웠다. 대사는 한국어를 직역하지 않고, 영어로 더빙했을 때 들릴 말로 썼다.
다른 언어로 옮길 때도 이 영어를 한국어와 함께 본다. 게임이 실제로 읽는 번역은 `locale/<말>.po` 에 있고, 옮기는 방법은 `docs/localization/guide.md` 에 있다.

대사의 말투는 `docs/design/dialogue_voice.md` 를, 메뉴와 설명의 말투는 `docs/design/ui_text.md` 를 따른다. 대사를 고쳐 온 기록과 사용자가 확정한 줄은 `docs/design/dialogue_review.md` 에 있다. 새 줄을 쓰기 전에 이 문서들을 먼저 읽는다.

## 1. 어느 파일에 무엇이 있는가

| 파일 | 실린 것 | 글자열 수 |
|---|---|---|
| [briefing_routes.md](briefing_routes.md) | 오프닝과 첫 교신, 막과 방 앞의 브리핑, 스토리 모드 브리핑, 지도의 방 카드와 방에 들어설 때의 말, 방 안을 걸어갈 때의 말, 추천 까닭, 지도 화면의 고정 문구 | 426 |
| [veil_ingame.md](veil_ingame.md) | 방 안에서 VEIL 이 하는 무전. 처음 만나는 적과 장치, 함정, 화면이 꺼지는 비트, 게이트와 레버, 특별한 경비, 정산판, 도전방, SENTINEL 보스전, 배경 표지판 | 119 |
| [dark_rooms.md](dark_rooms.md) | 막마다 몇 곳만 있는 불 꺼진 방에서 VEIL 이 하는 짧은 무전 가운데 어느 방에서나 나오는 말. 한 방에서만 나오는 말은 `briefing_routes.md` 의 그 방 항목에 있다 | 25 |
| [rival.md](rival.md) | 라이벌 '?' 의 말. 지도의 보라색 추천, 지난 결말을 기억하는 말, 체력 한 칸을 잠글 때, 14-1 최종 보스전과 그때 VEIL 이 하는 말 | 42 |
| [endings.md](endings.md) | 드라이브 처리 고르기, 결말 아홉 가지의 이름과 장면, 탈출 직후의 말, 크레딧 | 129 |
| [story_docs.md](story_docs.md) | 수임 기록, 드라이브의 화면과 VEIL 의 고백, 14-2 복도, 이름 없는 층, 격리 병동의 회사 문서, 서버 로그, 기록 재진입 화면 | 142 |
| [ui.md](ui.md) | 타이틀, 최근 업데이트, 요령, 설정, 일시정지, 쓰러진 뒤의 화면, 레벨 업, 스킬, 적의 이름, 튜토리얼, 놀이 중의 표시, 효과음 자막 | 이야기 대사 76, 화면 문구 342 |

`ui.md` 의 이야기 대사는 VEIL 이 말하는 5절과 6.1b 를 센 것이다. 2.1절의 최근 업데이트는 날짜가 있는 기록이라 번역하지 않고, 위의 수에도 넣지 않았다.

## 2. 누가 말하는가

| 화자 | 화면의 모습 | 말투 |
|---|---|---|
| VEIL, 신뢰 낮음 | 하늘색 이름과 초상 | 합쇼체로 사실과 할 일만 말한다. |
| VEIL, 신뢰 중간 | 같음 | 합쇼체에 -네요, -죠가 섞인다. 자기 의견과 모르는 것을 말한다. |
| VEIL, 신뢰 높음 | 같음 | 해요체와 합쇼체를 섞고 지시는 -세요로 한다. 판단을 맡기고 마른 농담을 한다. |
| '?', 라이벌 | 보라색 이름, 지직거리는 초상 | 공손하지만 결이 어긋난 존댓말. 막 5로 갈수록 짧고 차가워진다. 이름은 언제나 '?' 다. |
| SENTINEL | 붉은 큰 글자 | 설비 통보문. 감지한 것과 할 동작만 적는다. |
| 문서와 화면 기록 | 종이나 단말기 | 기록체. 날짜, 상태, 조치만 적고 감상을 적지 않는다. |
| 지도 카드의 설명 | 카드 위쪽의 글 | 화자가 없는 평서문. 그 방에 무엇이 있는지 적는다. |

## 3. 한 글은 한 곳에만 싣는다

같은 글자열을 두 파일에 적으면 한쪽만 고치게 된다. 자리가 헷갈리는 것은 아래처럼 정했다.

- 막이 바뀌는 순간의 말은 `briefing_routes.md` 3절에 있다.
- 기록 재진입 뒤의 첫 브리핑은 `briefing_routes.md` 2절에, 재진입 화면의 문구는 `story_docs.md` 8절에 있다.
- 방 안을 걸어갈 때 '?' 가 하는 말은 방 카드와 함께 `briefing_routes.md` 5절에 있다.
- 지난 결말을 기억하는 '?' 의 말은 `rival.md` 3절에 있다.
- SENTINEL 을 쓰러뜨린 뒤 처음 들리는 '?' 의 말은 `veil_ingame.md` 8절에 있다.
- 도전방의 표지와 안내는 `veil_ingame.md` 7절에 있다.
- 불 꺼진 방에서 하는 말은 어느 방에서나 나오면 `dark_rooms.md` 에, 한 방에서만 나오면 `briefing_routes.md` 의 그 방 항목에 있다.
- 격리 병동의 잠긴 문 앞에서 VEIL 이 하는 말은 문서와 함께 `story_docs.md` 6절에 있다.
- 막 이름은 `ui.md` 9.3 에 있다.
- 배경 그림에 적힌 표지판은 `veil_ingame.md` 부록에 있다.

## 4. 싣지 않은 것

- 개발할 때만 보이는 화면의 글. `PlaygroundOverlay.gd`, `DebugOverlay.gd`, `Screenshotter.gd`, `IgShotter.gd`, `Poster*.gd`, `ThumbCanvas.gd`, 설정의 디버그 칸, `CoreTunnel.gd` 의 시험용 안내가 여기에 든다.
- 주석, 로그 출력, 그룹 이름, 파일 경로처럼 플레이어가 보지 않는 글자열.
- `MapsOutskirts.gd` 의 `easter_egg` 에 든 `veil_line`. 지금은 어디서도 읽지 않는 값이다.
- `MISSION COMPLETE`, `MISSION FAILED` 처럼 원문이 영어인 연출용 글. 다만 뜻을 알아야 옮길 수 있는 자리에는 설명으로 적어 두었다.
- `RouteData.gd` 의 `tags`(우회, 은폐, 근접전 등)와 `StageChallenge.gd` 의 '타이머 초과'. 추천할 스킬을 고르거나 코드끼리 주고받는 값이라 화면에 나오지 않는다.

## 5. 소스마다 어디에 실렸는가

대사집을 만들 때 센 글자열 수다. 그 뒤로 바뀐 것은 다시 세지 않았다.

방마다 있는 표는 `python tools/dialogue_doc.py` 가 코드와 영어판에서 다시 쓴다. 손으로 적은 줄까지 코드와 맞는지는
`python tools/dialogue_doc.py --check` 로 본다. 대사를 바꾼 커밋에서 둘을 함께 돌린다.

| 소스 | briefing_routes | veil_ingame | rival | endings | story_docs | ui |
|---|---|---|---|---|---|---|
| `ArcturusDocumentOverlay.gd` |  |  |  |  | 4 |  |
| `Briefing.gd` | 5 |  | 6 |  |  |  |
| `CoreTunnel.gd` |  |  |  |  | 3 |  |
| `Credits.gd` |  |  |  | 21 |  |  |
| `Death.gd` |  |  |  |  |  | 10 |
| `DisposalChoiceOverlay.gd` |  |  |  | 11 |  |  |
| `Ending.gd` |  |  |  | 17 |  |  |
| `EndingResolver.gd` |  |  |  | 80 |  |  |
| `Enemy.gd` |  | 2 |  |  |  |  |
| `ReentryOverlay.gd` |  |  |  |  | 17 |  |
| `RouteData.gd` | 232 |  |  |  |  |  |
| `RouteMap.gd` | 30 |  | 4 |  |  |  |
| `Stage.gd` |  | 2 |  |  |  |  |
| `VeilDialogue.gd` | 107 | 6 |  |  | 59 | 66 |
| `VeilSight.gd` |  | 17 |  |  |  |  |
| `boss/SentinelDirector.gd` |  | 31 |  |  |  |  |
| `enemy/ShieldBehavior.gd` |  | 2 |  |  |  |  |
| `final/FinalClose.gd` |  |  | 7 |  |  |  |
| `final/FinalStage.gd` |  |  | 21 |  |  |  |
| `maps/MapsElectrical.gd` | 6 |  |  |  |  |  |
| `maps/MapsEscape.gd` | 17 |  |  |  |  |  |
| `maps/MapsFacility.gd` | 4 |  |  |  |  |  |
| `maps/MapsGarage.gd` | 2 |  |  |  |  |  |
| `maps/MapsHazard.gd` | 2 |  |  |  |  |  |
| `maps/MapsOutskirts.gd` | 5 |  |  |  |  |  |
| `maps/MapsSubway.gd` | 2 |  |  |  |  |  |
| `maps/MapsWarehouse.gd` | 5 |  |  |  |  |  |
| `maps/MapsWater.gd` | 9 |  |  |  |  |  |
| `stage/StageChallenge.gd` |  | 7 |  |  |  |  |
| `stage/StageClear.gd` |  | 11 |  |  |  |  |
| `stage/StageGimmicks.gd` |  | 2 |  |  |  |  |
| `stage/StageHiddenArchive.gd` |  |  |  |  | 49 |  |
| `stage/StageMidGate.gd` |  | 9 |  |  |  |  |
| `stage/StageRewards.gd` |  | 3 |  |  |  |  |
| `stage/StageRivalMarks.gd` |  |  | 4 |  |  |  |
| `stage/StageSecrets.gd` |  | 5 |  |  | 10 |  |
| `stage/StageTerrain.gd` |  | 1 |  |  |  |  |
| `stage/StageVeilBeats.gd` |  | 21 |  |  |  |  |
| 합계 | 426 | 119 | 49 | 129 | 142 | 76 |

## 6. 앞으로 볼 것

- 스킬과 적의 설명에는 `Player.gd`, `Enemy.gd` 의 수치와 움직임이 적혀 있다. 수치를 바꾸면 `SkillTreeData.gd`, `BestiaryData.gd` 의 설명과 `ui.md`, `locale/` 의 번역을 같은 커밋에서 고친다.
