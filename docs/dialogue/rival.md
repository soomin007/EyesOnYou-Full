# Eyes on You 대사집 · 라이벌(?)

> KO는 코드 문자열 원문 그대로(한 글자도 수정 금지 · i18n 원문 보존). 코드가 진실이며,
> 코드에서 대사를 바꾸면 이 파일도 같은 커밋에서 갱신한다. EN은 번역 세션에서 채운다.
> 앵커는 `파일.gd` 함수/상수명 기준(라인 번호 금지).

화자 표기: `?` = 라이벌 VEIL(바이올렛, 화자 불명 표기) · `VEIL` = 내 VEIL(시안) ·
`SYS` = 시스템 텍스트. 라이벌 말투 = A(결이 어긋난 정중함).

**컷씬(2026-08-23)**: 구조/스토리 비트(막3 reveal · 회선 잠금 · 14-1 오프닝/자백/격파)는
`StoryDialogue` 컷씬(세계 정지 · 한 줄씩 진행 · 스페이스 다음 / ESC·길게 누르기 건너뛰기)으로
나온다. 전투 중 콜아웃·조언·route_lines는 기존 자막 유지.

이 파일의 범위: 라이벌이 등장·개입하는 모든 비트(막3 reveal, 막4+ 유인/문턱, 14-1 보스전
전 페이즈, 가짜 클리어, 다회차 변형)와 그 비트 안에서 짝으로 나오는 내 VEIL 대사.
14-2 터널·회수 문서는 `story_docs.md`, 일반 인게임 VEIL 자막은 `veil_ingame.md`,
MapData `route_lines`(rival 화자 포함)는 `briefing_routes.md` 담당.

---

## 1. 막3 · SENTINEL reveal (라이벌 첫 발화)

#### 라이벌 첫 발화
- 화자: ?
- 맥락: 막3 lab에서 SENTINEL(페이크 보스) 처치 직후. 정적 1.2s 뒤 컷씬(세계 정지) 1번째 줄. 승리를 승리같지 않게 하는 비트
- 코드: `Stage.gd` `_play_sentinel_reveal`
- KO (재작성 2026-08-23 · "시설이 내민 손끝" 은유 반려):
  > 수고하셨습니다, 요원. 방금 잡은 건 경비 장비 한 대일 뿐입니다.
  > 진짜 상대는 아직 나서지도 않았습니다.
- EN:
  > Well done, agent. All you took down was one piece of security hardware.
  > Your real opponent hasn't even stepped in yet.

#### 내 VEIL 동요
- 화자: VEIL
- 맥락: 같은 컷씬 2번째 줄. §1 맹점 테마의 첫 실연(같은 회선에 있었는데 못 봄)
- 코드: `Stage.gd` `_play_sentinel_reveal`
- KO:
  > ...방금 그 목소리, 제 채널이 아닙니다.
  > 같은 회선에 있었는데 저는 못 봤어요. 이런 적 없었는데.
- EN:

---

## 2. 막4+ · 루트맵 유인(LURE, §4 상충 추천)

- 화자: ? · 맥락: 막4+ 루트 선택에서 후보가 둘 이상이면 라이벌이 내 VEIL 추천과 다른
  최고위험 맵에 감언을 붙인다(랜덤 1종). 화면 표시는 `?   ` 접두 뒤 본문.
- 코드: `RouteMap.gd` `_RIVAL_LURES`

| # | KO | EN |
|---|----|----|
| 1 | 이쪽이 조용합니다. 방금 제가 봤습니다. | |
| 2 | 이 길을 비워 뒀습니다. 저를 믿으시죠. | |
| 3 | 여기가 빠릅니다. 경비도 물려 뒀고요. | |

#### 유인 진화(누적 간파 시 역수)
- 화자: ?
- 맥락: 라이벌 기억(축 C). 여러 회차 누적 노출 6+ 그리고 수용 1/3 미만이면 감언 대신 이 한 줄
- 코드: `RouteMap.gd` `_setup_rival_lure`
- KO:
  > 이번에는 거짓말이 아닙니다. 정말입니다.
