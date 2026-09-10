## 무맥락 검수 입력 양식 · 신규/수정 문구 전문

화자 기본: 전술 AI VEIL이 요원에게 무전(보고체 합쇼체). 경보 배너·HUD는 시스템 문구. 종결어미 -습니다/-십시오 교대 · "..."은 재점화 1줄만.

1. **열 방출 첫 예고 1회** (Stage `_on_boss_purge_started` · 4.0s · 기존 배기 해설 :6941 대체)
   - KO: "몸체가 달아오르면 김을 아래로 뿜습니다. 바로 밑과 양옆을 비우십시오."
   - warm: "몸체가 달아오르면 김을 아래로 뿜습니다. 밑과 양옆만 비우면 됩니다."
   - EN: "When the hull glows hot, it vents steam downward. Clear the space right below and to both sides."
   - 화면: 보스 몸체 주황 발광(_HeatGlow 1.0) · 머리 위 라벨 "과열 · 김 배출" · 0.5s 뒤 보스 아래로 뻗는 흰 증기 기둥 · 좌우로 퍼지는 증기 구름 · 보스는 정지.
   - 상황: 첫 열 방출 예고 시작 순간 · 보스 피격 가능.

2. **첫 불 장판 1회** (Stage `fire_patch_ignited` 수신 · 3.4s)
   - KO: "폭탄이 떨어진 자리에 불이 남습니다. 꺼질 때까지 그 발판은 쓰지 마십시오."
   - warm: "폭탄 자리에 불이 남습니다. 꺼질 때까지만 그 발판을 피해 주십시오."
   - EN: "The bomb leaves fire where it lands. Stay off that platform until it burns out."
   - 화면: 발판 윗면에 주황 불 띠(폭 150 · 2.2s 일렁임) · 직전에 터진 폭탄 폭발 원 · 보스(y 520) 위에서 떨어진 두 번째 폭탄.
   - 상황: P1 첫 폭탄 착탄 직후.

3. **첫 스윕 예고 1회** (Stage `_on_boss_sweep_telegraphed` :6924 개정 · 4.0s)
   - KO: "붉은 선 높이로 지나갑니다. 지나간 자리엔 김이 남습니다. 벽에서 돌아올 때 다시 겨누니, 높이를 바꾸십시오."
   - warm: "붉은 선 높이로 지나갑니다. 지나간 자리엔 김이 남고, 벽에서 돌아올 때 한 번 더 겨눕니다. 높이만 바꾸면 됩니다."
   - EN: "It cuts through at the red line. Steam lingers where it passed. It re-aims when it turns at the wall, so change your height."
   - 화면: 무대를 가로지르는 붉은 경로선 · 보스 날개 주황 점멸 · (돌진 뒤) 경로를 따라 남는 흰 김 띠 · 벽에서 멈춘 보스와 새 경로선.
   - 상황: P2 첫 스윕 예고 0.8s 시작.

4. **자폭 HUD 안내 라벨** (Stage :7125 대체 · 카운트다운 아래 · 시스템 문구)
   - KO: "붉은 띠 위로 올라가십시오"
   - EN: "Get above the red band"
   - 화면: 지면 위 붉은 띠(y 900~1220 · 윗 경계선) · 카운트다운 "SENTINEL OVERLOAD 3.6" · 바닥으로 떨어져 기어 오는 보스.

5. **진짜 자폭 진입 1회** (Stage `_on_boss_self_destruct_started` · `_fake_destruct_done == true` 분기 · 3.0s)
   - KO: "이번엔 위장이 아닙니다. 붉은 띠 위로, 더 높이 올라가십시오."
   - warm: "이번엔 위장이 아닙니다. 붉은 띠 위로, 더 높이 가 주십시오."
   - EN: "This one is not a fake. Get above the red band, higher."
   - 화면: 붉은 띠 · 카운트다운 · 붉은 틴트 보스 급강하.
   - 상황: 두 번째(진짜) 자폭 카운트다운 시작.

