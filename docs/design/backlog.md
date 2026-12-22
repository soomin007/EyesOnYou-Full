# 남은 일

앞으로 할 일만 적는다. 끝난 일은 여기서 지우고, 무엇을 왜 바꿨는지는 커밋과 `session_logs/` 에 남긴다.
2026년 12월 23일까지 쓰던 옛 목록은 [`../archive/backlog_2026-12.md`](../archive/backlog_2026-12.md) 에 그대로 있다.
이 문서에서 사용자는 게임을 하는 사람이 아니라 게임의 방향을 정하는 제작자를 가리킨다.

지금 다른 사람이 하고 있는 일이 하나 있다. 메뉴와 안내 같은 화면 문구를 다듬고 영어와 다른 언어로 옮기는 일이다.
이름과 효과가 어긋나던 스킬(삼연사, 오연사)의 이름도 여기서 고친다. 옮기는 방법은 [`../localization/guide.md`](../localization/guide.md) 에 있다.

## 직접 해 보거나 정해야 하는 것

### 새 전투로 한 판을 처음부터 끝까지 해 보기
적이 요원을 알아채고 맞서게 하고 방마다 배치를 새로 짠 뒤로는 봇으로만 재었다. 봇은 짜임새를 볼 뿐 재미있는지는 모른다.
적이 알아챈 순간에 먼저 움직일 틈이 있는지, 회복 조각을 얻으려고 가까이 붙게 되는지, 지치거나 늘어지는 방이 어디인지 본다.
한 판에 걸린 시간도 적어 둔다. 아래의 방 길이와 레벨 속도, itch.io 페이지의 플레이 시간 칸이 모두 그 값을 기다린다.
적의 행동은 `scripts/enemy/*Behavior.gd`, 배치는 `scripts/maps/Maps*.gd` 에서 고치고, 까닭은 [`fun_pass.md`](fun_pass.md) 와 [`encounters.md`](encounters.md) 에 적혀 있다.

### 두 보스전이 재미있는지 보기
금방 끝난다는 말을 듣고 보스의 체력을 요원의 화력에 맞춰 늘린 뒤로 아직 사람이 판정하지 않았다. 무엇을 볼지는
[`sentinel_rework.md`](sentinel_rework.md) 9.14 와 [`final_boss_rework.md`](final_boss_rework.md) 11.5 에 있다. 보스를 잡은 뒤에 걷는 코어 복도(14-2)도 새로 그렸으니 함께 본다.
설정의 디버그 탭에서 "검증 직행"을 누르면 그 장면으로 바로 들어간다. 탭을 여는 방법은 `scripts/Title.gd` 의 `_DEBUG_CODE` 에 있다.

### 마지막 보스전(14-1)에서 정하지 않은 두 가지
2페이즈의 포탄은 제어 코어가 놓인 발판만 겨누는데, 부채꼴로 쏘는 요원은 바닥에 서서도 코어를 맞힌다. 바닥에 서 있는 값을 매길지, 지금처럼 둘지 정해야 한다.
포탄이 남긴 불이 발판을 덮는 시간을 어떻게 셀지도 정하면, 보스전을 봇으로 재는 도구가 그것을 기준으로 삼는다. 선택지와 잰 값은 [`final_boss_rework.md`](final_boss_rework.md) 11.6 에 있고,
고칠 곳은 `scripts/boss/RivalBossDirector.gd` 와 `tools/RivalAudit.gd` 이다.

### itch.io 페이지를 만들고 올리기
넣을 글과 표지, 올리는 순서는 [`../release/itch_page.md`](../release/itch_page.md) 에 준비해 두었다. 계정에서 하는 일이라 직접 해야 한다.
그 문서가 가리키는 화면 사진 다섯 장(`shot_1.png` 부터 `shot_5.png` 까지)은 아직 없다. 화면 문구가 다 바뀐 뒤에 찍어 넣는다.
생성형 AI 를 썼다는 표시, 출시 상태, 가격은 그 문서의 설명을 읽고 정한다.

### 폰에서 해 보기
버튼의 자리와 크기, 세로로 돌렸을 때 멈췄다가 다시 이어지는지, 새 그림에서도 화면이 끊기지 않는지는 폰에서만 알 수 있다.
아이폰의 브라우저는 화면 방향을 묶어 두지 못하므로 따로 본다. 고칠 곳은 `scripts/TouchControls.gd` 와 `scripts/OrientationGuard.gd` 이다.

### 번역을 그 말을 쓰는 사람에게 보이기
번역은 모두 AI 로 옮기고 있어서 그 말을 쓰는 사람이 읽어 보아야 어색한 곳을 찾을 수 있다. 번역이 다 들어오면 읽어 줄 사람을 구하거나 itch.io 페이지의 댓글로 고칠 곳을 받는다.

### 빌려 쓰는 소리를 새로 만들지
저격수가 조준하는 소리 하나를 보스의 공격 준비, 호출병의 호출, 감시 회랑의 빔, 다가오는 열차가 함께 쓴다. 자막은 나누어 두었지만 귀로만 들어서는 무엇이 오는지 알 수 없다.
들어 보고 새로 만들 것을 고른다. 빌려 쓰는 자리는 코드에서 `"enemy_sniper_charge"` 를 찾으면 나오고, 만드는 방법은 [`sfx_list.md`](sfx_list.md) 에 있다.

