# QA 도구 모음

코드를 고치면 해당하는 탐지기를 돌린다. 전부 프로젝트 루트 기준.

## 한 번에 돌리기 (2026-12-22 신설 · 평소에는 이것만)

`python tools/qa.py` 가 아래 탐지기 전부와 RuleSmoke 의 모든 항목을 동시에 돌리고 한 줄씩 요약한다(약 10초).
실행마다 `APPDATA`를 따로 줘서 `user://`를 나누므로 동시에 돌려도 되고 실제 세이브를 건드리지 않는다.
`--fixed-fps 60`이라 게임 시간 대기가 실시간을 쓰지 않는다.

보스나 회피 봇을 건드렸으면 `python tools/qa.py --only bosses`를 따로 돌린다(1분 반쯤, 한쪽만 보려면 `--only rival`이나 `--only sentinel`).
회피 봇의 판은 출발이 조금만 달라도 갈라지므로, 보스와 빌드마다 출발을 달리한 여덟 판을 동시에 돌리고 모아서 판정한다. 번호가 같은 판은
언제 돌려도 같은 판이라 전과 후의 숫자를 그대로 견줄 수 있다. 통과한 검사의 측정값까지 보려면 `--logs <폴더>`를 준다. `KNOWN`으로 찍히는
줄은 고치기 전부터 있던 실패이고, 까닭이 옆에 적혀 있다(목록은 `RivalAudit.gd`의 `KNOWN`). 졸병의 행동을 고쳤으면 `맞은 피해는 분당` 줄을
고치기 전과 견줘 본다. 상한은 보스의 공격만 보므로, 졸병에게 맞는 것이 몇 배로 늘어도 검사는 모두 통과한다.

리팩토링할 때는 고치기 **전에** 기준을 떠 두고, 고친 뒤 비교한다. 코드를 옮기기만 했다면 다름이 0이어야 한다.

```
python tools/map_shots.py run <기준>/map
python tools/map_shots.py run <기준>/ui --scene ui
python tools/map_shots.py trace <기준>/trace
python tools/qa.py --shots <기준> --trace <기준>/trace
```