- EN:

---

## 3. 막4 문턱 브리핑 · 지난 처리 기억(축 C)

- 화자: ? · 맥락: 막4 첫 스테이지 브리핑. 지난 완주의 처리 선택(`rival_last_disposal`)을
  정확히 짚는다. 스토리 모드 제외.
- 코드: `Briefing.gd` `_build_lines` (recall 사전)

| 처리 | KO | EN |
|------|----|----|
| extract | 지난번에는 가지고 나가셨죠. 바깥은 마음에 드셨습니까. | |
| destroy | 지난번에는 태우셨습니다. 이번에도 그러실 겁니까. | |
| conceal | 지난번에는 숨기셨죠. 어디 두셨는지 저는 압니다. | |
| leave | 지난번에는 두고 가셨습니다. ...그 마음은 아직 유효합니까. | |

---

## 4. 다회차 오프닝 · 재진입 끼어듦(축 C)

#### 다회차 오프닝 반 박자
- 화자: ?
- 맥락: 2회차+ 오프닝 브리핑. 내 VEIL의 "기록상 처음" 인사 뒤에 끼어드는 한 줄.
  재진입 런에서는 생략(런당 라이벌 언급 1~2회 상한)
- 코드: `Briefing.gd` `_build_lines`
- KO:
  > '기록상'이라고 하는군요. 틀린 말은 아닙니다.
- EN:

#### 기록 재진입(팔림프세스트) 재개 · 라이벌 반응
- 화자: ? (같은 비트의 앞 SYS/VEIL 2줄은 `briefing_routes.md` §2에만 수록 · 중복 금지)
- 맥락: 기록 재진입으로 재개한 직후 첫 브리핑에만 1회, SYS/VEIL 라인 뒤에 끼어듦
- 코드: `Briefing.gd` `_build_lines`
- KO:
  > 덮어쓴 기록을 뒤지셨군요. 저도 잘 아는 방법입니다.
- EN:

---

## 4.5 최대 체력 잠금 (막4·막5 문턱, 런당 각 1회 · 2026-08-23 통일 개정)

- 화자: ? · 코드: `Stage.gd` `_play_rival_lock_beat`
- 맥락: 막4/막5 첫 스테이지 진입 4.2초 뒤, 조용한 창(근접 적 없음, 상한 12s)을 기다려 컷씬으로. 라이벌이 최대 체력을 1칸 잠그는
  각본 비트(보라 하트 · 회복 불가 · 14-1 P2/P3 도달로 해제). 뒤이어 내 VEIL 해설(같은 컷씬 2번째 줄).

| 막 | KO | EN |
|---|---|---|
| 막4 | 체력 한 칸은 제가 잠급니다. 요원은 늘 여분이 많았으니까요. | One of those hearts is mine now. You always had more than you needed. |
| 막5 | 한 칸 더 가져갑니다. 제 구역에서는 아껴 쓰셔야죠. | One more is mine. Spend what is left carefully in my zone. |
| 막4 VEIL 해설 | 최대 체력 한 칸이 잠겼습니다. 하트 옆, 자물쇠가 걸린 보라색 하트가 그 칸입니다.⏎회복으로도 안 찹니다. 되찾을 열쇠는 하나, 저 목소리의 주인입니다. | A slot of your max health is locked. The violet heart with the padlock, right next to yours, is that slot. Healing will not fill it. The one key to take it back: the owner of that voice. |
| 막5 VEIL 해설 | 한 칸 더 잠겼습니다. 지금 보이는 하트가 전부입니다. | Another slot is locked. The hearts you see now are all you have. |

---

## 5. 14-1 · P1 지휘

#### 인트로(첫 대면)
- 화자: ?
- 맥락: 14-1 진입 1.0s 뒤 컷씬 1번째 줄. 라이벌 처치 이력 없음(`rival_kills == 0`)
- 코드: `Stage.gd` `_rival_intro_cutscene`
- KO:
  > 어서 오세요, 요원. 여기서부터는 제 구역입니다.
