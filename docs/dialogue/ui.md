# Eyes on You 대사집 · UI·시스템

> KO는 코드 문자열 원문 그대로(한 글자도 수정 금지 · i18n 원문 보존). 코드가 진실이며,
> 코드에서 대사를 바꾸면 이 파일도 같은 커밋에서 갱신한다. EN 은 VEIL 이 말하는 절(5절, 6.1b)과
> 막 이름(9.3)만 채웠고, 나머지는 `locale/en.po` 를 채울 때 넣는다.
> 앵커는 `파일.gd` 함수/상수명 기준(라인 번호 금지).
>
> 범위: 타이틀·설정·일시정지·사망·레벨업·스킬·도감·튜토리얼·HUD·도전방·배경 라벨·
> 모바일 안내·효과음 자막. 인게임 VEIL 자막은 `veil_ingame.md`, 라이벌은 `rival.md`,
> 브리핑·루트는 `briefing_routes.md`, 엔딩·처리 선택은 `endings.md`, 문서·터널은 `story_docs.md`.
> 디버그 전용 문구(연습장·디버그 탭·디버그 토스트)는 번역 대상이 아니라 제외(INDEX 참조).

---

## 1. 타이틀 화면

### 1.1 메뉴 버튼 · 힌트 (`Title.gd` `_set_state` / `_refresh_hint`)

| 조건/키 | KO | EN |
|---|---|---|
| STATE_MAIN 버튼 | 게임 시작 | |
| STATE_MAIN 버튼(run.cfg 있을 때) | 이어하기 | |
| STATE_MAIN 버튼(완주 1회+스냅샷) | 기록 재진입 | |
| STATE_MAIN 버튼 | 설정 | |
| STATE_MAIN 버튼 | 업데이트 내역 | |
| STATE_MAIN 버튼 | 피드백 보내기 | |
| STATE_MAIN 버튼(웹 제외) | 게임 종료 | |
| STATE_MAIN 하단 힌트(키보드) | [ ↑↓ 이동   Enter 선택 ] | |
| STATE_MAIN 하단 힌트(패드) | [ ↑↓ D-Pad   A 선택 ] | |
| STATE_MODE 질문 | 어느 모드로 시작할까요? | |
| STATE_MODE 버튼 | 일반 모드 / 스토리 모드 / 뒤로 | |
| STATE_TUTOR 질문 | 튜토리얼부터 진행할까요? | |
| STATE_TUTOR 버튼 | 튜토리얼부터 / 바로 시작 / 뒤로 | |
| 패치 패널 헤더(`_fill_patch_panel`) | 최근 업데이트 · %s | |
| F11 안내(`_build_f11_hint`, 데스크톱·비전체화면) | [ F11  전체화면 ] | |

### 1.2 모드 설명 패널 (`Title.gd` `_on_mode_focused`)

#### 일반 모드
- 화자: 시스템
- 맥락: 모드 선택에서 "일반 모드" 포커스 시 우측 패널
- 코드: `Title.gd` `_on_mode_focused` "normal"
- KO:
  > 일반 모드
  >
  > 전투와 회피가 중심.
  >
  > · HP 3
  > · 7 스테이지
  > · 보스 3페이즈
  > · 드론·저격수 등 모든 적
- EN:

#### 스토리 모드
- 코드: `Title.gd` `_on_mode_focused` "story"
- KO:
  > 스토리 모드
  >
  > 쉽게 따라오는 흐름.
  >
  > · HP 무제한
  > · 5 스테이지
  > · 보스 단순화
  > · 드론 없음
- EN:

#### 뒤로
- 코드: `Title.gd` `_on_mode_focused` "back"
- KO:
  > 뒤로
  >
  > 메인 메뉴로 돌아가요.
- EN:

### 1.3 새 게임 덮어쓰기 경고 (`Title.gd` `_set_state` STATE_NEWGAME_CONFIRM)

| 요소 | KO | EN |
|---|---|---|
| 경고문 | 진행 중인 게임이 있어요. 새로 시작하면 그 진행이 사라져요. | |
| 버튼 | 새로 시작 / 취소 | |

### 1.4 이스터에그 토스트 (`Title.gd` `_show_skin_unlock_toast`)

| 맥락 | KO | EN |
|---|---|---|
| 코나미 코드 성공 시 | 숨은 색 잠금 해제: VEIL 프로토콜 (다음 플레이부터 적용) | |

---

## 2. 업데이트 내역 · 로딩 팁 (`GameInfo.gd`)

### 2.1 패치 노트 (`GameInfo.gd` `PATCH_NOTES`)

타이틀 우측 패널 + "업데이트 내역" 화면에 그대로 노출된다. 날짜·제목·항목 전문.

> 미러 공백: 2026-08-16~08-20 · 08-23~08-25 · 08-29~08-30 항목은 수집 이후 추가돼 이 파일에
> 미수록(원문 = GameInfo.gd). 백필은 번역 세션 전에 1회로.

#### 2026-09-11 · 마지막 보스전 · 한자리에 버티기 어려워졌습니다
- KO:
  > 첫 단계에서는 켜진 관측 안테나가 자기 발밑 발판에 전기를 흘립니다. 발판 윗면에 보랏빛이 차오르면 곧 전기가 퍼지니, 그 발판에서 내려오십시오.
  > 두 번째 단계에서는 벽의 포탑이 제어 코어 옆 발판으로 포탄을 쏩니다. 떨어질 자리에 보라색 타원이 먼저 뜨고, 터진 자리에는 불이 잠깐 남습니다. 불이 발판을 다 덮지는 못하니 옆으로 한 걸음 옮기면 됩니다.
  > 보랏빛 벽이 요원이 선 높이를 훑고 지나갑니다. 지나간 자리에도 잠깐 남고, 곧 같은 높이를 한 번 더 지납니다. 옆으로 피하는 대신 높이를 바꾸십시오.
  > 마지막 단계에서 눈 앞에 보라색 벽이 서면, 그 벽을 쏴서 찢어야 눈을 맞힐 수 있습니다. 눈이 드러난 동안 보라색 빔이 두 번 날아옵니다. 눈은 발판 하나를 지우기도 하니 발밑을 보십시오. 밟으면 찢어지는 가짜 발판은 뺐습니다.
- EN:

#### 2026-09-11 · 3막 보스전을 다시 짰습니다
- KO:
  > 보스가 김을 뿜는 동안 총알이 튕기지 않도록 바꿨습니다. 대신 이제 김 자체가 공격입니다. 몸체가 주황으로 달아오르면 곧 그 밑으로 김 기둥이 뻗고 양옆으로 김이 퍼지니, 밑과 양옆에서 비키십시오. 그동안에도 총알은 박힙니다.
  > 폭탄은 둘씩 떨어지고, 떨어진 자리에 불이 잠깐 남습니다. 붉은 선을 따라 지나가는 돌진은 벽에서 한 번 되돌아오며 요원이 선 높이를 다시 겨누고, 지나간 자리에는 김이 남습니다. 높이를 바꾸는 쪽이 답입니다.
  > 자폭은 거리가 아니라 높이로 피합니다. 바닥 쪽에 붉은 띠가 뜨면 그 위로 올라가십시오. 띠 안에 있으면 어디에 서 있든 크게 다칩니다. 터진 뒤에는 천장에서 잔해가 떨어지니 주황 표시가 뜬 발판에서 비키십시오.
  > 첫 자폭은 위장입니다. 보스가 다시 떠오르면 요원 발밑에 붉은 표시가 생기고 곧 그 자리로 내리꽂힙니다. 비킨 뒤 보스가 잠깐 멈춰 있습니다. 그때 쏘십시오.
  > 위장 자폭 뒤에 쓰러지면 위장 자폭 직후부터 다시 시작합니다. 실패 화면에 다시 시작하는 지점이 표시됩니다.