| 도구 | 하는 일 |
|---|---|
| MapShots (`tools/map_shots.tscn`) | 전 맵 61방을 같은 난수, 고정 프레임, 정지 상태로 세 자리씩 찍는다(177장, 약 12초). 같은 코드면 픽셀까지 같다. `--only route_a:1@1800+2400:300` 처럼 @ 뒤에 자리를 적으면 그 방의 그 자리만 찍는다. 바닥에 단이 있는 방은 자리마다 그 단에 섰을 때의 높이에서 찍는다. @ 대신 !를 쓰면 요원을 그 자리에 세우고 찍어 발이 어디에 놓이는지 볼 수 있다. `route_a:1!900:412^`처럼 ^를 붙이면 그 높이에 띄워 두고, `~20`을 붙이면 적 하나를 그만큼 옆에 함께 세운다 |
| 앞뒤 재기 (`tools/bake/stance.py`) | 구운 방의 그림이 납작한 판정과 어긋나는 데를 굽기 전에 찾는다(63개 방에 12초쯤, 창과 그래픽 카드를 쓰지 않는다). 발이 앞 모서리에 걸리는 자리, 끊긴 윗면, 요원의 줄에 선 기둥, 앞으로 나온 받침, 제 벽 속에 묻힌 쇠붙이와 칠을 센다. 방을 짓거나 고치면 `--check`를 붙여 돌린다. 규칙은 `docs/design/art_style.md`의 "입체와 판정"에 있다 |
| UiShots (`tools/ui_shots.tscn`) | 타이틀, 노드맵, 브리핑, 레벨업, 설정, 사망, 엔딩, 보스, 적과 요원 확대까지. 이름은 `--only`로 고른다 |
| UiShots의 `lineup_*`, `film_*` | 적과 요원을 줄 세운 표, 움직임을 여러 장 이어 붙인 띠 |
| UiShots의 `fight_*` | 봇이 실제로 싸우는 장면. 방 여섯 곳과 SENTINEL, 라이벌전 세 장(약 20초). 싸우는 동안은 그리지 않고 찍기 직전에만 그린다 |
| FxShots (`--scene fx`) | 이펙트를 하나씩 일으켜 시간 순서로 이어 붙인 띠. `--only`는 배경으로 쓸 루트, 무엇을 찍을지는 환경 변수 `FX_ACTS=shoot,guard_fire`로 고른다 |
| WiringShots (`--scene wiring`) | 최종 보스의 무대에 움직이는 부품(추, 포탑, 열차, 부서지는 발판)을 놓고 여섯 장면을 찍는다(약 10초). 부품의 이름과 기준점은 `docs/design/final_boss.md` 의 "무대의 부품"에 있다. 보스의 대역을 빼려면 환경 변수 `SHOT_BOSS=0` 을 준다 |
| ActorSheet (`tools/ActorSheet.tscn`) | 인물 그림을 크게 확대한 표. 새 인물을 그릴 때 자세와 뼈를 하나씩 본다 |
| GaitSheet (`tools/gait_sheet.tscn`) | 걸음 한 바퀴를 여덟 칸으로, 출발과 멈춤과 돌아서기와 도약을 시간 순서로 늘어놓은 표(약 8초). 네 배와 실제 크기 두 장씩이다. `GAIT_LEGS=0` 은 다리를 가린다. 딛은 발이 밀린 거리도 잰다. 쏘는 자세는 `GAIT_JOB=aim_stand,aim_walk,aim_start,patrol_fire,sniper_aim` 으로 본다 |
| MotionFilm (`tools/motion_film.tscn`) | 방에서 요원이 달리고 서고 돌고 뛰고 쏘는 것과 적이 순찰하다 싸우는 것을 매 프레임 찍는다(인물 하나에 10초에서 25초). 앞뒤 코드의 프레임이 짝이 맞아 나란히 놓고 견줄 수 있다. `FILM_JOB=aim` 은 쏘는 자세를 모아 찍고 `wall` 은 벽에 붙어 쏘는 장면을 찍는다. 쏜 순간마다 보이는 총구의 높이를 적는다. `exit`, `exit_back`, `exit_drop`, `exit_near`, `exit_hop`, `exit_dash`, `exit_under` 는 출구로 걸어 들어가는 장면을 게임의 카메라로 찍고, 닿은 때부터 화면이 다 어두워질 때까지의 시간을 적는다. `FILM_ROOM` 에 방을 여럿 줄 수 있고 `tutorial` 도 된다 |
| 부품 굽기 (`tools/bake/actors.py`, `tools/bake/room_light.py`) | 3D 로 만든 인물 부품을 굽고 인물마다 파일 하나(`assets/baked/actors/<인물>.room`)로 묶는다(인물 하나에 20초 남짓). 뒤의 것은 방 그림에서 인물이 받을 빛을 잰다(1분 남짓). `EOY_TEX=0` 을 주면 인물이 예전 그림으로 나온다. 순서는 `docs/design/gfx_guide.md` 의 "3D 로 구운 인물" 에 있다 |
| 기계 굽기 (`tools/bake/machines.py`) | 열차, 드론, 보스 같은 기계의 부품을 인물과 같은 방식으로 굽는다(기계 하나에 10초에서 30초). `--lamp r,g,b` 는 켜진 등이 그 색으로 보이게 할 바탕색을 알려 준다. `docs/design/gfx_guide.md` 의 "3D 로 구운 기계" 에 다른 점이 있다 |
| SimTrace (`tools/sim_trace.tscn`) | 봇이 전 맵을 15초씩 플레이하는 동안 요원, 적, 탄 상태를 6프레임마다 적는다(약 15초). 동작 보존 증명용 |
| EnemyScenarios (`tools/enemy_scenarios.tscn`) | 봇 궤적에 잘 안 나오는 적 행동(호출병 증원, 둥지 저격, 엘리트, 위장과 시선 거짓, 농성 사냥, 열차 대피, 호위, 방패 막기) 54가지를 빈 무대에서 일으키고 매 프레임 상태를 적는다(약 15초). `SCEN_OUT=<폴더>`로 전과 후를 각각 돌려 `diff -rq`로 비교한다. `SCEN_SHOTS=60`을 주고 `hidden_desktop.py`로 띄우면 적 그림도 찍는다(590장). 적 코드를 고치면 이것으로 무엇이 달라졌는지 본다. 이름이 `rule_` 로 시작하는 시나리오는 적의 규칙(시야, 소리, 공격 차례, 예고 시간, 밀치기)을 스스로 판정하고, `qa.py` 의 `enemy` 항목이 이것을 돌린다 |
| FunProbe (`tools/fun_probe.py`) | 성격이 다른 봇 셋(달리기, 멀리서 쏘기, 평소)으로 모든 방을 끝까지 돌며 맞은 수, 위협이 있던 시간, 화면이 빈 시간을 잰다(8묶음 3판씩이면 2분 남짓). `run <폴더> [--only 라우트:방] [--styles runner,camper] [--seeds 3]` 로 재고 `show <폴더> [--before <이전 폴더>]` 로 견준다. `--hits` 를 더하면 어디서 무엇에 맞았는지, 저격수가 몇 번 겨누고 쐈는지, 매복과 유탄과 빔이 언제 나왔는지, 엄폐물이 몇 초를 버텼는지 적는다. `film <그림.jpg> --only route_a:1 --style camper --at 시작,끝,간격` 은 싸우는 모습을 한 장으로 묶는다(`--start x,y`, `--size 1600x720`). `--plays 1` 을 더하면 한 번 완주한 사람의 판이 되어 거짓 표시가 다른 자리에 선다. 구조가 비었는지를 볼 뿐 재미를 판정하지 않는다. 목표와 기준은 `docs/design/fun_pass.md` |
| PerfProbe (`tools/perf_probe.tscn`) | 맵마다 그리기 호출 수, 겹쳐 칠한 면적, 노드 수를 잰다(약 15초). `map_shots.py perf <저장.json>`, `perfdiff <전> <후>`. 그래픽을 고치면 폰 브라우저 예산을 넘지 않는지 확인한다 |
| CampaignSmoke (`tools/campaign.py`) | 타이틀에서 결말과 크레딧까지 한 판을 실제 장면 전환으로 끝내 본다. 막 다섯, 처리 네 가지, 진실, 스토리 모드, 그리고 갈림길에 나오는 맵 전부(열다섯 갈래, 약 20초). 어디선가 멈추면 그때의 방, 요원 자리, 떠 있던 글을 적는다. `--lang en` 을 주면 지나가는 화면마다 한국어가 남은 글을 찾는다. 장면을 잇는 코드나 관문, 단말기, 보스 단계를 고치면 돌린다 |
| FirstMinutes (`tools/first_minutes.py`) | 게임을 처음 켠 사람의 첫 몇 분을 진짜 키와 터치로 지나가며 잰다. 타이틀, 모드 고르기, 튜토리얼, 브리핑, 지도를 거쳐 첫 방의 출구까지다(스무 갈래, 약 1분). 처음 움직이고 쏘고 잡는 때, 움직일 수 없는 시간, 새로 읽을 글자 수, 누르는 횟수를 적는다. `run <폴더>` 로 재고 `show <폴더> --before <이전 폴더>` 로 견주며, `show <폴더> --steps reader-wasd-plain-ko` 는 화면마다 풀어 적고, `film <그림.jpg> --only rusher-touch-plain-ko --size 1600x720 --from 5 --to 30` 은 켠 뒤 5초부터 30초까지의 모습을 한 장으로 묶는다. 글을 다 읽는 사람과 바로 누르는 사람, 키보드 두 가지와 터치, 시키는 대로 하지 않는 네 가지 길(발판 밑으로 걷기, 표적 지나치기, 가시 뛰어넘기, 가시 밟기), 더블 점프를 몰라 점프를 한 번만 누르는 길과 첫 방에서 쓰러졌다가 다시 서는 길이 있다. 어디선가 나아갈 수 없으면 실패하고, `qa.py` 의 `first` 가 그중 넷을 돌린다 |
| DeviceSheet (`tools/device_sheet.tscn`) | 장치 그림(관문, 엄폐물, 레버, 셔터 등)을 한 화면에 늘어놓고 두 배로 찍는다(3장, 3초). 실행 줄은 `tools/DeviceSheet.gd` 머리말 |
| `tunnel_shots.tscn` | 14-2 코어로 가는 복도를 여덟 자리에 멈춰 놓고 찍고, 한 장을 그리는 데 걸리는 그래픽 카드 시간을 함께 잰다. `hidden_desktop.py`로 띄우고 `SHOT_OUT`에 폴더를 준다. |
| DeviceStates (`tools/device_states.tscn`) | 장치가 눌리고 열리고 부서지는 순간을 전, 도중, 뒤 세 칸으로 찍어 한 장에 모은다(열 가지, 20초). `SHOT_ONLY`로 몇 줄만 찍을 수 있다 |
| `i18n.py` | 스크립트에서 한국어 문장을 뽑아 번역 파일(`locale/*.po`)을 맞추고 자리표시, 줄바꿈, 빈 번역, 남은 한글, 글꼴에 없는 글자를 검사한다. 게임이 읽는 묶음(`locale/book.bin`)과, 쓰인 글자만 남긴 한자 글꼴도 만든다. 쓰는 법은 파일 머리말 |
| `web_check.py` | 웹 빌드를 이 컴퓨터에서 뽑고(`build <폴더>`) 브라우저로 볼 수 있게 띄운다(`serve <폴더> --port 8933`). 배포하지 않는다. 소리가 나지 않는 빌드가 기본이다 |
| `web_files.py` | 웹 빌드 옆에 배경음악과 방 그림을 놓는다. 웹에서는 둘을 게임 데이터에 넣지 않고 필요할 때 받는다. `--zip <파일>`을 주면 itch.io에 올릴 묶음까지 만든다 |
| `sfx_day.py` | 밝은 방의 효과음을 짓는다(2분쯤). 누구나 받는 묶음(`fx.mp3`)과 두 시험판에서만 받는 묶음 셋(`line.mp3`, `cut.mp3`, `thread.mp3`)이 나온다. 다시 지어도 같은 파일이 나온다. 소리의 재료는 `sfx_kit.py`, 지하철 시험판의 소리는 `sfx_cut.py`, 최종 보스전의 소리는 `sfx_final.py` 에 있다. `--pack day_cut,day_line` 처럼 묶음을 고르면 그것만 1분쯤에 다시 짓는다. `sfx_kit.py` 를 고쳤으면 모두 다시 짓는다. `--check` 는 지은 묶음이 예전 소리와 같은 크기로 들리는지 재고(`sfx_level.py --check` 에도 들어 있다), `--table` 은 소리마다 견준 표를 적고, `--wav <폴더>` 는 하나씩 풀어 놓는다. 다시 지은 뒤에는 `--import` 를 한 번 돌린다 |
| `ear.py` | 소리가 사람의 귀에 얼마나 크게 들리는지 어림한다. 홀로 들을 때의 크기와, 배경음악 위로 도드라지는 만큼을 따로 잰다. `sfx_day.py` 가 불러 쓴다 |
| `sfx_map.py` | 소리마다의 모양을 재고, 소리끼리 얼마나 다르게 들리는지와 요원의 총과 얼마나 닮았는지를 낸다. 소리를 더하거나 고치면 이것부터 본다. `--pairs` 는 가까운 짝을, `--fight` 는 싸움 한복판에서 얼마나 살아남는지를, `--sheet` 와 `--plan` 은 그림을 낸다. `--check` 는 맞힌 소리가 빗나간 소리보다 큰지 같은 크기의 차례까지 보며, lint 에 들어 있다 |
| `sfx_heard.py` | 두 시험판의 하니스가 남긴 기록(`--ears`)을 곡과 함께 다시 섞어, 소리마다 다른 소리에 덮이지 않고 얼마나 들리는지를 잰다. `--only` 에 이름을 주면 난 때마다 한 줄씩 적는다 |
| `day_mix.py` | 밝은 방 한 판을 창도 스피커도 없이 돌려 그림과 섞인 소리를 받는다. `film <폴더> <방:번호> [--old]` 는 영상으로 남기고, `same <방:번호> <기준.wav>` 는 예전 효과음으로 돌린 소리가 예전 녹음과 표본까지 같은지 보고, `count` 는 소리마다 1분에 몇 번 나는지 센다 |
| `cut_play.py`, `final_play.py` | 두 시험판을 봇으로 해 본다. `check` 는 여러 판을 돌려 끝까지 가는지 보고, `log` 는 무슨 일이 언제 있었는지 적고, `pics` 는 그림을 찍는다. `log` 에 `--ears <파일>` 을 주면 난 소리를 모두 적는다(`tools/Ears.gd`). `movie <이름> <하는 법>` 은 게임이 실제로 섞은 소리를 그림과 함께 남긴다. 스피커로는 나지 않는다 |
| `load_order.py` | 스테이지에 처음 들어갈 때 스크립트를 읽는 순서를 `scripts/StageLoader.gd`에 다시 적는다. 스크립트를 새로 만들거나 지운 뒤에 한 번 돌린다 |
| `surface_tex.py`, `gen_grain.py`, `gen_fx_noise.py` | 셰이더가 쓰는 그림을 만든다. 차례로 콘크리트의 결, 배경의 알갱이와 얼룩, 이펙트의 잡음이다 |
| `ui_audit.py` | `UI_AUDIT=1`로 찍은 화면에서 글자와 바탕의 대비를 재고, 초점이 닿지 못하는 단추를 알린다 |
| `hidden_desktop.py` | 그림이 필요한 실행을 보이지 않는 별도 데스크톱에서 띄운다. 창모드 Godot은 반드시 이것으로 실행한다 |
| MapDump (`tools/map_dump.tscn`) | 전 라우트, 전 방의 배치 자료를 키 순서까지 텍스트로 적는다(헤드리스, 1초). `MAP_DUMP_OUT=<폴더>`로 전과 후를 떠서 `map_shots.py tracediff <전> <후>`로 비교한다. 배치 파일을 옮기거나 한 맵만 고쳤을 때 다른 맵이 안 바뀌었는지 확인한다 |
| `map_shots.py diff / tracediff / sheet` | 두 폴더 비교(다르면 종료 코드 1), 한눈에 보는 묶음 그림 |