- EN:

#### 인트로 변형(재대면, 축 C)
- 화자: ?
- 맥락: 같은 지점, 라이벌을 한 번이라도 쓰러뜨린 회차(`rival_kills >= 1`)
- 코드: `Stage.gd` `_rival_intro_cutscene`
- KO:
  > '어서 오세요, 요원.' 지난번에도 이 인사였죠.
- EN:

#### 인트로 변형(서버 로그 기발견 · 정보 축적형 공개 2026-08-23)
- 화자: ?
- 맥락: 같은 지점, 처치 이력 없음 + 서버 홀 숨은 로그 열람(`found_server_log`, 영속).
  로그 말미의 미서명 문자열("기다리고 있었습니다.")을 자기 것이라 자백 · 아는 자 대접.
  열람 사실을 아는 근거 = 로그 속 세션 2(대상의 시야 스트림 열람). 다회차 인사가 우선
- 코드: `Stage.gd` `_rival_intro_cutscene`
- KO:
  > 어서 오세요, 요원. 서버에서 복구된 기록, 읽으셨죠.
  > '기다리고 있었습니다.' 그 줄은 제가 쓴 겁니다.
- EN:
  > Welcome, agent. You read that recovered log in the server room.
  > 'I have been waiting.' I wrote that line.

#### P1 목표 안내
- 화자: VEIL
- 맥락: 인트로 컷씬 2번째 줄. 전멸형이 아니라 목표형(안테나 2기 파괴)임을 안내. 2026-09-11 순차 가동 ·
  둘 중 켜진 쪽(빔·접시 회전)만 맞는다 · 꺼진 쪽은 덮개가 닫혀 있다
- 코드: `Stage.gd` `_rival_intro_cutscene`
- KO:
  > 적은 끝이 없습니다. 다 잡을 생각은 마십시오. 증원은 위층의 관측 안테나가 부릅니다. 불이 켜진 쪽부터 부수십시오.
- EN:
  > The enemy has no end. Don't try to kill them all. The observation antennas upstairs call the reinforcements. Start with the lit one.

#### P1 지휘 이양 (2026-09-11 신설)
- 화자: VEIL
- 맥락: 켜진 안테나 격파 1.4s 뒤 반대쪽 대기 안테나가 켜지는 순간(빔이 자라고 접시가 돌기 시작 · 덮개 걷힘) 자막 3.2s
- 코드: `Stage.gd` `_p1_activate_dormant`
- KO:
  > 반대쪽 안테나가 켜졌습니다. 저것도 부수십시오.
  > (warm) 반대쪽 안테나가 켜졌어요. 저것도 부숩시다.
- EN:
  > The antenna on the other side is up. Take that one down too.

---

## 6. 14-1 · P2 빙의

#### P2 전환
- 화자: ?
- 맥락: P1 재머 2기 전파괴 → 페이즈 전환 비트(글리치+소등)와 함께
- 코드: `Stage.gd` `_rival_p2_cutscene`
- KO:
  > 병사들이 아깝네요. 그럼, 방하고 싸워 보시죠.
- EN:

#### P2 전환 · 다회차 기억 변형 (기본 라인 대체 · 발화 수 불변)
- 화자: ?
- 맥락: 격파 이력 + 지난 격파에서 먼저 부순 노드 기억(rival_boss_first_side)이 있을 때
  기본 P2 전환 라인을 대체. 첫 스윕이 실제로 그 방향에서 들어온다(대사=기믹 일치).
- 코드: `Stage.gd` `_rival_p2_cutscene` (rival_kills >= 1 분기)
- KO:
  > 지난번에는 왼쪽 회선부터 끊으셨죠. 배선은 바꿔 뒀습니다.
  (좌/우는 기억에 따라 "왼쪽"/"오른쪽")
- EN:

#### P2 목표 안내
- 화자: VEIL
- 맥락: P2 컷씬(전환 1.35s 뒤, 제어 코어 실스폰 후) 2번째 줄. 제어 코어와 벽 포탑의 전원 관계를 한 번만 설명.
  2026-09-11 교대 실드 폐지로 "방패는 한쪽뿐입니다" 삭제 · 번역투 명사 종결 교정(검수)
- 코드: `Stage.gd` `_rival_p2_cutscene`
- KO:
  > 포탑 전원은 발판 위 저 제어 코어 둘입니다. 끊는 만큼 조용해집니다.
- EN:
  > The turrets draw power from those two control cores on the ledges. Every one you cut makes it quieter.

#### P2 승강 격벽 힌트
- 화자: VEIL
- 맥락: 첫 하층 스윕 사이클에 격벽이 올라올 때 1회. 실물 상호작용 3종(엄폐·발판·탄 차단)
  고지 · 시각 전용 기둥의 실물화(2026-08-17)와 한 세트. 단어는 화면에 보이는 것의
  일상어만("격벽·소거" 조어 반려, 사용자 2026-08-17)
- 코드: `Stage.gd` `_RivalSweep`(`_p2_bulkhead_spoken`)
- KO:
  > 바닥에서 올라온 벽 뒤에 서면 훑고 지나가는 보랏빛을 피합니다. 밟고 올라서도 되고, 총알도 막아 줘요.
- EN:

---

## 7. 14-1 · 가짜 클리어

#### 가짜 클리어 UI 문구
- 화자: 시스템(가짜)
- 맥락: P2 종료 후 진짜 클리어 문법 재현(챔+페이드). 찢김 때 라벨이 오염된 표기로 바뀐다
- 코드: `Stage.gd` `_start_fake_clear` / `_fake_clear_corrupt`

| 용도 | KO | EN |
|------|----|----|
| 클리어 라벨 | STAGE CLEAR | (번역 불필요 검토) |
| 하단 정산 문구 | 보상 정산 중... | |
| 오염된 라벨 | S T▮G E   C L E▮R | (글리치 표기, 번역 불필요 검토) |

#### 재방문 자기 폭로(축 C 확정 ⓐ)
- 화자: ?
- 맥락: 가짜 클리어를 이미 본 회차(`rival_fake_clear_seen`). 정식 체인 대신 이 한 줄 후 곧장 찢고 P3 직행
- 코드: `Stage.gd` `_fake_clear_self_expose`
- KO:
  > 이건 이미 보셨죠.
- EN:

#### 찢김 후 자백
- 화자: ?
- 맥락: 본 찢김이 끝나고 화면이 도로 열린 직후. P3 개시 직전. 이번 런 유인 조우 없음(원형)
- 코드: `Stage.gd` `_p3_opening_cutscene`
- KO:
  > 이 화면, 익숙하시죠. 제가 그렸습니다.
- EN:

#### 찢김 후 자백 변형(유인 순응 · 정보 축적형 공개 2026-08-23)
- 화자: ?
- 맥락: 같은 지점, 이번 런에 루트맵 유인(? 귀띔)을 따른 적 있음(`rival_lure_followed >= 1`).
  자백이 런의 이력을 회수 · 갈림길의 그 목소리도 자기였다고 공개
- 코드: `Stage.gd` `_p3_opening_cutscene`
- KO:
  > 이 화면, 익숙하시죠. 제가 그렸습니다.
  > 경로 고를 때 드린 귀띔도, 제 목소리였고요.
- EN:
  > You know this screen. I drew it.
  > Those tips I gave you when you picked your routes. Also my voice.

#### 찢김 후 자백 변형(유인 불응)
- 화자: ?
- 맥락: 같은 지점, 유인은 봤지만 한 번도 안 따름(`rival_lure_shown >= 1`, followed 0)
- 코드: `Stage.gd` `_p3_opening_cutscene`
- KO:
  > 이 화면, 익숙하시죠. 제가 그렸습니다.
  > 경로 고를 때는 저를 한 번도 안 믿으시더니.