- EN:

#### 2026-09-11 · 마지막 보스전 첫 두 단계를 손봤습니다
- KO:
  > 첫 단계의 관측 안테나 둘은 이제 한 기씩 켜집니다. 보라색 빔이 뻗는 쪽을 부수면 잠깐 뒤 반대쪽이 켜집니다. 꺼진 쪽은 어두운 채로 서 있고, 총알은 그냥 지나갑니다.
  > 켜진 안테나와 제어 코어는 언제 쏴도 총알이 박힙니다. 피해가 쌓이면 잠깐 총알이 튕기던 구간은 없앴습니다. 대신 그 앞에 서 있는 동안 전기와 포탄이 날아옵니다.
  > 두 번째 단계는 덜 복잡하게 했습니다. 제어 코어의 한쪽만 막던 방패, 부순 자리에 코어가 다시 붙던 것, 코어 옆에 서면 표시가 꺼지고 시야가 흐려지던 것, 코어와 같은 높이에서 쏘던 포탑 둘을 전부 뺐습니다. 코어에 닿아도 이제 다치지 않습니다.
  > 실패 화면에서 ESC로 처음 화면에 나왔을 때 메뉴가 눌리지 않던 문제를 고쳤습니다.
- EN:

#### 2026-09-04 · 마지막 보스전 3단계를 새로 짰습니다
- KO:
  > 눈과 싸우는 마지막 단계를 세 부분으로 다시 짰습니다. 처음엔 눈이 모습을 드러내는 순간에만 탄이 박히는 리듬을 익히고, 다음엔 도망가는 눈을 쫓아가며 눈이 새로 그려 넣은 벽과 발판을 헤치고, 마지막엔 배경이 벗겨진 방에서 정면으로 맞붙습니다.
  > 가짜 눈, 가짜 병사, 가짜 총알은 전부 뺐습니다. 어느 쪽이 진짜인지 고르는 대신, 눈이 그려 넣은 것을 읽고 길을 찾는 쪽으로 바꿨습니다. 보라색 벽은 두 발 쏘면 찢어지고, 보라색 줄이 비치는 발판은 밟으면 찢어져 요원이 그 아래로 떨어집니다. 떨어져도 다치지는 않습니다.
  > 한자리에 오래 서 있으면 그 발판 가장자리가 보라색으로 물든 뒤 가시가 솟습니다. 전에는 눈이 있는 쪽에서 유도탄이 날아왔는데, 그것이 눈의 위치를 알려 주는 셈이어서 가시로 바꿨습니다.
  > 보스전에서 쓰러지면 처음부터가 아니라 도달했던 단계부터 다시 시작합니다. 마지막 보스전과 3막 보스전 둘 다 그렇습니다. 실패 화면에 몇 단계부터 다시 시작하는지 적힙니다.
- EN:

#### 2026-09-03 · 쓰러지는 장면과 보스전 손질
- KO:
  > 요원이 쓰러지면 화면이 점점 느려지다가 완전히 멈추고, 멈춘 장면 위로 실패 화면이 겹쳐 뜹니다. 마지막 순간이 그대로 남아요. 아무 키나 누르면 바로 넘어갑니다.
  > 마지막 보스전 첫 단계의 증원을 짧은 시간에 연달아 잡으면 경험치가 덜 나옵니다. 잠깐 간격을 두면 원래대로 돌아옵니다. 위층 안테나를 부수는 쪽이 이득이에요.
  > 마지막 보스전 두 번째 단계의 포탑 전선을 바닥과 벽을 따라 지나가게 옮겼습니다. 전에는 전선이 포탑 총알이 날아오는 길과 겹쳐서, 총알에 맞고도 전선에 닿아 다친 걸로 오해하기 쉬웠어요. 전선은 원래 닿아도 아무 일 없습니다.
  > 문서를 읽을 때 지금 써지는 줄이 화면 아래쪽에 오게 내렸습니다. 아직 안 쓰인 빈 자리가 미리 보이던 게 줄어듭니다.
  > 대사 장면의 대화창 안쪽 여백을 넓혀 글씨가 테두리에 붙어 보이던 것을 손봤습니다.
- EN:

#### 2026-08-22 · SENTINEL 재공사
- KO:
  > 막3 보스전이 다시 만들어졌어요. 등장은 소등과 격납 개방으로, 중반부터는 지나온 시설 설비(증기·방전)가 보스의 무기로 전장에 들어옵니다.
  > SENTINEL이 더 오래 버팁니다. 죽고 재도전할 땐 인트로가 반복되지 않아요.
  > 차량 엄폐 통로의 야적 마당에 육교 위 저격수와 키 큰 컨테이너가 생겼습니다. 위에서 내려오는 총알은 낮은 차로는 못 막고, 키 큰 컨테이너 뒤는 안전합니다.
- EN:

#### 2026-08-22 · 네 구역 확장 · 펌프장 재공사
- KO:
  > 응축기·함정 통로·화물 리프트·차량 엄폐가 방 여러 개짜리 구간으로 커졌어요. 방마다 배경과 리듬이 다릅니다.
  > 펌프장의 저격이 진짜 상부 파이프 통로 위로 올라갔어요. 바로 밑은 안 보이는 사각이고, 올라가서 정면으로 끊을 수도 있습니다.
  > 응축기 끝엔 배수 밸브, 함정 통로 끝엔 포탑열 안의 동력 레버가 기다립니다.
  > 차량 야적 마당은 포탑이 양쪽에서 훑어요. 엄폐가 등 뒤부터 깎이니 머물수록 설 곳이 사라집니다.
- EN:

#### 2026-08-21 · 파훼와 모순 정리
- KO:
  > 관통탄이 방패에 막히면 거기서 끝나요. 막혔는데 뒤의 적이 죽는 일은 없습니다.
  > 폭발물은 방패병에게 더 아프게 박혀요. 어느 막에서든 두 방이면 잡힙니다.
  > 가시 판정이 보이는 가시와 일치해요. 끝을 스치듯 넘는 점프는 이제 안전합니다.
  > 정비 차량은 내 총알에도 부서져요. 엄폐를 아끼는 것도 판단입니다.
  > 마지막 보스전, 한 발판 위 좌우 왕복 버티기가 막혔어요. 진짜 눈이 서는 자리도 거리로는 못 가려냅니다.
  > 붕괴 갱도의 추격 벽이 가시가 아니라 무너져 쌓이는 잔해로 보여요. 통제실 검증 구역엔 엄폐 발판이 생겼어요.
  > 응축기 구역에서 떨어지는 게 끓는 냉각수라는 걸 이제 제대로 말해줘요.
- EN:

#### 2026-08-21 · 긴장 1차 · 조준과 회피
- KO:
  > 저격수가 재조준을 해요. 한 번 피했다고 끝나지 않으니, 조준 빛줄기 안에 오래 머물지 마세요.
  > 펌프장·감시탑·변전소의 경비 배치가 촘촘해졌어요. 여러 방향에서 동시에 조여옵니다.
  > 대시 무적이 대시 앞부분으로 줄었어요. 뒤끝은 취약합니다. '대시 무적' 스킬의 추가 무적도 짧아졌어요.
  > 신뢰 게이지가 첫 추천 하나에 꽉 차 보이던 문제를 고쳤어요. 이제 근거가 쌓인 만큼만 차오릅니다.
- EN:

#### 2026-08-21 · 말투 정리 · 정찰 재정의
- KO:
  > VEIL의 기본 말투가 담백한 보고체로 바뀌었어요. 신뢰가 깊이 쌓인 뒤에만 부드러운 말투가 돌아옵니다.
  > 정찰 보상이 바뀌었어요. 이제 다음 구간의 숨은 레버·잠긴 칸·보급품 위치가 청색 표식으로 보입니다.
  > 자폭병이 제 몫을 해요. 더 빨리 따라붙고, 폭발이 눈에 띄게 넓어졌어요. 멀리서 한 발에 끊는 게 답이에요.
  > 무너지는 소리를 낮고 무겁게 바꿔 내 폭탄 소리와 구분되게 했어요.
  > 마지막 보스전, 한 자리에서 제자리 점프로 버티는 것도 이제 조준이 따라와요.
  > 배수 펌프장의 진입 안내가 알아듣기 쉬워졌어요.
  > VEIL의 표시가 더 또렷해졌어요. 표시가 찍히는 순간 퍼지는 링, 공격이 임박한 적의 이중 링을 보세요.
- EN:

#### 2026-08-15 · 보스전의 무게, 기록의 값
- KO:
  > 쓰러지면 이제 '현장 기록 덮어쓰기'를 1회 쓰고 그 자리에서 다시 시작해요. 막마다 3회까지. 다 쓴 뒤에 또 쓰러지면 그 막의 처음(잔존 구간)으로 돌아가요. 레벨과 스킬은 그대로예요.
  > 후반부에는 그 회선을 노리는 존재가 있어요. 잃은 만큼 되찾을 수도 있고요.
  > 한 번도 쓰러지지 않고 구역을 통과하면 '단일 기록' 보너스가 붙어요.
  > 막5 보스전에서 쓰러지면 처음부터 다시 시작해요. 단계 이어하기는 없어요. 그 방은 한 호흡에 넘는 곳이에요.
- EN:

주: '기록 덮어쓰기' 시스템은 2026-08-23 "체력 하나로" 개정으로 폐지(사망 = 막 첫 구역
재시작 · 라이벌 강탈은 최대 체력 잠금으로 이식). 과거 노트 원문은 보존.

#### 2026-08-13 · 기록 재진입과 갈라지는 탈출로
- KO:
  > 한 번 완주하면 타이틀에 '기록 재진입'이 열려요. 막 경계의 기록을 골라 그 지점부터 다시 시작할 수 있어요. 어디서 다시 시작하느냐에 따라 바꿀 수 있는 결말의 갈래가 달라요.
  > 마지막 탈출로가 처리 선택에 따라 네 갈래로 갈라져요. 반출은 뚫고, 파기는 달리고, 은닉은 숨고, 잔류는... 직접 보세요.
  > 오프닝 앞에 의뢰 문서가 추가됐어요. 일곱 번째 조항을 잘 읽어 두세요.
  > 막5 보스가 총으로 안 맞던 문제를 고쳤어요. 잠복 중엔 몸이 성긴 그림으로 보이고, 실체가 될 때 링이 퍼져요. 그때 쏘세요.
  > 가짜 클리어 연출이 더 천천히 찢어지고, VEIL의 안내와 대사 전반의 말투를 자연스럽게 다듬었어요.
  > F11로 언제든 전체화면을 켜고 끌 수 있어요. 데스크톱에선 자동 전체화면 대신 이 키를 쓰세요.
  > 그리고... 저쪽은 이제 회차를 기억해요. 두 번째로 마주치면, 인사가 달라질 거예요.
- EN:

#### 2026-08-12 · 막5 보스전 1차와 다듬기
- KO:
  > 막5 핵심 회수가 라이벌과의 보스전(1차)으로 바뀌었어요. 물든 군대를 버틴 뒤, 방 자체와 싸우세요. 쓰러져도 진행한 단계부터 다시 시작해요.
  > 반응로 방어전: 이제 적이 반경에 있기만 해도 코어가 깎이지 않아요. 적이 예고 게이지를 채워 직접 때릴 때만 깎여요. 때리기 전에 요격하거나 밀어내세요.
  > 숨겨진 색(황금 보상)을 얻은 뒤에는 설정의 그래픽/사운드 탭에서 입을지 정할 수 있어요.
  > 엔딩과 에필로그의 말투를 다듬고, 마지막 탈출로에 어긋난 추천 문구가 붙던 것을 고쳤어요.
  > 정예 개체는 이제 몸에도 보라색 표식이 둘러져요. 일시정지 중에는 배경음악이 살짝 잦아들어요.
- EN:

주: "쓰러져도 진행한 단계부터 다시 시작해요"는 당시 동작 기록. 2026-08-15 사망 P1 리셋으로
바뀌었고 08-15 패치 노트가 이를 알린다(과거 노트 원문은 보존).

#### 2026-08-11 · 농성 맵·적 지능·성장 조정
- KO:
  > 저지선·반응로 방어전의 적들이 이제 진짜로 밀려와요. 증원은 경고 표시와 함께 들어와요.
  > 드론이 머리 위 한 점에 뭉치지 않고 옆에서 각을 노려요. 엘리트는 더 튼튼해요.
  > 황금 개체가 더 눈에 띄게 빛나고, 특별한 개체를 만나면 VEIL이 한마디 해요.
  > 성장 속도를 늦추고, 만렙 이후엔 회복 보상을 줘요. 점수가 화면 오른쪽 위에 보여요.
  > P 키로도 일시정지할 수 있어요. 전체화면 중 ESC가 불편하던 문제를 함께 손봤어요.
- EN:

#### 2026-07-06 · 후반 구간 새 위협
- KO:
  > 후반 구간에 VEIL 시야를 교란하는 장치가 나와요. 그 범위 안에선 표식이 사라지고 화면이 어두워져요. 부수면 시야가 돌아와요.
  > 다른 적으로 위장한 적도 등장해요. 가까이서 붉게 지직거리면 정체를 의심하세요.
- EN:

#### 2026-07-04 · 새 기믹 맵과 숨은 재미
- KO:
  > 새 기믹 맵(감시 회랑·저지선)을 추가했어요.
  > 곳곳에 숨은 요소 몇 가지를 넣었어요. 유심히 살펴보세요.
- EN:

#### 2026-07-02 · 맵 리뉴얼과 모바일 지원
- KO:
  > 실내 맵 배경을 새로 그려 구역마다 분위기를 다르게 했어요.
  > 모바일(터치) 플레이를 지원하고, 새 기믹 맵(붕괴 갱도·차량 엄폐·반응로 제어실 등)을 추가했어요.
- EN:

#### 2026-06-25 · 키 설정 안내
- KO:
  > 키 설정 안내 보강. 화면에 안 보이는 기본 보조 키(점프 Z·↑, 사격 좌클릭 등)도 함께 작동해요.
- EN:

#### 2026-06-24 · 조작 개편
- KO:
  > 키보드 조작 정리: 이동 WASD/화살표, 점프 W·Space·Z·↑, 사격 J/X, 대시 K/C, 스킬 L/V
  > 키는 설정 > 키 설정에서 자유롭게 바꿀 수 있어요
  > 점프 손맛 개선: 가장자리에서도 점프가 정확히 나가고, 착지 직전 입력도 먹혀요
  > 외벽 옥상·감시탑 등반 난이도 완화: 더블점프로 여유있게 오르도록 발판 재배치
- EN:

### 2.2 로딩 팁 (`GameInfo.gd` `TIPS`) · 맵 진입 브리핑 로테이션

| # | KO | EN |
|---|---|---|
| 1 | 점프는 W·Space·Z·↑ 무엇이든. 더블점프로 한 번 더 뛰어 높은 곳까지 닿아요. | |
| 2 | 조작 키가 불편하면 설정 > 키 설정에서 바꿀 수 있어요. | |
| 3 | 모든 적과 싸울 필요는 없어요. 길만 열면 지나가도 됩니다. | |
| 4 | 방패병은 정면 총알이 막혀요. 폭발물(L · 마우스 우클릭)로 처치하세요. | |
| 5 | 저격수 둥지는 못 잡아도 괜찮아요. 조준선만 피해 지나가면 돼요. | |
| 6 | 레벨업 카드의 ★는 지금 이 맵에 유리한 추천이에요. | |
| 7 | 대시(K · C)로 적의 공격을 빠르게 피할 수 있어요. | |
| 8 | 엔딩은 하나가 아니에요. 다른 길을 택해 다시 플레이해보세요. | |
| 9 | 드론은 공중을 떠다녀요. 활강·점프로 높이를 맞춰 노리세요. | |
| 10 | 맵 선택의 권장 스킬 칩을 보면 어떤 적이 나올지 가늠할 수 있어요. | |
| 11 | 활강(글라이드)은 낙하 중 점프 키를 누르고 있는 동안만 유지돼요. 놓으면 바로 빠르게 내려와요. | |