나누는 수(`--shards`)와 대상(`--only`, 이펙트는 `FX_ACTS`)은 기준과 비교본이 같아야 한다(셰이더 TIME이 촬영 순서를 탄다). 궤적은 그 조건을 `_run.json`에 적어 두고, 다르면 `tracediff`가 비교를 거절한다.
한 프로세스가 여러 방을 차례로 돌리므로, 앞에 돈 방의 움직임이 달라지면 손대지 않은 뒷방도 한두 틱 어긋난다. 그런 방은 전과 후의 코드에서
`--only <그 방> --shards 1`로 따로 돌려 견준다. 혼자 돌려도 다르면 그 방이 정말 달라진 것이다.

## 자동 탐지기 (헤드리스 · 종료 코드 연동)

| 도구 | 실행 | 잡는 것 |
|---|---|---|
| InvariantSweep | `godot --headless --path . tools/invariant_sweep.tscn` | 런 상태 불변식 12항목: 전 스테이지 사망 불변식(막 시작·기록 절단·풀 보존·hp 복원) · 14-1 제자리 예외 · 처리 4종 그리디 완주 풀 하한 · 실효 최대 HP ≥ 2 · 런 직렬화 왕복 · 오버레이 pause/time_scale 복원 · 적 배치 규칙(발밑, 겹침, 출발점과의 거리, 한 화면 인원, 관문 구역, 매복이 화면 안에서 예고되는가. 규칙은 `tools/PlacementRules.gd`, 이유는 `docs/design/encounters.md`) |
| TrapSweep | `godot --headless --path . tools/trap_sweep.tscn` | 전 라우트·전 방 포탑 사선 vs 플랫폼 기하(탄이 발판에 먹혀 죽는 배치) |
| BootSweep | `godot --headless --path . tools/boot_sweep.tscn` | 전 라우트 × 전 방(61맵) 실제 Stage 인스턴스화 · 맵 구성 붕괴/스폰 크래시/플레이어 미생성 감시 |
| RuleSmoke | `godot --headless --path . --audio-driver Dummy tools/rule_smoke.tscn` | 실플레이 규칙 3종 실인스턴스 단언: 저격 조준 고정(비키면 빗나감·제자리 명중·사거리 600·거치대 하향 사각) · 도전방(피격 -5s·비상등·시간 초과 = 조명 복구+방 계속+프리미엄 없음) · 방류구(판정 = 플랜지 입구부터·하우징 z) · 이동 발판 탑승(수평 흔들림 0 · 수직 접지 유지) · ⑩ 14-1 P1 순차 가동·덮개 창·P2 단순화(09-11) · ⑪ 타이틀 pause 안전망(09-11) · ⑫ 매복(예고 0.85초, 한 번만, 이야기 모드 제외) · ⑦ 끝 SENTINEL 3페이즈 복원 + 4페이즈(재점화) 복원(09-11), ⑱ 하던 판 내려놓기(연습장과 검증 직행과 결말 미리보기에 다녀온 뒤의 이어하기, 저장 파일, 회차를 넘는 기록), ⑲ 결말 기록(미리보기는 남기지 않고 진짜 완주는 남긴다), ⑳ 느려지는 연출(여섯 가지를 둘씩 겹쳐도 속도가 돌아오고 큰 박자가 잘리지 않는다), ⑥ 끝 쓰러지는 사이의 일(박자의 길이, 출구와 마지막 적과 보스와 레벨업 카드) · 전체 목록 = RuleSmoke.gd 머리 주석 |
| SentinelAudit | `godot --headless --path . --audio-driver Dummy tools/sentinel_audit.tscn` (옵션 `AUDIT_BUILDS=standard,weak,base` 기본 standard,base · `AUDIT_CASES=A,B,C,D,E` · `AUDIT_VERBOSE=1` · `AUDIT_TIME_SCALE=1.0` · `AUDIT_TIME_CAP=120` · `AUDIT_STARTS=8`(`tools/AuditRuns.gd`)) | SENTINEL 2차 리워크(위협 밀도) 지표 5종 + 불변식 8종을 실제 Stage·실탄 경로로 측정: ① 회피 안 하는 봇 피해/분 + 출처 분해(폭탄·불·열 방출·접촉·김·미사일·자폭·급습·증원·시설) ② 회피 봇 딜 가동률(전체·P1·스윕 구간) ③ 분당 강제 회피 ④ 자폭 전 패턴·기믹 노출 카운트 + 증원 유효성 ⑤ 자폭 치명성 8시나리오(지면·중층·상층·데크 2단·대시 도주·3단 등반·급습 제자리/대시) · 격파 시간(빌드별 밴드 · 결과) · 불변식 floor_hold·purge_deadlock(런 폴링 + 케이스 E 결정적 프로브)·hidden_invuln(프로브 피해는 hp·_heat 원복 · probe_net_dmg == 0 검산)·story_simple·geometry_eq·grep_purge·flash_rate·restore4. 계약 시그널·필드가 없으면 SKIP(미계측) · ① 필수 출처는 체류 시간 게이트(부족하면 SKIP "체류 부족") · ② 가동률 = "기하 사격 가능 ∧ 봇이 방아쇠를 쥔 프레임"(회피 봇은 사람처럼 이동·점프·회피 중에도 보스가 사거리·시야 안이면 쏜다 · 부채꼴 반각은 multishot 티어 0/10°/20°) · 상한 + 하한(0.10 · fire_ratio 0.08 · 봇 무능 검출) ③ forced는 목표 도달 시 확정(aborted 별도 · 불 이탈은 "불 밖에 섰다"가 도달) · 회피 봇 내비 = 발판 그래프 최단 경로 + 가장자리 점프 + 발판 단위 사격 자리(히스테리시스) · base 변형은 봇 런 캡 ×1.5(기본 180s)이고 격파 실패 시 미도달 페이즈의 노출·증원 항목은 FAIL 대신 SKIP(가동률·forced/min·P1 노출은 그대로 FAIL) · 종료 코드 0/1/2(감시견 = builds×cases 예산 + 120s · 발화 시 그때까지 요약 출력 · `AUDIT_BUILDS`에 weak를 더하면 봇 런 2개분(2×time_cap) 늘어나므로 개발 루프에선 `AUDIT_TIME_CAP`을 줄인다). 새 `class_name`(FirePatch)이 추가됐으면 `godot --headless --path . --import` 1회 선행 |
| RivalAudit | `godot --headless --path . --audio-driver Dummy tools/rival_audit.tscn` (옵션 `AUDIT_BUILDS=standard,weak,base` 기본 standard,base · `AUDIT_CASES=A,B,C,D,E,F,I` · `AUDIT_VERBOSE=1` · `AUDIT_TIME_SCALE=1.0` · `AUDIT_TIME_CAP=150` · `AUDIT_STARTS=8`(`tools/AuditRuns.gd`) · `AUDIT_P3_NEAR=1` · `AUDIT_LOG_FILE=<path>`) | 14-1 라이벌 3차 리워크(위협 밀도) 지표 6종 + 불변식 12종을 실제 Stage·실탄 경로로 측정: A ① 회피 안 하는 더미(표적 hp 999 · 페이즈별 앵커) 피해/분 + 출처 분해(방전·드론 폭탄·포탄·불·스윕 전연/잔류/두 번째 벽·빔·파문·5연·잔해·캠핑 가시·접촉) · B ② 회피 봇 딜 가동률(전체·P1·P2·P3) · C ③ 분당 강제 회피 · D ④ 패턴 노출 카운트(spec §11.8 · 판정 rect 안 체류 ≥ 1프레임 또는 피격) · E ⑤ 증원·포탑·스윕 정의(§11.7 · 데크 드론 가동률·장판 점유율·틈 폭·밴드 추종·코어 격파 반응) · F 격파 시간 밴드(WARN) · I 불변식(grep_purge · retracted_silent · hidden_invuln · floor_hold · beam_fair · geometry_eq · dash_meet · sliver · erase_guard · front_wall_span · deferred_spawn · restart_phases). 계약 시그널·필드가 없으면 SKIP(미계측) · 제자리 더미가 구조적으로 못 보는 출처는 위치 트리거 프로브로 측정한다(스윕 잔류·두 번째 벽 = 밴드가 정해진 뒤 층을 비켜 전연을 보내고 지나간 자리로 내려 꽂기 · 빔·파문 = 매 프레임 invuln 0 + 캠핑 타이머 정지 · 잔해 = 예고된 낙하선으로 걸어 들어가기) · 종료 코드 0/1/2(감시견 = builds×cases 예산 + 150s). 새 `class_name`(RivalDeckDischarge · RivalMortar · RivalGazeBeam · P3ErasedPlatform)이 추가됐으면 `godot --headless --path . --import` 1회 선행 |
| text_lint | `python tools/text_lint.py` | em dash(U+2014) 재유입(ERROR) · en dash(WARN) · .gd 문자열 내 노출 금지 조어(격벽·실체화·사선·벽감·차폐) |
| spawn_lint | `python tools/spawn_lint.py` | add_child 후 global_position 대입에 reset_physics_interpolation 누락(원점 잔상 함정) |
| name_lint | `python tools/name_lint.py` | 옮기거나 지운 이름을 부르는 자리(`GameState.옮긴상수`, `has_method("없는함수")`). 임포트로는 드러나지 않는다. 이름을 옮겼거나 브랜치를 합쳤으면 돌린다 |
| LoadAll | `godot --headless --path . --audio-driver Dummy tools/load_all.tscn` | 모든 스크립트를 불러 컴파일 오류를 찾는다. 바뀐 함수의 인자 수, 상위 클래스와 겹친 상수 이름처럼 임포트가 알려 주지 않는 것 |