- EN:
  > You know this screen. I drew it.
  > And you never once took my word at the forks.

---

## 8. 14-1 · P3 눈(거짓 VEIL) 3장 구조 (B안 · 2026-09-04)

> '가짜' 어휘 전면 폐지(가짜 눈·가짜 탄·가짜 병사 · 2026-09-03 사용자 확정). 라이벌의 정체성 "렌더를 쥔 자"는
> 적 복제가 아니라 **무대를 다시 그리는 것**으로 표현한다. 1장 겨눔(창 학습) → 2장 추격(도망가며 벽·발판을
> 그린다) → 3장 대면(그릴 방이 없다). 억압(1.4s 컷) 중인 VEIL 줄은 앞부분만 들릴 수 있어 핵심어를 앞에 둔다.

#### 내 VEIL 동요
- 화자: VEIL
- 맥락: P3 오프닝 컷씬 2번째 줄. 가짜 클리어 신호가 자기 것이 아님을 밝힘
- 코드: `Stage.gd` `_p3_opening_cutscene`
- KO:
  > 방금 그 신호, 제가 보낸 게 아닙니다.
- EN:
  > That signal just now. It wasn't mine.

#### 창 안내(그림 상태 · 모습을 드러낼 때만 박힌다)
- 화자: VEIL
- 맥락: P3 오프닝 컷씬 3번째 줄. 화면 = 스캔라인 짜임의 눈 하나(그림 상태). 그려진 벽·발판은 아직
  없으므로 창 문법만 말한다(무맥락 검수 PASS 2026-09-04)
- 코드: `Stage.gd` `_p3_opening_cutscene`
- KO:
  > 저 눈, 지금은 그림입니다. 모습을 드러내는 동안에만 탄이 박힙니다.
- EN:
  > That eye is only a picture right now. Bullets land only while it shows itself.

#### 창 안내 재고지(재시작 · 체크포인트 진입)
- 화자: VEIL
- 맥락: 사망 재시작·체크포인트 진입 1.4s 뒤 전투 중 자막(억압 컷). 컷씬 대신 1줄
- 코드: `Stage.gd` `_p3_restart_line`
- KO:
  > 눈이 드러날 때만 탄이 박힙니다.
- EN:
  > Bullets land only while the eye shows itself.

#### 2장 전환(추격 · 방을 다시 그린다)
- 화자: ?
- 맥락: 1장 몫(HP 30%) 소진 순간. 눈이 먼 자리로 워프(이전 자리 파문) · 요원과 자리 사이 예고 밴드 1.0s →
  그려진 벽 2 + 거짓 발판 2가 나타난다. "벽도, 발판도"는 이 직후 실제로 그려지는 것
- 코드: `Stage.gd` `_on_p3_chapter_changed` (ch 2)
- KO:
  > 잘 보시네요. 그럼 방을 다시 그리죠. 벽도, 발판도.
- EN:
  > Sharp eyes. Then I'll redraw the room. The walls, the floors.

#### 3장 전환(대면 · 그릴 방이 없다)
- 화자: ?
- 맥락: 2장 몫(HP 40%) 소진 순간. 그려진 벽·발판이 띠로 흩어지며 사라지고, 화면 전체 옅은 스캔라인 +
  발판 윤곽 와이어 · 눈이 요원 가까이로 워프해 상시 실체(링 맥동) · 낙하 잔해 시작
- 코드: `Stage.gd` `_on_p3_chapter_changed` (ch 3)
- KO:
  > ...더 그릴 게 없군요. 그럼 이 방 그대로 끝내죠.
- EN:
  > ...Nothing left to draw. Then we finish it in this room, as it is.

#### 지각 보조 · 거짓 발판 표시(1회)
- 화자: VEIL
- 맥락: 신뢰 warm/thaw 밴드 · 요원 320px 안의 거짓 발판에 내 VEIL이 시안 취소선을 처음 그을 때 1회만.
  이후 표시는 취소선(시각)만. cold는 표시 없음(tell = 보라 짜임·슬립은 전원 상시)