---

## 3. 설정 (`Settings.gd`, 탭 내용은 `scripts/settings/`)

### 3.1 공통 프레임

| 요소 | KO | EN |
|---|---|---|
| 창 제목(`_ready`) | 설정 | |
| 탭 전환 안내 | 탭 전환: Q / E   (패드: LB / RB) | |
| 하단 버튼 | 기본값으로 / 닫기 | |

### 3.2 조작법 탭 (`SettingsKeybindTab.gd` `_init` / `ACTIONS` / `_event_label`)

| 요소 | KO | EN |
|---|---|---|
| 탭 이름 | 조작법 | |
| 액션명 | 이동 (왼쪽) / 이동 (오른쪽) / 점프 / 사격 / 대시 / 액티브 스킬 (폭발물 등) / 일시정지 / 메뉴 | |
| 안내문 | 슬롯을 클릭한 뒤 새 키나 마우스 버튼을 누르면 변경됩니다. 액션당 슬롯은 2개까지 보여요. 화면에 없는 기본 보조 키(점프 Z·↑, 사격 좌클릭, 대시 Shift, 스킬 우클릭)도 함께 작동하고, '기본값으로'를 누르면 모두 초기화됩니다. | |
| 패드 안내 | Xbox 컨트롤러:  좌스틱/D-Pad 이동 · A 점프 · X 사격(또는 RT) · B 대시(또는 RB) · Y 스킬 · START 메뉴 | |
| 캡처 중 버튼(`_on_key_button_pressed`) | 새 키를 누르세요... | |
| 마우스 라벨(`_event_label`) | 마우스 왼쪽 / 마우스 오른쪽 / 마우스 가운데 / 마우스 X1 / 마우스 X2 / 마우스 버튼 %d | |
| 패드 라벨(`_event_label`) | 패드 A / 패드 B / 패드 X / 패드 Y / 패드 LB / 패드 RB / 패드 BACK / 패드 START / 패드 ↑↓←→ / 패드 버튼 %d / 좌스틱·우스틱 방향 / 패드 LT / 패드 RT / 축 %d %s | |

### 3.3 그래픽/사운드 탭 (`SettingsAvTab.gd` `_init` / `_make_display_section`)

| 요소 | KO | EN |
|---|---|---|
| 탭 이름 | 그래픽 / 사운드 | |
| 섹션 | 화면 / 캐릭터 / 사운드 | |
| 토글 라벨 | 전체화면 / 입력 시 자동 전체화면 / 숨겨진 색 (황금 보상) | |
| 토글 상태(전 토글 공통) | 켜짐 / 꺼짐 | |
| 웹 안내 | 창 크기는 브라우저 창에 맞춰져요. 전체화면은 위 토글로 전환하세요. | |
| 창 크기 | 창 크기 | |
| 에디터 안내(빌드 제외) | 에디터 미리보기는 임베드 창이라 크기가 안 바뀔 수 있어요. 내보낸 빌드에선 바로 적용돼요. | |
| 볼륨 행 | 배경음 볼륨 / 효과음 볼륨 | |

### 3.4 접근성 탭 (`SettingsAccessTab.gd` `_init`)

| 요소 | KO | EN |
|---|---|---|
| 탭 이름 | 접근성 | |
| 섹션 | 화면 밝기 / 효과음 자막 / 연출 강도 | |
| 밝기 안내 | 화면이 너무 어둡거나 밝게 느껴지면 조절하세요. 기본 100%. | |
| 슬라이더 라벨 | 밝기 | |
| 자막 안내 | 소리 없이 플레이할 때, 중요한 효과음(적 사격·폭발·경보 등)을 화면 우하단에 글로 표시해요. | |
| 자막 토글 라벨 | 효과음 자막 | |
| 연출 강도 안내 | 흔들림이나 번쩍임이 부담스러우면 끄세요. 게임 진행에는 영향 없습니다. | |
| 연출 토글 | 카메라 흔들림 / 화면 효과 (글리치·번쩍임) | |

### 3.5 데이터 탭 (`SettingsDataTab.gd` `_init` / `_data_status_text`)

| 요소 | KO | EN |
|---|---|---|
| 탭 이름 | 데이터 | |
| 섹션 | 진행 데이터 | |
| 현황 요약 | 완주 %d회 · 엔딩 %d/9 · 도감 %d종 · 이어하기 %s | |
| 현황 값 | 있음 / 없음 | |
| 안내문 | 엔딩·도감·이어하기·완주 기록 등 진행 데이터를 처음 상태로 되돌립니다. 키 설정·볼륨·화면·접근성 설정은 유지돼요. | |
| 버튼(`DATA_RESET_LABEL`) | 진행 데이터 초기화 | |
| 2단 확인(`DATA_RESET_CONFIRM_LABEL`) | 정말 초기화할까요? 한 번 더 누르면 실행돼요 | |
| 경고문 | 되돌릴 수 없어요. 초기화하면 타이틀 화면으로 돌아갑니다. | |

### 3.6 크레딧 탭 (`SettingsCreditsTab.gd` `_init`)

| 요소 | KO | EN |
|---|---|---|
| 탭 이름 · 섹션 | 크레딧 | |
| 안내문 | 제작·음악·폰트 등 이 게임에 들어간 것들. 게임 마지막에도 자동으로 한 번 흐름.\n오버레이로 띄워서 ESC로 즉시 닫을 수 있어요. | |
| 버튼 | 크레딧 보기 | |

---

## 3.9 컷씬 조작 힌트 (`StoryDialogue.gd` `_ready`)

- 맥락: 구조/스토리 대사 컷씬(세계 정지) 우하단 안내. 진행 키를 길게 누르면 힌트가
  바이올렛으로 차오르며 전체 건너뛰기(0.55s).

| 기기 | KO | EN |
|------|----|----|
| 데스크톱 | 스페이스: 다음   ESC: 건너뛰기 | |
| 터치 | 탭: 다음   길게 누르기: 건너뛰기 | |

---

## 4. 일시정지 (`PauseHelper.gd` `build`)

| 요소 | KO | EN |
|---|---|---|
| 제목 | 일시정지 | |
| 버튼 | 계속하기 / 스킬 트리 / 설정 / 처음으로 | |

---

## 5. 사망 화면

### 5.1 고정 문구 (`Death.gd` `_ready` `_layout` `_done_hint` `_boss_resume_line`)

제목 `MISSION FAILED` 와 화자 이름 `VEIL` 은 옮기지 않는다.

| 자리 | KO | EN |
|---|---|---|
| 기록, 쓰러진 횟수 | 사망 횟수  %d | Deaths  %d |
| 기록, 닿은 곳 | 도달 스테이지  %d | Stage reached  %d |
| 버튼 | 다시 시도 | Try Again |
| 버튼 | 타이틀 | Title |
| 키보드 안내 | SPACE : 다시 시도   ESC : 타이틀 | SPACE : Try Again   ESC : Title |
| 패드 안내 | A : 다시 시도   B : 타이틀 | A : Try Again   B : Title |
| 처음 쓰러졌을 때 VEIL 의 말 뒤에 붙는 줄 | 꼭 이렇게 끝나라는 법은 없습니다. 이번에는 다르게 해 보셔도 됩니다. | It doesn't have to end this way. Try something different this time. |
| 어디서 다시 시작하는지 | 막 %d 첫 구역에서 재개 | Resuming from the first sector of Act %d |
| 어디서 다시 시작하는지, 보스전 첫 단계 | 보스전 처음부터 재개 | Boss fight, resuming from the start |
| 어디서 다시 시작하는지, 보스전 2, 3단계 | 보스전 %d단계부터 재개 | Boss fight, resuming from phase %d |
| 어디서 다시 시작하는지, SENTINEL 의 가짜 자폭 뒤 | 보스전, 위장 자폭 뒤부터 재개 | Boss fight, resuming after the fake self-destruct |

