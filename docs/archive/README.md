# 아카이브 · 통합·완료된 과거 문서

여기 있는 문서들은 **이미 캐논·단일 진실 문서로 통합됐거나, 완료된 일회성 작업물**입니다.
현재 상태와 어긋날 수 있으니 참조하지 말고, 살아있는 문서는 [`../INDEX.md`](../INDEX.md)에서 찾으세요.
설계가 "왜 이렇게 됐는지" 흐름을 되짚을 때만 엽니다(이력 보존).

## 보관 내역

- `STORY_REDESIGN_v1.md` ~ `v3.md` + `v1_REVIEW.md`·`v2_REVIEW.md`
  · 스토리 재설계 웹↔Claude Code MD 왕복 라운드(2026-06-07 전후). 결과는 `../STORY.md`에 반영. (2026-06-08 이동.)
- `STORY_HANDOFF.md` · 스토리 재설계 외부 상담용 컨텍스트 팩(일회성). 캐논은 `../STORY.md`, 점수 축·취약함
  게이트는 `../design/veil_trust_arc.md`, 시야=신뢰 후크는 `../design/show_dont_tell.md`로 흡수됨. (2026-06-15 이동.)
- `veil_dialogue_rewrite.md` · VEIL 어투를 진행도(ACT)에 묶던 1세대 재작성안. 신뢰 기반 재설계
  (`../design/veil_trust_arc.md` + `veil_pool_remap.md`)로 대체됨. (2026-06-15 이동.)
- `poster_engine_plan.md` · 인엔진 포스터 업그레이드 작업 계획(완료, 커밋 16c18a4). 포스터는
  `PosterCanvas.gd`/`PosterCanvasV2.gd`로 완성. (2026-06-15 이동.)
- `map_audit.md` · 맵 폴리시 진입용 현황 감사 스냅샷(2026-06-08). 핵심 결론(발사 함정 미구현)은
  구현으로 해소, 살아있는 제안은 `../design/backlog.md`로. (2026-06-15 이동.)
- `PRD.md` · 제품 요구사항(만들기 전 정의). 제품이 완성 단계에 이르러 진행/우선순위는 `../design/backlog.md`,
  게임 개요는 `../README.md`가 대체. 비목표·성공 기준 등 "왜 이 형태인가"의 의도 기록으로 보존. (2026-06-15 이동.)

### 2026-08-14 문서 정리 (작업 지시서 = `doc_cleanup_workorder.md`)

- `demo_feedback_2026-06-26.md`: 데모 상세 피드백 1건의 수용 판정(Tier 1/2/3). Tier 1 전량 구현,
  Tier 2 사용자 판단 완료, Tier 3 판정 종료. 남은 소항목은 `../design/backlog.md`가 이어받음.
- `playtest_round2.md`: 데모 공개 후 설문 16건 분석(2026-06-24). "Phase A 반영 요약" 표의 항목
  (막 구조 재편·맵 풀 확대·런 길이↑·코요테 타임·키 리매핑·난이도 램프·보스 텔레그래프)이 모두 구현됨.
- `difficulty_analysis.md`: 난이도 정량 분석 스냅샷(2026-06-13, 데모 3막/9스테이지 기준 코드 실측).
  현행은 5막 15스테이지라 수치가 전부 옛 빌드 기준. 갱신 대신 스냅샷으로 보존.
- `mobile_feasibility.md`: 모바일(터치) 지원 가능성 사전 조사(2026-06-26). 결론대로 구현 완료
  (터치 패드·가로 유도·UI 스케일, 2026-07-01~02). 조사 문서로서 역할 종료.
- `act4_bgm_plan.md`: 막4/5 BGM 보강 계획. 문서 머리에 ✅ 적용 완료(2026-08-10, 커밋 2b744b5) 표기.
- `elite_enemies_plan.md`: 엘리트(라이벌의 군대) 설계안. 문서 머리에 ✅ 구현 완료(2026-08-11,
  커밋 694dd37) 표기. 적 사양 요약은 `../../README.md` 적 표가 이어받음.

### 2026-12-23 문서 정리

- `backlog_2026-12.md`: 2026년 12월 23일까지 쓴 작업 목록이다. 끝난 일의 기록이 쌓여 천 줄을 넘겨서 통째로 옮기고,
  남은 일만 [`../design/backlog.md`](../design/backlog.md) 에 새로 적었다. 어떤 일을 언제 왜 했는지 되짚을 때 연다.

### 2026-12-23 끝난 지시서

- `dialogue_collection_workorder.md`: 흩어진 대사를 `../dialogue/` 로 모으라는 지시서. 대본집과 목차가 만들어졌고,
  번역 작업의 열쇠로 쓰이고 있다.
- `doc_cleanup_workorder.md`, `doc_cleanup_report.md`: 2026년 8월의 문서 정리 지시서와 결과 보고. 그때 판단을 미룬 항목은
  보고서의 끝에 적혀 있다.
- `game_text_demo.md`: `../STORY.md` 의 뒤쪽에 붙어 있던 데모 시절의 글 모음. 지금 쓰는 문장은 `../dialogue/` 에 있다.