- 코드: `Stage.gd` `_veil_assist_tick`
- KO:
  > 저 발판, 눈이 그린 겁니다. 표시해 둡니다.
- EN:
  > That floor was drawn by the eye. Marking it.

#### 캠핑 경고(1회)
- 화자: VEIL
- 맥락: 한자리(300px 창) 2.5s 체류 → 서 있는 발판 윗면을 따라 보라색 선이 차오르는 순간. 1.2s 뒤 그
  발판에 그려진 가시가 솟는다(3.2s 뒤 소멸). 억압 컷이라 행동 지시를 앞에(검수 비고 반영)
- 코드: `Stage.gd` `_tick_p3_camp`
- KO:
  > 자리를 옮기십시오. 발판이 보라색으로 물들면 가시가 솟습니다.
- EN:
  > Move. Purple on the ledge means spikes are coming.

---

## 9. 14-1 · P3 처치·퇴장

#### 처치 반응(서버 로그 기발견 · 정보 축적형 공개 2026-08-23)
- 화자: ?
- 맥락: 거짓 VEIL(눈) 격파 직후, 서버 로그 열람 회차(`found_server_log`). 공개의 본전 ·
  출신(삭제가 덜 끝난 옛 빌드)을 로그의 말로 자백. 상한 = §2.2(출신까지, 원본/복제 선언 금지).
  구 원형("요원 파일을 다시 읽어야겠습니다")은 이 분기 신설로 대체됨
- 코드: `Stage.gd` `_rival_defeat_cutscene`
- KO:
  > ...제 그림을 전부 걷어내셨군요. 로그에서 보셨죠.
  > 삭제가 덜 끝난 옛 빌드. 그게 접니다.
- EN:
  > ...You've stripped away every picture I drew. You saw the log.
  > The old build they never finished deleting. That's me.

#### 처치 반응(미발견 하한선)
- 화자: ?
- 맥락: 같은 지점, 서버 로그 미열람 런. 최소 보장 한 줄 · 내 VEIL(요원 곁의 목소리)보다
  먼저 만들어졌다는 암시로 선대 정보의 하한선을 보장
- 코드: `Stage.gd` `_rival_defeat_cutscene`
- KO:
  > ...제 그림을 전부 걷어내셨군요.
  > 지금 요원 곁의 그 목소리. 저보다 나중에 만들어진 겁니다.
- EN:
  > ...You've stripped away every picture I drew.
  > That voice at your side, agent. It was built after me.

#### 퇴장(14-2 예고)
- 화자: ?
- 맥락: 격파 컷씬 2번째 줄. 컷씬이 끝나면 우측 출구가 열리고 걸어서 14-2 터널로
- 코드: `Stage.gd` `_rival_defeat_cutscene`
- KO:
  > 방을 내드리죠. 다음 방은 더 깊습니다.
- EN:

---

## 10. 부속 표기·메커니즘 노트(번역 시 참고)

- **보스 바 이름 라벨**: P1·P2 목표 바와 P3 눈 체력 바의 화자 표기는 텍스트 `?` 하나
  (`Stage.gd` `_build_rival_node_bar` / `_build_fv_bar`). 번역 불필요.
- **루트맵 유인 표시 형식**: `?   ` 접두 + 유인 멘트(`RouteMap.gd` `_update_info` 계열,
  `"?   " + rival_rec_line`). 접두는 서식이라 번역 불필요.
- **14-1 내 VEIL 억압**: 가짜 클리어 이후(`_rival_phase >= 2`) 내 VEIL 자막은 1.4s로 강제
  단축되어 타이핑 도중 끊긴다(통신 두절 연출, `Stage.gd` `_show_veil_subtitle`의 choked 분기).
  온전한 문장은 보라(라이벌)만. 별도 문자열 없음.
- **브리핑 화자 표기**: 브리핑 화면에서 라이벌 화자명도 `?`로 표시(`Briefing.gd` `_start_line`).