6. **폭발 직후 낙석 예고 1회** (Stage `_on_boss_detonated` · 첫 폭발에서만 · 2.8s)
   - KO: "천장이 내려옵니다. 발밑 그림자를 피하십시오."
   - warm: "천장이 내려옵니다. 발밑 그림자만 피하면 됩니다."
   - EN: "The ceiling is coming down. Stay off the shadow under your feet."
   - 화면: 폭발 링 팽창 · 상층 발판 4곳에 주황 그림자 마커(0.9s) · 천장 먼지 · 떨어지는 잔해 덩이.
   - 상황: 위장 자폭 폭발 0.3s 뒤.

7. **재점화 1회** (Stage `_on_boss_self_destruct_disarmed` :7142 개정 · 보스 생존 시 · 3.6s)
   - KO: "...위장 폭발입니다. 다시 떠오릅니다. 발밑에 그림자가 생기면 그 자리에서 비키십시오."
   - warm: "...위장 폭발이었습니다. 다시 떠오릅니다. 발밑에 그림자가 생기면 그 자리에서 비켜 주십시오."
   - EN: "...A fake blast. It is lifting off again. If a shadow forms under your feet, move off that spot."
   - 화면: 암전 뒤 다시 켜지는 보스 발광(빨강 틴트) · 0으로 비었던 HP바가 차오름 · 0.6s 뒤 플레이어 발밑 붉은 타원 마커 + 보스 쪽 점선.
   - 상황: 암전 1.0s 끝, 재점화 0.6s 시작 순간.

8. **P3 경보 배너** (Stage :6847 개정 · 시스템 경보 · 3.0s)
   - KO: "본체가 불안정합니다. 돌진이 잦아지고 천장 잔해가 떨어집니다."
   - EN: "Core body unstable. Charges come faster and ceiling debris falls."
   - 화면: 빨갛게 물든 보스 · 경보 배너 · 2.2s 뒤 천장 잔해 그림자 마커 · 데크 1단 렉에 순찰 2기.
   - 상황: P3 전환 freeze 1.2s 중.

9. **실속 1회** (Stage `_on_boss_overheat_stalled` :6934 개정 · 3.4s)
   - KO: "증기를 그대로 뒤집어썼습니다. 제어를 잃고 가라앉습니다. 지금 쏘십시오."
   - warm: "증기를 제대로 먹였습니다. 제어를 잃고 가라앉습니다. 지금 쏘십시오."
   - EN: "It took the steam head-on. It has lost control and is sinking. Fire now."
   - 화면: 보스에 스파크 · 천천히 가라앉는 보스 · 라벨 "과열 · 제어 불능" · 아래 증기 기둥 · HP바 금색.
   - 상황: 플레이어가 보스를 증기 기둥 위로 유인해 실속 발동.

10. **보스 머리 위 라벨** (BossSentinel `_vent_label` :224 · 시스템 라벨)
    - KO: "과열 · 김 배출" (실속 시 "과열 · 제어 불능" 유지)
    - 화면: 라벨 자체 · 발광 보스 · 증기.

11. **Death 화면 재개 문구** (Death.gd `_boss_resume_line` · ph == 4)
    - KO: "[ 보스전 재점화부터 재개 ]"
    - 화면: 사망 화면 텍스트.

삭제: Stage :6941 배기 해설("김을 빼는 동안엔 총알이 안 박힙니다...") · HUD "노란 원 밖으로 멀어져요".
유지: 인트로 :7005 "빨간 신호가 멎은 틈에 쏘십시오"(돌진 시작 시 경로선 페이드로 정합) · 스토리 배너 :6774 · P2 배너 :6844 · 시설 자막 :6896·6902.
검수 체크: 지시 대상(김 · 불 · 붉은 선 · 붉은 띠 · 그림자 · 발광) 전부 렌더 노드 존재 · 설계 조어 0(배기·창·몫·노출·가동률 미사용 · "코어" 2곳 제거 · "기체" 미사용) · 해요체 0 · "..." 1회(7번) · -십시오 연속 2줄 없음. 대사집 `docs/dialogue/veil_ingame.md` §7 동기 + EN 병기.