## 촬영·계측 하니스

| 도구 | 실행 | 용도 |
|---|---|---|
| VerifyShots | `python tools/hidden_desktop.py --timeout 200 --env VERIFY_ONLY=id1,id2 --env APPDATA=<저장 폴더> -- --path . --audio-driver Dummy --windowed --resolution 1280x720 tools/verify_shots.tscn` | 갤러리용 스크린샷과 프레임 연사(그림은 `<저장 폴더>/Godot/app_userdata/Eyes on You/verify_shots`) |
| BotRunner | `scenes/bot_runner.tscn` (헤드리스 가능) | 빌드×맵 자동 주파 계측([BOT] 지표) |
| BossTimeBench | `godot --headless --path . tools/boss_time_bench.tscn` | SENTINEL 격파 시간 **모델치**(고정 화력 4변형 + 표준 17픽 살보 0.30s × [2,2,3,2,2] +16). 하한이 아니다(09-11 정정): 살보 모델 ≈ 7 DPS인데 같은 빌드 제자리 봇 실탄은 3배 넘게 깎는다 · 표준 빌드 실제 하한은 SentinelAudit ① 제자리 런의 first_sd·kill 시각. 모델 교체(배기 폐지)로 08-25 기록과 비교 불가 |
| ChainShotter | `scenes/chain_shotter.tscn` | 방 체인 배경 촬영 |