### 탈출 네 갈래의 음악을 나눌지
회수한 드라이브를 어떻게 처리했느냐에 따라 탈출하는 방의 분위기가 다른데 네 곳에 같은 곡이 흐른다. 나누려면 새 곡이 필요하다. 곡은 `scripts/Stage.gd` 의 `_apply_bgm_for_current_route` 가 고른다.

### 의뢰서를 문서로 보여 줄지
새 판이 시작될 때 의뢰서가 브리핑의 글 다섯 줄로 지나간다. 시설에서 찾는 문서들처럼 종이로 펼쳐 보일 수도 있다.
글은 `VeilDialogue.INTRO_CONTRACT`, 나오는 자리는 `scripts/Briefing.gd`, 종이 양식은 `scripts/ArcturusDocumentOverlay.gd` 에 있다.

### 서버 기록에 다른 게임으로 가는 실마리를 숨길지
서버 기록에 섞인 잡음 한 줄을 실마리로 삼아, 제작자의 다른 게임을 모아 둔 페이지로 이어지게 하자는 제안이 있었다.
누를 수 있는 줄로 할지, 알아본 사람만 찾아가는 글자로 할지 정하면 만들 수 있다. 고칠 곳은 `scripts/ArcturusDocumentOverlay.gd` 이다.

### 요원의 초상을 어디에 쓸지
그려 둔 요원의 얼굴(`assets/portraits/agent.webp`)이 어느 화면에도 나오지 않는다. 쓸 자리를 정하거나 파일을 지운다.

### 막 1에 있는 포탑을 남길지
막 1은 사람 경비만 나오고 포탑은 막 2부터라고 정했는데([`act_identity.md`](act_identity.md)), 감시탑과 지하철 셋째 방과 철거 구역에는 포탑이 있고 지하철 셋째 방에는 감지선도 있다. 규칙과 배치 가운데 어느 쪽을 고칠지 정한다.

## 다음에 만들 것

### 가까워진 VEIL 이 임무 밖의 말을 건네기
VEIL 은 방마다 그 방 이야기만 한다. 신뢰가 쌓인 뒤 조용한 구간에서 임무와 상관없는 말을 한 번쯤 건네면 둘 사이가 달라진 것이 드러난다.
말할 틈을 찾는 일은 `scripts/stage/StageVeilBeats.gd`, 대사는 `scripts/VeilDialogue.gd` 가 맡는다. 대사는 사용자의 검토가 필요하고 말투는 [`dialogue_voice.md`](dialogue_voice.md) 를 따른다.

### 실험 구역에만 있는 장치
대부분의 방은 그 방을 대표하는 장치나 규칙이 있는데 실험 구역은 여러 방에 나오는 천장 포탑만 쓴다. 자료는 `scripts/maps/MapsHazard.gd` 의 `_testing_grounds`,
장치를 세우는 곳은 `scripts/stage/StageGimmicks.gd` 이다. 무엇을 넣을지는 다른 게임의 보기를 모아 제안한 뒤 사용자가 정한다.

### 탈출하는 방의 지형을 서로 다르게 만들기
봉쇄 게이트, 정비 갱도, 무인 회랑은 규칙이 다른데도 모두 크기가 같은 가로 통로다. 셋 가운데 하나라도 내려가거나 꺾이는 길로 바꾸면 고른 처리가 지형에서도 느껴진다.
배치는 `scripts/maps/MapsEscape.gd` 에 있고, 발판을 옮기면 `scripts/gfx/rooms/` 의 배경도 함께 다시 그려야 한다.

### 짧은 방을 늘리기
지하 주차장, 외곽 순찰로, 붕괴 회랑을 뺀 탈출 방들은 방 하나로 끝난다. 한 판의 시간을 재 보고 모자라면 [`room_chain_expansion.md`](room_chain_expansion.md) 의 방법대로 방을 이어 붙인다.

### 방해 장치를 부순 보람
VEIL 의 표시를 끄는 방해 장치가 하는 일이 없어 보인다는 말을 듣고, 표시가 꺼지는 그늘에 자폭병을 숨겼다. 그래도 장치를 부순 순간에 돌아오는 것은 여느 적과 같다.
둘레의 적을 한꺼번에 표시해 주는 보상을 생각해 두었다. 새 배치를 해 본 뒤에 정하고, 고칠 곳은 `scripts/enemy/JammerBehavior.gd` 와 `scripts/VeilSight.gd` 이다.

### 엄폐물이 버티는 횟수
차량 엄폐 통로의 차는 세 발에서 다섯 발이면 부서져서, 다섯 갈래로 쏘는 요원은 자기 엄폐물을 한 번에 부순다. 버티는 횟수를 늘리거나 함께 닿은 탄을 한 발로 세는 방법이 있다.
고칠 곳은 `scripts/DestructibleCover.gd` 와 `scripts/maps/MapsGarage.gd`, 저지선은 `scripts/maps/MapsHazard.gd` 이다.