### 5.2 쓰러진 뒤 VEIL 의 말 (`VeilDialogue.gd` `DEATH_BY_BAND`)

화자는 VEIL 이다. 화면에는 쓰러진 요원의 그림과 VEIL 의 초상, 글 상자가 있다. 신뢰 단계와 상황에 맞는 두 줄 가운데 하나가 무작위로 나온다.
추천이 뜨지 않던 방에서 쓰러져도 '추천을 따르지 않았을 때'의 줄이 나오므로, 그 줄들은 추천을 말하지 않고도 뜻이 통하게 적었다.

| 신뢰 | 상황 | KO | EN |
|---|---|---|---|
| 낮음 | 처음 쓰러졌을 때 | 요원 신호가 끊겼다가 돌아왔습니다. 움직일 수 있으면 다시 갑니다. | I lost your signal for a moment. If you can move, we go again. |
| 낮음 | 처음 쓰러졌을 때 | 첫 실패입니다. 어디서 막혔는지는 적어 뒀습니다. 다시 가십시오. | First time down. I've marked where it went wrong. Go again. |
| 낮음 | 추천을 따랐을 때 | 제가 안내한 길이었습니다. 제 판단이 틀렸습니다. 다시 가십시오. | I led you in there. I got it wrong. Go again. |
| 낮음 | 추천을 따랐을 때 | 제 안내대로 가다가 쓰러지셨습니다. 놓친 것이 없는지 다시 보겠습니다. | You went down following my directions. I'm going back over what I missed. |
| 낮음 | 추천을 따르지 않았을 때 | 여기까지는 통했습니다. 이다음부터 방법을 바꿔 보십시오. | It worked up to this point. Change your approach from here on. |
| 낮음 | 추천을 따르지 않았을 때 | 멈춘 지점은 기록했습니다. 준비되면 다시 가십시오. | I've logged where you stopped. Go again when you're ready. |
| 중간 | 처음 쓰러졌을 때 | 신호가 잠깐 끊겼습니다. 그 몇 초가 꽤 길더군요. 다시 가시죠. | I lost your signal for a few seconds. They were long ones. Let's go again. |
| 중간 | 처음 쓰러졌을 때 | 저도 여기는 처음이라 놓친 게 있었네요. 이번에는 더 잘 보겠습니다. | This sector's new to me too, and I missed something. I'll watch closer this time. |
| 중간 | 추천을 따랐을 때 | 제 말대로 했다가 이렇게 됐네요. 죄송합니다. 이번에는 더 따져 보겠습니다. | You did what I said and this is what you got. I'm sorry. I'll think it through this time. |
| 중간 | 추천을 따랐을 때 | 이번 건 제가 잘못 봤습니다. 변명은 안 하겠습니다. | I read that one wrong. No excuses. |
| 중간 | 추천을 따르지 않았을 때 | 방금 건 저도 늦게 봤습니다. 둘 다 조금만 빨라지면 되겠네요. | I was late on that one too. We both just need to be a little faster. |
| 중간 | 추천을 따르지 않았을 때 | 방금 그 움직임은 말릴까 하다가 말았습니다. 말릴 걸 그랬네요. | I almost told you not to try that. I should have. |
| 높음 | 처음 쓰러졌을 때 | 여기까지 와서 처음 쓰러졌네요. 기록은 깨졌어도 요원은 멀쩡하니까 됐어요. | First time down, all this way in. Your streak's broken. You aren't. That'll do. |
| 높음 | 처음 쓰러졌을 때 | 신호 돌아왔네요. 이런 건 한 번이면 충분해요. 다음엔 조심 좀 하세요. | Got your signal back. Once is plenty. Be more careful next time. |
| 높음 | 추천을 따랐을 때 | 제 말 듣다가 이렇게 됐네요. 제가 잘못 봤어요. 다음은 요원 감으로 가 보죠. | That's what you get for listening to me. I read it wrong. Let's go with your gut next time. |
| 높음 | 추천을 따랐을 때 | 이번 건 제 탓이니까 원망하셔도 돼요. 대신 다시 가면서 하세요. | That one's on me. You're allowed to hold it against me. Just do it while moving. |
| 높음 | 추천을 따르지 않았을 때 | 어디까지 통하는지는 알았네요. 다음엔 그 앞에서 한 번 쉬어 가요. | Well, now we know how far that gets us. Take a breath before that spot next time. |
| 높음 | 추천을 따르지 않았을 때 | 요원 방식이 틀린 건 아니에요. 운이 없었죠. 다시 가요. | Nothing wrong with how you did it. Just bad luck. Let's go again. |

### 5.3 실력에 따라 달라지는 말 (`VeilDialogue.gd` `DEATH_STRUGGLE` `DEATH_SKILLED`)

화자는 VEIL 이다. 조건에 맞으면 5.2 의 줄을 대신한다.

| 누구에게 | 신뢰 | KO | EN |
|---|---|---|---|
| 자주 쓰러지는 사람 | 낮음 | 여러 번 막혔습니다. 쏘는 것보다 피하는 것부터 하십시오. | That's several times now. Dodge first, shoot second. |
| 자주 쓰러지는 사람 | 낮음 | 여기는 원래 어려운 구간입니다. 한 번 더 가십시오. | This stretch is hard for anyone. Go again. |
| 자주 쓰러지는 사람 | 중간 | 저도 여기는 뾰족한 수가 없습니다. 조금씩 익히는 게 빠르겠네요. | I don't have a clever answer for this one either. We'll have to learn it a bit at a time. |
| 자주 쓰러지는 사람 | 중간 | 급하게 붙으면 대개 이렇게 됩니다. 한 박자만 늦춰 보시죠. | This is usually what happens when you rush in. Try it half a beat slower. |
| 자주 쓰러지는 사람 | 높음 | 쉬었다 가셔도 돼요. 시설이 어디 가겠어요. | You can take a break. The facility isn't going anywhere. |
| 자주 쓰러지는 사람 | 높음 | 제가 더 빨리 말했으면 피했을 공격도 있었어요. 다음엔 빨리 말할게요. | Some of those hits you'd have dodged if I'd called them sooner. I'll be quicker. |
| 좀처럼 안 쓰러지는 사람 | 낮음 | 드문 일이라 기록해 두겠습니다. 바로 다시 갑니다. | That doesn't happen often. I'm making a note of it. Straight back in. |
| 좀처럼 안 쓰러지는 사람 | 낮음 | 지금까지 기록으로 보면 나올 수 없는 결과입니다. 다시 가십시오. | Going by your record, that shouldn't have happened. Go again. |
| 좀처럼 안 쓰러지는 사람 | 중간 | 솔직히 예상 못 했습니다. 바로 다시 가시죠. | Honestly, I didn't see that coming. Let's go straight back in. |
| 좀처럼 안 쓰러지는 사람 | 중간 | 요원이 여기서 막힐 줄은 몰랐네요. 저도 방심했습니다. | I didn't expect this place to stop you. I let my guard down too. |
| 좀처럼 안 쓰러지는 사람 | 높음 | 못 본 걸로 할게요. 다시 가요. | I didn't see that. Let's go again. |
| 좀처럼 안 쓰러지는 사람 | 높음 | 가끔은 져 줘야 저쪽도 할 맛이 나겠죠. 다시 가요. | Have to let them win one now and then. Let's go. |