## 편집 시점 감지 (자동)

- `tools/hooks/dialogue_watch.py` (PostToolUse 훅): .gd 한국어 문자열 → 무맥락 대사 검수 상기 ·
  모든 편집의 em dash 재유입 경고 · .gd 문자열 금지 조어 경고.

## 규칙

- 창모드 Godot을 직접 실행하지 않는다. 사용자가 하던 일 위에 창이 뜬다. 그림이 필요하면
  `python tools/hidden_desktop.py --env KEY=VALUE -- --path . <장면>`으로 실행한다(known_issues 2026-12-22).
- 보스 감사로 전과 후를 견줄 때는 고치기 전 커밋의 사본을 만들어 임포트하고, 지금의 감사 도구(`SentinelAudit.gd`, `RivalAudit.gd`,
  `AuditRuns.gd`, `qa.py`, `hidden_desktop.py`)를 옮겨 넣은 다음 두 곳에서 같은 명령을 돌린다. 한 판씩 견주지 않는다(known_issues 2026-12-23).
- 새 하니스/스모크 씬은 `_ready` 첫 줄에서 `GameState.persist_blocked = true` 의무
  (실사용자 세이브 오염 방지 · known_issues 2026-08-24).
- 헤드리스에서 시간 대기는 `create_timer`(게임 시간)로, 프레임 수 루프는 초기화 대기에만
  (known_issues 2026-08-25).
- 새 상태 규칙(불변식)이 생기면 InvariantSweep에 단언을 추가한다.
- 적이나 매복의 자리를 옮기면 `python tools/qa.py --only inv,trap` 을 돌리고 `python tools/fun_probe.py` 로 그 방을 잰다.
- 새 `class_name` 스크립트(예: scripts/FirePatch.gd)를 추가했으면 하니스 실행 전에
  `godot --headless --path . --import`를 1회 돌린다(전역 클래스 캐시 갱신 · known_issues 220~224).
  하니스 자신은 `class_name`을 두지 않는다(보조 클래스는 내부 `class`).
- 하니스를 직접 실행할 때는 동시에 하나만 실행한다(user:// 공유 · 설정·프로필 저장 간섭 · known_issues 2026-08-19).
  동시에 돌리려면 실행마다 `APPDATA`를 다른 폴더로 준다(`tools/qa.py`가 하는 방식).