### 통제실 복도의 거짓 표시를 다회차에 옮기기
위장한 적과 딴청 피우는 경비가 늘 같은 자리에 있어 두 번째 판부터는 외워서 지나간다. 서버 복도는 완주한 횟수가 홀수일 때 다른 자리를 쓴다. 여기도 그렇게 한다.
`scripts/maps/MapsFacility.gd` 에 `deceits_alt` 와 `feigns_alt` 를 적기만 하면 `StageWaves._deceit_slots` 가 읽는다.

### 여러 번 하는 사람을 위한 판
완주한 사람에게만 조건을 조금 바꾼 판이나 요원의 다른 색을 열어 주자는 생각이다. 첫 판은 건드리지 않는다. 밑그림은 [`pacing_expansion.md`](pacing_expansion.md) 4절에 있고, 할지는 사용자가 정한다.

### 레벨이 오르는 속도와 실력 판정
방마다 적의 수와 경험치 자리가 바뀌었는데 `GameState.xp_to_next()` 와 `StageMetrics.gd` 의 `PERF_*` 는 예전 배치에 맞춘 값이다. 한 판을 해 본 기록으로 다시 맞춘다.

### 직접 쓰는 스킬을 하나 더 둘지
버튼을 눌러 쓰는 스킬이 폭발물 던지기 하나뿐이라는 의견을 받았다. 스킬 줄을 늘리는 일이라 사용자의 결정이 먼저다. 스킬은 `scripts/SkillTreeData.gd` 의 `LINES` 에 있다.

## 작은 손질

- 하던 판을 멈추고 연습장이나 검증 직행으로 들어가면 레벨과 체력이 바뀐다. 저장 파일은 그대로라 "이어하기"로 돌아올 수 있지만, 들어갈 때 상태를 담아 두었다가 되돌리는 편이 맞다(`scripts/settings/SettingsDebugTab.gd`, `scripts/state/RunStore.gd`).
- 디버그 탭의 결말 미리보기는 진행 데이터가 바뀌지 않는다고 안내하지만 본 결말은 도감에 남는다. 안내를 고칠지 등록을 막을지 정한다(`GameState.record_ending()`).
- 다회차에 SENTINEL 을 잡아도 VEIL 은 처음과 같은 말을 한다. 전에 본 듯하다는 한 줄을 넣는다(`scripts/boss/SentinelDirector.gd`, 대사는 사용자 검토).
- 상태 검사(`tools/InvariantSweep.gd`)가 늘 스크립트 오류 세 줄을 낸다. `tools/qa.py` 가 알고 넘기고 있지만 새 오류를 가릴 수 있으니 없앤다.
- 틀린 주석을 고친다. `scripts/BgmPlayer.gd` 머리말은 `boss` 곡을 쓰지 않는다고 적었고, `MapsHazard.gd` 와 `MapsGarage.gd` 는 막 4와 막 5로 옮긴 방을 막 2라고 적었다.
  `StageChallenge.gd` 와 `GameState.on_stage_clear()` 에는 도전 방에서 한 번 맞으면 끝난다는 옛 규칙이, `SceneRouter.gd` 에는 코어로 가는 복도가 연습장에서만 열린다는 옛 사정이 남아 있다.
  `MapData.gd` 와 `RouteData.gd` 는 맵이 25개라고, `EndingResolver.gd` 와 `DisposalChoiceOverlay.gd` 는 드라이브를 막 3에서 처리한다고 적었다.
- 쓰지 않는 코드를 지운다. `StageVeilBeats._arm_veil_mistake_at()` 은 부르는 곳이 없고 `RouteData` 의 `unique` 와 `stage_color` 는 읽는 곳이 없다. `GameState.aggression_score` 는 세고 저장하지만 게임의 규칙에는 쓰이지 않는다.

## 그만두기로 한 것

- 공격 속도만 올리는 스킬 줄은 만들지 않는다. 사격 강화 2단계가 그 일을 한다.
- 버튼을 누르고 있으면 적을 따라 휘는 탄은 만들지 않는다. 공중 활강 3단계의 유도와 폭발물 던지기가 이미 그 자리를 채운다.
- 맵에 놓인 회복을 더 줄이지 않는다. 회복 조각이 생기고 보상을 위험한 자리로 옮기면서 멀리서 안전하게 채우는 길이 줄었다.
- 무적 시간을 늘려 보스전을 길게 만들지 않는다. 기다리기만 하는 싸움이 되어, 무적을 없애고 피하느라 못 쏘는 시간으로 길이를 만들었다.
- 데이터 센터의 웨이브에 위장한 적을 넣지 않는다. 그 방이 묻는 것을 [`encounters.md`](encounters.md) 에서 따로 정했다.
- 통신 중계소를 막 2에 맞춰 손보지 않는다. 방이 막 4로 옮겨 갔고 전파 간섭이라는 장치가 생겼다.
- 한 단계 굵은 글꼴을 따로 들이지 않는다. `UiKit.font()` 가 지금 쓰는 글꼴로 굵기를 만든다.