---

## 6. 레벨업 · 스킬

### 6.1 레벨업 오버레이 (`LevelUpOverlay.gd` `show`)

| 요소 | KO | EN |
|---|---|---|
| 제목(일반) | LEVEL UP   스킬을 선택해요 | |
| 제목(만렙 오버플로) | LEVEL UP   보상을 받아요 | |
| 신뢰 게이지 라벨 | VEIL 신뢰   (●○ 게이지) | |
| 추천 배지 | ★ VEIL 추천 | |
| 하단 버튼 | 전체 스킬 트리 보기 | |
| 카드 계열 병기 | %s\n[%s] (이름\n[계열]) | |

### 6.1b 레벨업 때 VEIL 의 조언 (`VeilDialogue.gd` `get_levelup_advice` `_matchup_line` `SKILL_GENERIC_COMMENTS`)

화자는 VEIL 이다. 스킬 카드 석 장 위에 한 줄이 나온다. 다음 방의 적에게 잘 듣는 스킬이 있으면 그 줄이, 없으면 방의 성격에 맞는 줄이, 그것도 없으면 아무 때나 쓰는 줄이 나온다.

| 무엇을 권할 때 | 신뢰 | KO | EN |
|---|---|---|---|
| 폭발물 | 낮음과 중간 | 방패병이 정면을 막습니다. 폭발물이면 방패째 뚫립니다. | Shield guards block everything from the front. Explosives go right through the shield. |
| 폭발물 | 높음 | 방패병이 정면을 막아요. 폭발물이면 방패째 뚫리죠. | Shield guards block the front. Explosives go straight through, though. |
| 방어막 | 낮음과 중간 | 저격수가 노립니다. 방어막이 있으면 한 발은 막고 지나갑니다. | There are snipers. With a barrier you can take one shot and keep walking. |
| 방어막 | 높음 | 저격수가 노리네요. 방어막이 있으면 한 발은 막고 지나가요. | There are snipers in this one. A barrier will eat one shot and get you past. |
| 활강 | 낮음과 중간 | 드론이 위에서 폭탄을 떨어뜨립니다. 활강이 있으면 공중에서 비켜 갈 수 있습니다. | Drones drop bombs from above. With a glide you can slip aside in midair. |
| 활강 | 높음 | 드론이 위에서 폭탄을 떨어뜨리는데, 활강이 있으면 공중에서 비켜 갈 수 있어요. | Drones drop bombs from above. A glide lets you slip out of the way in midair. |
| 화력 | 낮음과 중간 | 자폭병은 붙기 전에 잡아야 합니다. 화력부터 올려 두십시오. | Bombers have to go down before they reach you. Raise your firepower first. |
| 화력 | 높음 | 자폭병은 붙기 전에 잡아야 해요. 화력부터 올려 두세요. | You want bombers down before they reach you. Get your firepower up. |
| 그 밖의 맞는 스킬 | 낮음과 중간 | 이 구역에는 이 스킬이 잘 맞습니다. | This skill suits the sector we're in. |
| 그 밖의 맞는 스킬 | 높음 | 이 구역엔 이게 잘 맞아요. | This one's a good fit for where we are. |
| 붙어서 싸우는 방 | 낮음과 중간 | 가까이 붙는 적이 많은 구간입니다. 빨리 쓰러뜨릴 화력이 필요합니다. | A lot of them get in close here. You'll want enough firepower to drop them fast. |
| 붙어서 싸우는 방 | 높음 | 붙어서 싸우는 적이 많아요. 저라면 화력부터 올리겠는데요. | They like to get up close here. If it were me, I'd raise firepower first. |
| 함정이 많은 방 | 낮음과 중간 | 함정이 많은 구간입니다. 대시 강화나 활강이 있으면 지나가기 쉽습니다. | This stretch is full of traps. A better dash or a glide makes it a lot easier. |
| 함정이 많은 방 | 높음 | 함정이 많은 구간이라, 대시 강화나 활강이 있으면 지나가기 쉬워요. | Lots of traps in here. A better dash or a glide would make it easier. |
| 드론이 많은 방 | 낮음과 중간 | 드론은 폭탄을 떨어뜨리기 전에 잡아야 합니다. 화력을 추천합니다. | You want drones down before they drop their bombs. I'd go with firepower. |
| 드론이 많은 방 | 높음 | 드론은 폭탄을 떨어뜨리기 전에 잡는 게 편해요. 화력 쪽을 보세요. | Drones are easier to deal with before they drop anything. I'd go for firepower. |
| 숨을 데가 없는 방 | 낮음과 중간 | 이 구간은 숨을 데가 없습니다. 생존 계열을 추천합니다. | Nowhere to hide in this stretch. I'd recommend something that keeps you alive. |
| 숨을 데가 없는 방 | 높음 | 숨을 데가 없는 구간이에요. 버틸 수 있는 걸로 고르세요. | There's nowhere to hide in this one. Pick something that lets you take a hit. |
| 위로 올라가는 방 | 낮음과 중간 | 위로 가는 길입니다. 이동 능력이 있으면 수월합니다. | It's a climb. Better movement will make it easier. |
| 위로 올라가는 방 | 높음 | 계속 올라가는 길이에요. 이동 쪽이 있으면 다리가 덜 고생하겠죠. | It's uphill the whole way. Your legs will thank you for a movement skill. |
| 도전방 | 낮음과 중간 | 맞으면 손해가 큰 구간입니다. 생존 능력을 하나 챙겨 두십시오. | Getting hit costs a lot in there. Take something that keeps you alive. |
| 도전방 | 높음 | 맞으면 손해가 큰 데예요. 생존 쪽으로 하나 챙기세요. | Every hit costs you in there. Grab something for survival. |
| 정면으로 싸우는 방 | 낮음과 중간 | 정면으로 싸워야 하는 구간입니다. 화력이 모자라면 길어집니다. | This one's a head-on fight. If you're short on firepower, it'll drag. |
| 정면으로 싸우는 방 | 높음 | 정면으로 싸워야 하는 데라, 화력이 모자라면 길어져요. | It's a head-on fight. It'll drag if you're short on firepower. |

아무 때나 쓰는 줄이다.

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 어느 쪽도 나쁘지 않습니다. 요원이 고르십시오. | No bad picks here. Your choice, Agent. |
| 낮음과 중간 | 딱 집어 드릴 것이 없습니다. 손에 맞는 걸로 고르십시오. | I can't single one out. Go with whatever feels right. |
| 낮음과 중간 | 지금까지 싸우신 방식에 맞는 걸 고르십시오. | Pick whatever fits the way you've been doing this. |
| 낮음과 중간 | 이건 저보다 요원이 더 잘 아실 겁니다. | You'd know this one better than I would. |
| 낮음과 중간 | 뭘 고르셔도 거기에 맞추겠습니다. | Whatever you take, I'll work around it. |
| 낮음과 중간 | 다 쓸 데가 있습니다. 급한 것부터 고르십시오. | They're all useful. Start with what you need most. |
| 높음 | 어느 쪽도 나쁘지 않아요. 요원이 고르세요. | None of these is a bad pick. You choose. |
| 높음 | 이번엔 저도 딱 집어 말을 못 하겠네요. 손에 맞는 걸로 고르세요. | I can't call it this time. Take whatever feels right in your hands. |
| 높음 | 지금까지 보니까 뭘 골라도 잘 쓰시던데요. | From what I've seen, you make good use of whatever you pick. |
| 높음 | 이건 저보다 요원이 더 잘 알죠. | You know this one better than I do. |
| 높음 | 뭘 고르든 제가 거기에 맞출게요. | Pick anything. I'll work around it. |
| 높음 | 웬일로 제가 의견이 없네요. 이런 기회 흔치 않으니까 마음대로 고르세요. | No opinion from me. Doesn't happen often, so enjoy it. |

### 6.2 만렙 오버플로 보상 카드 (`LevelUpOverlay.gd` `show`)

| 카드명 | 설명 KO | EN |
|---|---|---|
| 예비 장갑 | 모든 스킬이 최고 단계예요. 최대 체력이 1 올라요. | |
| 응급 처치 | 모든 스킬이 최고 단계예요. 체력을 %d 회복해요. | |
| 전술 기록 | 모든 스킬이 최고 단계예요. 점수를 %d 더 받아요. 점수는 화면 오른쪽 위에 보여요. | |

### 6.3 스킬 트리 데이터 (`SkillTreeData.gd` `LINES` / `BASELINE` / `FAMILY_*`)

계열명: 전투 / 이동 / 생존.

| 라인 | 티어 | 이름 KO | 설명 KO | EN(이름/설명) |
|---|---|---|---|---|
| fire_boost | T1 | 사격 강화 | 사격 데미지 +1 | |
| fire_boost | T2 | 속사 | 연사 속도 +40%, 쏘면서도 덜 느려짐 | |
| fire_boost | T3 | 관통 | 총알이 적을 뚫고 나감 (뚫을 때마다 피해 감소) | |
| multishot | T1 | 삼연사 | 한 번에 부채꼴 3발 | |
| multishot | T2 | 오연사 | 한 번에 부채꼴 5발 | |
| multishot | T3 | 오연사+사거리 | 5발 + 사거리 연장 | |
| explosive | T1 | 폭발물 | 꾹 눌러 던지는 광역 폭발 (3s 쿨다운) | |
| explosive | T2 | 폭발물+ | 반경 +30%, 쿨다운 2.5s | |
| explosive | T3 | 이중 충전 | 폭발물 2회 충전 | |
| glide | T1 | 공중 활강 | 낙하 중 점프 키를 누르고 있으면 천천히 떨어진다 | |
| glide | T2 | 삼단 점프 | 공중 점프 1회 추가 (최대 3단) | |
| glide | T3 | 유도 사격 | 공중에서 쏘면 가운데 한 발이 적을 따라감 (그 한 발 데미지 +1) | |
| dash_boost | T1 | 대시 강화 | 대시 쿨다운 -20% | |
| dash_boost | T2 | 대시 거리+ | 대시 거리 +30% | |
| dash_boost | T3 | 대시 무적 | 대시 후 0.15s 무적 | |
| hp | T1 | 최대 체력 +1 | 최대 HP +1 (즉시 1 회복) | |
| hp | T2 | 최대 체력 +2 | 최대 HP +2, 피격 후 1s 무적 | |
| hp | T3 | 피격 슬로모 | 피격 시 짧은 슬로모션 | |
| shield | T1 | 비상 부활 | 쓰러질 때 1회 부활 (HP 1) | |
| shield | T2 | 부활 회복+ | 부활 시 HP 2 회복 | |
| shield | T3 | 부활 재충전 | 30s 후 부활 재무장 | |
| barrier | T1 | 에너지 방어막 | 10초 충전 후 1회 피격 무효 | |
| barrier | T2 | 방어막 가속 | 충전 시간 6초로 단축 | |
| barrier | T3 | 방어막 잔향 | 무효 직후 0.6초 무적 | |
| 기본 dash | - | 대시 | 짧은 무적 이동 | |
| 기본 double_jump | - | 이중점프 | 공중에서 한 번 더 점프 | |

### 6.4 스킬 트리 오버레이 (`SkillTreeOverlay.gd`)

| 요소 | KO | EN |
|---|---|---|
| 제목(`_build`) | 스킬 트리 | |
| 범례 | ● 보유      ◆ 다음 선택 가능      ○ 잠김 | |
| 기본 안내 | 계열에 마우스를 올리거나 방향키로 옮겨 보세요. T1~T3가 한눈에 보여요. | |
| 하단 힌트(키보드) | [ ←/→/↑/↓ : 둘러보기    ESC : 닫기 ] | |
| 하단 힌트(패드) | [ 방향 : 둘러보기    B : 닫기 ] | |
| 기본 스킬 표기(`_make_baseline_button`) | ●     %s  (기본) | |
| 상세(`_show_line_desc`) | %s · 기본 스킬 / %s 계열 (보유 T%d / 3) / (다음 선택 가능) / (잠김) / · 액티브 | |

---

## 7. 도감

### 7.1 적 카드 (`BestiaryData.gd` `ENEMIES`)

| id | 이름 KO | 메모 KO | EN(이름/메모) |
|---|---|---|---|
| patrol | 정찰병 | 좌우 순찰. 중거리에선 멈춰서 사격(노란 점멸), 가까이 가면 머리 LED가 붉게 깜빡이며 돌진한다. | |
| sniper | 저격수 | 한 자리에 박혀 붉은 조준선을 겨눈다. 선이 하얗게 멈추면 곧 쏜다. 그때 비키면 빗나간다. | |
| drone | 공습 드론 | 공중에서 머리 위로 따라온다. 그림자를 본다. | |
| bomber | 자폭병 | 느리게 배회. 시야에 들면 따라붙고, 빨갛게 깜빡인다. | |
| shield | 방패병 | 정면에 큰 방패. 정면 사격은 튕겨낸다. | |
| jammer | 교란기 | 고정된 방출 장치. 바이올렛 반경 안에선 VEIL의 표시가 꺼진다. 부수면 시야가 돌아온다. | |
| caller | 호출병 | 직접 싸우지 않는다. 안테나에 신호가 퍼지면 곧 증원이 온다. 불려 온 병력은 잡아도 얻는 게 없다. 먼저 끊는 쪽이 이득. | |
| elite | 강화 개체 | 보랏빛 계급장을 단 개체. 다른 신호를 받는다. 더 빠르고, 더 오래 버틴다. 상대하는 법은 같다. | |

### 7.2 카드 프레임 (`BestiaryOverlay.gd` `show_card`)

| 요소 | KO | EN |
|---|---|---|
| 헤더 | [조우] | |
| 버튼 | 확인 | |

---

## 8. 튜토리얼 (`Tutorial.gd`)

### 8.1 HUD · 표지판

| 요소 | KO | EN |
|---|---|---|
| 단계 HUD(`_refresh_hud`) | TUTORIAL  1/6  이동 · 2/6  점프 · 3/6  사격 · 4/6  레벨업 · 5/6  스킬 사용 · 6/6  대시 | |
| 완료 HUD | 튜토리얼 완료  골에 도달해요 | |
| 키캡 표지 라벨(`_build_signs`) | 이동 / 점프 / 내려가기 / 사격 / 대시 | |
| 스킬 표지(액티브 폭발물, `_build_skill_sign`) | 꾹 눌러 던지기 | |
| 스킬 표지(그 외 액티브) | 스킬 사용 | |
| 스킬 표지(패시브) | [%s] 자동 적용, 처리하면 진행 | |
| 스킬 표지(미선택 안전망) | 두 명 더 처리해요 | |
| 레벨업 표지(`_update_levelup_sign`) | [%s 획득]\n사용: %s | |
| 레벨업 표지(패시브) | [%s 획득]\n자동 적용, 키 입력 불필요 | |
| VEIL 눈 캡션(`_build_veil_presence`) | VEIL | |

### 8.2 VEIL 안내 자막 (`Tutorial.gd` `_ready` / `_advance_to` / `_show_levelup`)

화자 전부 VEIL(자막 접두 `VEIL   `). 어투 아크 출발점이라 격식체.

| 단계 | KO | EN |
|---|---|---|
| 진입 | 통신 연결됐습니다. 요원, 여기는 훈련 구역입니다. 실전에 들어가기 전에 조작을 익혀두십시오. | |
| JUMP | 공중에서 점프를 한 번 더 누르면 2단 도약입니다. | |
| ATTACK | 전방에 표적 하나. 사격으로 제거하십시오. | |
| LEVELUP | 적을 처치하면 경험치가 쌓입니다. 레벨이 오르면 더 강해집니다. 처리하십시오. | |
| SKILL | 폭발물입니다. 꾹 눌렀다 놓으면 던집니다. | |
| SKILL 후속 | 오래 누를수록 멀리 갑니다. 취소는 ▼입니다. | |
| DASH | 전방 장애물. 대시로 통과하십시오. | |
| DONE | 점검 완료입니다. 요원이 저를 믿을수록, 제가 더 많이 도와드릴 수 있습니다.\n...SILO-7로 진입합니다. 행운을 빕니다, 요원. | |
| 레벨업 강제 픽 멘트(`_show_levelup`) | 임시 권한입니다. 훈련 구역에서만 유효하며, 본 작전에는 이관되지 않습니다. | |

### 8.3 안내 토스트 (`Tutorial.gd` `_show_skill_hint_toast`)

| 조건 | KO | EN |
|---|---|---|
| 키보드 | 이 적은 총알이 안 들어가요. 폭발물(L / 마우스 우클릭)을 꾹 눌러 던져요. | |
| 패드 | 이 적은 총알이 안 들어가요. 폭발물(Y 버튼)을 꾹 눌러 던져요. | |

---

## 9. 인게임 HUD · 시스템 (`scripts/stage/StageHud.gd` 외)

### 9.1 상단/하단 HUD (`StageHud.gd` `_refresh_hud` / `_build_hud`)

| 요소 | KO | EN |
|---|---|---|
| 체력 | HP  %s (하트) | |
| 덮어쓰기 잔여 핍 | 기록  (● 잔여 · ○ 소모 · × 라이벌 잠김) | |
| 보상 지급 토스트(`last_clear_reward_note`) | 체력 1칸 회복 / 정찰 데이터 확보 · 다음 구간 표시 강화 | |
| 레벨·경험치 | LV %d   XP %d/%d | |
| 점수 | SCORE %d | |
| 스테이지 | STAGE %d/%d | |
| 위험/보상 마크 | [고위험] (보상 축 개편으로 [고보상] 폐지) | |
| 신뢰 게이지 | VEIL (●○ 게이지) | |
| 스킬 목록 | SKILL  (이름, T%d 병기) | |
| 쿨다운 슬롯(`_make_cd_slot`) | 사격 / 대시 / 스킬 / 부활 | |
| 방어막 슬롯(`_refresh_hud` 인근) | 방어막 / 방어막  준비 / 방어막  %ds | |
| 부활 슬롯 | 부활  준비 / 부활  %ds | |
| 골 라벨(`_build_goal_position`) | ▼ 출구 | |
| 보스 자폭 카운트다운(`boss/SentinelDirector.gd` `_on_boss_self_destruct_started` · 숫자 = `SELF_DESTRUCT_TIME` 4.2) | SENTINEL OVERLOAD  %.1f | |
| 보스 열 방출 라벨(`BossSentinel.gd` `LABEL_PURGE` · 2026-09-11 배기 → 열 방출) | 과열 · 김 배출 | |
| 보스 실속 라벨(`BossSentinel.gd` `LABEL_STALL`) | 과열 · 제어 불능 | |

정산판의 글자, 황금 개체, SENTINEL 의 붉은 띠 안내는 `veil_ingame.md` 에 있다.

### 9.2 조작 힌트 한 줄 (`GameState.gd` `controls_hint_line` / `action_label`)

| 조건 | KO | EN |
|---|---|---|
| 패드 | 좌스틱/D-Pad 이동   A 점프   ↓ 내려가기   X/RT 사격   B/RB 대시   Y 스킬   START 일시정지 | |
| 키보드(동적 조립) | %s/%s 이동   %s 점프   %s 내려가기   %s 사격   %s 대시   %s 스킬   %s·P 일시정지 | |
| 마우스 라벨(`action_label`) | 마우스 좌클릭 / 마우스 우클릭 / 마우스 가운데 | |

### 9.3 막 이름 (`GameState.gd` `ACTS`)

막이 바뀔 때 뜨는 카드와 기록 재진입 화면에 나온다. 영어는 카드 제목처럼 첫 글자를 대문자로 쓴다.

| 막 | KO | EN |
|---|---|---|
| ACT 1 | 침투 | Break-In |
| ACT 2 | 잠입 | Inside |
| ACT 3 | 핵심부 | Core Sector |
| ACT 4 | 추적 | Pursuit |
| ACT 5 | 대면 | Face to Face |

### 9.4 상호작용 · 터치 (`LeverInteractable.gd` / `TouchControls.gd`)

| 요소 | KO | EN |
|---|---|---|
| 레버 근접 프롬프트(`_build_visual`) | 공격으로 당기기 | |
| 터치 버튼 라벨(`_build_buttons`) | 사격 / 점프 / 대시 / 스킬 | |

### 9.5 브리핑 그림의 이름표

`briefing_routes.md` 7절에 있다.

---

## 10. 도전방 (`StageChallenge.gd`)

표지와 시작 안내, VEIL 의 말은 `veil_ingame.md` 7절에 있다. 여기에는 원문이 영어라 옮기지 않는 글만 적는다.

| 자리 | 글 |
|---|---|
| 입구 표지 | DARK ZONE |
| 시작할 때 뜨는 제목 | BLACKOUT RUN |
| 남은 시간 | TIME  %.1f |

---

## 11. 배경의 표지판

방 그림 속에 그려 넣은 글이고 번역하지 않는다. `veil_ingame.md` 의 부록에 모아 두었다.

---

## 12. 모바일 · 화면 안내 (`OrientationGuard.gd`)

| 요소 | KO | EN |
|---|---|---|
| 세로 화면 안내 | 기기를 가로로 돌려주세요 | |
| 부제 | 화면 회전 잠금이 켜져 있으면 꺼주세요 | |

---

## 13. 효과음 자막 (`Accessibility.gd` `CAPTION_MAP` / `preview_caption`)

접근성 옵션 켜짐 시 우하단 표시.

| sfx id | KO | EN |
|---|---|---|
| enemy_patrol_fire | [적 사격] | |
| enemy_sniper_charge | [저격 조준] | |
| enemy_sniper_fire | [저격 발사] | |
| enemy_drone_drop | [드론 강하] | |
| enemy_bomber_beep | [자폭 카운트다운] | |
| enemy_bomber_explode | [자폭 폭발] | |
| enemy_death | [적 처치] | |
| boss_phase_change | [보스 단계 전환] | |
| boss_missile_launch | [보스 미사일 발사] | |
| boss_self_destruct_alarm | [보스 자폭 경보] | |
| boss_self_destruct_disarm | [보스 자폭 해제] | |
| boss_death | [보스 파괴] | |
| boss_alert_text | [보스 경고] | |
| bomb_throw | [보스 폭탄 투척] | |
| bomb_explode | [폭발] | |
| bullet_deflect_shield | [방패에 튕김] | |
| spike_hit | [가시 작동] | |
| siren_flash | [경보등] | |
| blackout_fade_in | [정전] | |
| gate_unlock | [문 열림] | |
| hatch_open | [해치 열림] | |
| lever_pull | [레버 작동] | |
| drop_platform_descend | [발판 하강] | |
| player_hurt | [피격] | |
| player_death | [쓰러짐] | |
| hp_collect | [체력 회복] | |
| levelup | [레벨 업] | |
| challenge_clear | [도전 성공] | |
| challenge_fail | [도전 실패] | |
| stage_clear_chime | [구역 클리어] | |
| arcturus_enter | [기록 접근] | |
| (예시, `preview_caption`) | [효과음 자막 예시] | |
