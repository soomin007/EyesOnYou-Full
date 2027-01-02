# 배경과 인물 그리는 법

방마다 다른 그림을 메시로 그린다. 무엇을 그릴지(색, 빛, 대표 물건)는 `docs/design/art_direction.md`가 정하고, 이 문서는 어떻게 그리는지와 지켜야 할 약속을 적는다. 요원과 적과 보스는 맨 아래 "인물 그리는 법"에 따로 적었다.
그림마다 결이 달라지지 않게 맞추는 기준과 재는 법은 [`art_style.md`](art_style.md) 에 있다. 새 그림을 그리기 전에 먼저 읽는다.

## 구조

| 파일 | 하는 일 |
|---|---|
| `scripts/gfx/RoomArt.gd` | 방을 계열 파일에 배정한다. 맡은 곳이 없는 방은 단색으로 자리만 보이고, 부팅 스윕이 실패로 알린다. |
| `scripts/gfx/RoomCtx.gd` | 방 정보. `c.layer(시차, 공기색, 안개)`로 붓을 만들고 `c.span(시차)`로 화면에 보일 수 있는 범위를 얻는다. `c.rng`는 방마다 고정된 난수다. |
| `scripts/gfx/MeshPainter.gd` | 붓. 사각형, 그라디언트, 다각형, 선, 전선, 빛, 글씨를 메시 한 장에 모은다. |
| `scripts/gfx/BackdropProps.gd` | 소품. 배관, 덕트, 트러스, 벽, 문, 창, 등, 상자, 선반, 서버, 탱크, 표지판 등. 두 계열 이상이 쓸 것만 넣는다. |
| `scripts/gfx/MachineProps.gd` | 큰 설비와 탈것. 환풍기, 펌프, 변압기, 배전반, 조작대, 화면 벽, 뒤쪽 통로, 계단, 크레인, 투광등, 카메라, 철탑, 접시 안테나, 차 등. |
| `scripts/gfx/TerrainSkin.gd` | 바닥, 발판, 끝벽. 밟는 윗면의 밝은 선은 여기서만 그린다. |
| `scripts/gfx/FxLight.gd` | 폭발, 총구, 전기의 빛을 모아 셰이더에 넘긴다. |
| `scripts/gfx/SkyKit.gd` | 바깥 맵의 하늘, 구름, 먼 도시, SILO-7 단지. |
| `scripts/gfx/StageProps.gd` | 플레이에 쓰는 물건(출구 문). 출구 문은 자동으로 그려지니 방 그림에서 또 그리지 않는다. |
| `scripts/gfx/rooms/*.gd` | 계열별 방 그림. `build(c)`가 방을 알아보면 그리고 `true`를 돌려준다. |

본보기는 `rooms/Outskirts.gd`의 `back_alley`(바깥 가로), `rooftops`(바깥 세로), `rooms/Waterworks.gd`의 `pump_station`(긴 실내)과 `sewer_junction`(세로 실내), `rooms/Underground.gd`의 `subway_tracks`(실내)이다. 새 방을 그리기 전에 가까운 것 둘을 먼저 읽는다.

벽에 구멍을 내고 뒤 층을 보여 줄 때는 구멍 자리를 비워 벽을 나눠 그리고, 뒤 층의 x는 `x - (x - c.anchor.x) * 시차`로 옮겨 구멍과 맞춘다(`Waterworks._par`).
세로로 흘러내린 자국이나 빛바랜 자리는 네모난 티가 나지 않게 양옆이 옅어지는 도형으로 그린다(`Waterworks._streak`). 가로로 긴 면에 `GRAIN_GRIME`을 세게 쓰면 골판처럼 보이므로 0.4 이하로 쓴다.

## 있는 소품 보기

`python tools/hidden_desktop.py --env SHEET_OUT=<폴더> -- --path . --audio-driver Dummy --windowed --resolution 1280x720 tools/gfx_sheet.tscn`을 돌리면 이름이 적힌 목록 그림 다섯 장(props_0~4.png)이 나온다. 새 소품을 만들기 전에 먼저 본다.

셰이더가 움직여 주는 것이 있다. 노드나 트윈 없이 방이 살아 보이게 할 때 쓴다.

- 빛: `begin_light(종류, 위상)`. STEADY 늘 켜짐, PULSE 느린 맥동, LED 표시등, FAULTY 낡은 형광등, ROTATE 도는 경광등, SPARK 합선 불꽃.
- `fan(자리, 반지름, 색, 초당 바퀴 수)`: 도는 날개. `MachineProps.big_fan`이 틀까지 그려 준다.
- `wisp(자리, 가로, 세로, 색, 위상)`: 피어오르는 김과 연기, 바닥 안개. `begin_light` 안에서 쓰면 빛을 받은 김이 된다.

`glow`, `glint`, `disc`, `oval`은 사각형 하나라 크기와 상관없이 가볍다. 다만 겹쳐 칠하는 면적은 크기만큼 든다.

## 폭발과 총구의 빛, 콘크리트의 결

폭발이나 총구의 빛은 벽과 바닥, 발판, 인물을 함께 비춘다. 한 화면에 여섯 개까지 켜지고, 넘치면 세고 가까운 것부터 남는다.

- 이펙트(`FxLayer`)로 띄운 폭발과 불꽃, 전기는 따로 할 일이 없다. `scripts/gfx/FxLight.gd`의 `OF`에 적힌 색과 세기로 저절로 빛난다. 새 이펙트 종류를 만들면 여기에 한 줄을 더한다.
- 이펙트를 거치지 않는 빛은 직접 켠다. 한 번 번쩍이면 `FxLight.flash(자리, 색, 세기, 거리)`, 계속 타는 불처럼 이어지면 매 프레임 `FxLight.hold(...)`를 부른다.
- 새 셰이더로 그린 물건도 빛을 받게 하려면 `assets/shaders/fx_light.gdshaderinc`를 끼우고 `fx_light(세계 자리, 법선, 감싸는 정도)`를 색에 곱해 더한다.
- 화면 효과를 줄이는 설정을 켜면 세기가 35%로 내려간다. 그 처리는 `FxLight.commit` 안에 있으니 부르는 쪽에서는 신경 쓰지 않는다.

`GRAIN_CONCRETE`로 칠한 면은 `assets/fx/concrete.png`의 알갱이와 기포 자국, 흙손 자국이 얹힌다. 게임의 512px이 그림 한 장이고, 기울기로 요철까지 셈하므로 빛이 스치면 결이 드러난다. 그림은 `python tools/surface_tex.py`로 다시 만든다. 터치 기기에서는 무게를 줄이려고 요철 계산을 끈다(`MeshPainter.material_for`의 `plain`).

## 층 순서

| 이름 | z | 내용 |
|---|---|---|
| ArtSky 또는 ArtFar | -20 | 먼 층. 시차 1.0에서 0.3까지 한 메시에 먼 것부터 그린다. |
| ArtWall | -13 또는 -12 | 가까운 벽과 벽에 붙은 물건. 시차 0. |
| ArtProps | -11 | 벽 앞 물건, 등. 시차 0. |
| ArtGround | 0 | 바닥, 발판, 끝벽. 시차 0. |
| ArtFront | 12 | 화면 맨 아래에 걸치는 어두운 앞쪽 실루엣. 시차 -0.15에서 -0.3. 바닥선(gy)보다 100 이상 아래에만 둔다. |

가로 맵에서 카메라는 바닥이 y = gy, 화면 아래 끝이 gy + 200이다. 뛰면 위로 200쯤 올라가므로 y = -260까지 비지 않게 그린다. 세로 맵은 월드 전체 높이를 채운다.
바닥에 단이 있는 방은 `Escapes.floor_runs(c)`가 딛는 바닥을 왼쪽부터 늘어놓아 준다. `camera_steps`를 켠 방에서는 화면 아래 끝이 딛고 선 단의 윗면 + 200을 따라간다. 카메라가 오르내리면 시차가 있는 층은 덜 따라오므로, 그 층에서 어떤 단의 바닥에 세울 물건은 `(c.gy - 단의 윗면) * 시차`만큼 아래로 옮겨 그린다(`Escapes.open_doors`).

## 약속

1. 밟을 수 있는 것에만 `TerrainSkin.lip`의 밝은 윗선이 있다. 배경 물건의 윗면을 그 밝기로 그리지 않는다.
2. 발판 판정은 `pos`가 중심, 높이 24, 윗면이 `pos.y - 12`다. 발판은 통과할 수 있으므로 받침은 뒤가 비쳐 보이거나(비계, 까치발) 어둡게 그린다. 바닥과 발판을 빠뜨리면 밟는 자리가 안 보인다. 레이아웃의 `platforms`를 전부 그린다.
3. 레이아웃의 다른 장치(셔터, 컨베이어, 증기구, 대피 칸, 부서지는 엄폐물 등)는 Stage가 그린다. 배경이 그 자리에 비슷한 물건을 그려 헷갈리게 하지 않는다. 장치 좌표를 읽어 주변을 맞춰 그리는 것은 좋다.
4. 전역 난수(`randf`, `randi`, `shuffle`)를 쓰지 않는다. `c.rng`만 쓴다. 봇 플레이 재현이 깨진다.
5. 같은 간격의 세로줄을 만들지 않는다. 기둥, 판 이음매, 창살 묶음은 폭과 간격을 섞는다.
6. 등(빛)은 물건이 있는 자리에서 나온다. 빛줄기만 떠 있지 않게 한다. 노드와 트윈을 만들지 않는다. 방 그림은 메시로만 저장되어 다시 시도할 때 그대로 붙으므로, 직접 만든 노드는 두 번째부터 사라진다.
7. 신호색(시안 표식, 라이벌 보라, 위험 빨강과 주황, 요원의 탄 노랑, 적의 탄 진한 분홍, 대시 하늘색, 경험치 초록)을 배경의 큰 면적에 쓰지 않는다.
8. 글씨는 `p.text(자리, 글, 크기, 색, 정렬, 자간, 굵기, 벗겨짐)`으로 쓴다. 벽에 칠한 글씨는 벗겨짐을 0.35~0.75로, 간판과 표지는 0으로 둔다. 글씨를 쓸 때마다 메시가 한 번 끊기므로 한 층에 열 개까지만 쓰고, 이어서 쓰는 글씨는 붙여서 부른다. 화면 속 글씨에 가운데 점을 쓰지 않고 줄을 나눈다. 새 한국어 문장은 대사 검수를 거쳐 넣는다. 숫자와 기호(구역 번호)는 괜찮다.
9. 인물이 움직이는 띠(바닥에서 위로 150, 발판 위 100)는 가장 차분하게 둔다. 작은 무늬를 몰아넣지 않는다.
10. 단품으로 띄엄띄엄 놓인 상자는 부술 수 있는 물건으로, 높이가 제각각인 서버는 밤 빌딩으로 읽힌다(이미 지적된 것). 상자는 무리 지어 어둡게, 서버는 같은 높이로 붙여 세운다.

## 예산과 확인

- 만드는 시간 20 ms(데스크톱, `tools/art_time.tscn`, 넓은 방은 35 ms까지), 정점 7만 개, 겹쳐 칠한 면적 7배 이하. 휴대폰은 대여섯 배 느리므로 방을 옮길 때 멈칫하는 시간이 된다. 화면 전체를 덮는 반투명 층은 세 장까지만.
- 셰이더를 새로 만들거나 이미 있는 셰이더를 다른 방식(사각형, 메시, 메시 묶음, 선)으로 그리기 시작하면 `scripts/gfx/ShaderWarm.gd`의 목록에 적는다. 웹에서는 처음 그리는 순간에 0.02초에서 0.35초를 멈추는데, 목록에 있으면 그 시간이 로딩 화면 뒤로 간다.
- 밝기는 인물이 다니는 띠(화면 y 110~520)에서 중앙값 26~40, 12 이하인 어두운 면적 15% 이하로 맞춘다.
- 방의 발판과 장치 좌표는 `python tools/hidden_desktop.py --env SHOT_ONLY=route_cooling:1 -- --headless --path . --audio-driver Dummy tools/layout_dump.tscn`으로 짧게 뽑는다.
- 창이 뜨는 실행은 반드시 `tools/hidden_desktop.py`나 `tools/map_shots.py`로만 한다. 직접 띄우면 사용자 화면 위에 창이 뜬다.

```
python tools/hidden_desktop.py --timeout 100 -- --headless --path . --import
python tools/map_shots.py run <폴더> --only route_back_alley,route_server_hall:1 --shards 2 --no-hud
python tools/map_shots.py run <폴더> --only route_server_hall:1 --shards 1 --act 4        # 라이벌 색조
python tools/map_shots.py perf <파일.json> --only route_back_alley --shards 1
python tools/hidden_desktop.py --timeout 60 --env SHOT_ONLY=route_back_alley -- --headless --path . --audio-driver Dummy tools/art_time.tscn
```

## 3D 로 지어 구운 방

훈련장과 막 1의 방, 그리고 막 2부터 차례로 바꾸는 방은 메시로 그리지 않고 3D 로 지어 빛까지 계산한 그림을 쓴다. 어느 방이 바뀌었는지는 `baked_rooms.md` 의 표에 있다. 환경 변수 `EOY_TEX=0` 을 주면 모두 예전 그림으로 나온다(웹에서는 주소 끝에 `?tex=0`). 판정과 배치 자료는 어느 쪽이든 같은 것을 읽는다.
방을 새로 짓는 사람은 `baked_rooms.md`를 먼저 읽는다. 무엇을 어떤 함수로 짓는지와 합격 기준이 거기에 있다. 여기에는 도구와 비용, 색과 빛에서 지킬 것을 적는다.

| 파일 | 하는 일 |
|---|---|
| `tools/bake/rooms/<방>.gd` | 방 하나를 코드로 짓는다. `setting()`이 카메라와 안개를, `zones()`가 자리마다의 해상도와 초점을, `beams()`가 빛줄기를, `rig()`와 `spots()`가 움직이는 것을 적는다. |
| `tools/bake/rooms/<방>.look.json` | 노출, 색, 눈부심, 바닥 가라앉히기 같은 현상 값. 다시 굽지 않고 바꿀 수 있다. |
| `tools/bake/Kit.gd` | 도형과 얼룩과 등을 모으고, 앞면 그림과 옆면으로 나누는 상자(`mass`, `card`, `fold`). |
| `tools/bake/Parts.gd`, `Devices.gd` | 부품(바닥, 가시 도랑, 바닥 아래, 기둥, 관, 등)과 붙박이 장치(나가는 문, 셔터, 벽감). |
| `tools/bake/gl/*.comp`, `Tracer.gd`, `Bake.gd` | 광선을 쏘아 빛을 모으는 계산 셰이더와 그것을 부르는 쪽. `matter.comp`가 재질, `shape.comp`가 도형이다. |
| `tools/bake/Sill.gd` | 방을 다 지은 뒤 바닥과 발판의 앞 끝을 앞으로 내고, 요원의 줄에 걸친 기둥과 받침을 뒤로 물린다. 규칙은 [`art_style.md`](art_style.md)의 "입체와 판정"에 있다. |
| `tools/bake/stance.py` | 발이 놓이는 자리와 요원의 줄에 걸친 것을 굽기 전에 잰다. |
| `tools/bake/bake.py` | 굽고 보고 재고 묶는 명령. 그리는 차례도 여기서 깊이와 겹침을 보고 푼다. |
| `assets/baked/rooms/<방>.room` | 싸 놓은 판과 자리표. 방마다 파일 하나다. |
| `scripts/gfx/BakedRoom.gd`, `assets/shaders/baked.gdshader` | 꼭짓점마다 제 깊이의 시차로 옮기고, 움직이는 것을 붙이고, 폭발 빛과 발밑 그림자를 얹는다. |

```
export BAKE_RAW=<내 폴더>                                                 # 날것을 두는 곳. 저장소 밖에 사람마다 따로 둔다
python tools/bake/bake.py shoot freight_lift_0 --res 0.5 --spp 0.2       # 미리 보기
python tools/bake/bake.py view  freight_lift_0 <그림.jpg> --cam "640,440;1270,386" --zoom 0.625
python tools/bake/bake.py shoot freight_lift_0                           # 본 해상도. --only near,low 처럼 자리를 나눠 구울 수도 있다
python tools/bake/bake.py pack  freight_lift_0                           # .room 하나로 묶는다. --import 는 돌리지 않아도 된다
python tools/bake/bake.py truth freight_lift_0                           # 카메라 다섯 자리에서 한 번에 쏜 정답 그림
python tools/bake/bake.py match freight_lift_0                           # 게임 화면의 모서리가 정답과 몇 px 다른지 잰다
python tools/bake/bake.py check freight_lift_0                           # 방을 훑으며 깊이가 틀린 데와 틈을 찾는다
python tools/bake/bake.py seams freight_lift_0                           # 게임 화면에서 벌어진 이음매를 찾는다
```

블렌더를 쓰지 않고 광선 추적기를 직접 만든 까닭은 세 가지다. 그림마다 화소에서 광선을 쏘므로 앞의 물건에 가린 자리까지 온전한 그림이 나오고, 2600px 짜리 긴 방도 이음매 없이 이어지고, 등이 넓을 때의 부드러운 그림자와 튕긴 빛이 실시간 근사보다 정확하다.

비용은 이 방에서 재면 파일 2.0 MB, 그래픽 메모리 93 MB(폰은 그 4분의 1), 그리기 182번, 겹침 5.8배다. 옛 그림은 그리기 158번, 겹침 5.0배다. GPU 시간은 다섯 번 재어 가운뎃값을 본다. 720p 에서 옛 그림은 0.40ms, 새 그림은 0.43ms 였다.

지킬 것:

1. 요원의 키(56px)와 바닥 윗면의 띠(59px)가 거의 겹친다. 바닥이 밝으면 다리가 묻히므로 `look.json`의 `shade`와 `knee`로 앞쪽을 가라앉힌다.
2. 밟는 끝은 칠의 색으로 알린다. 움직이는 발판은 앞 모서리 전체가 안전 노랑이고 양 끝에 노랑과 검정 빗금판이 있다. 움직이지 않는 바닥과 발판은 앞 모서리에 바랜 흰 칠을 두른다.
   노랑은 움직이는 것과 그 레일의 끝에만 쓴다. 두 칠에는 빛을 되쏘는 몫(`b.z`)을 섞어 등이 닿지 않는 데서도 읽히게 한다.
3. 밟을 수 없는 것에는 평평한 윗면을 보이지 않는다. 레일은 형강이 아니라 가는 봉 두 줄로 짓고, 봉과 난간은 빛을 먹는 검은색(`DULL`, `railing`의 `dull`)으로 둔다.
   형강을 검게만 칠한 것은 그래도 발판으로 읽혔다. 무릎 높이의 굵은 다리도 세우지 않는다. 등 바로 밑에 있는 보나 상자의 윗면은 `grease`로 검게 한다.
4. 빛줄기는 `beams()`에 등마다 적는다. `order`의 깊이는 빛이 닿는 벽보다 뒤로 둔다. 앞에 두면 카메라가 움직일 때 빛 웅덩이와 어긋난다.
   등 앞에 선 물건까지 뿌옇게 덮이면 `"behind": z`를 적는다. 그 깊이보다 앞의 것은 보지 않고 그늘만 셈한다. 숲에 고인 안개처럼 넓은 빛의 테두리가
   드러나면 `"soft": [위, 아래, 양옆]`으로 지워 가는 길이를 늘린다(적지 않으면 10, 26, 30).
5. 움직이는 것의 원점(`spots()`와 `rig()`의 `at`)은 3D 의 제자리로 적는다. 원근 때문에 보이는 자리가 달라지는 것은 셰이더가 맡는다.
6. 칠과 콘크리트의 무늬는 2px 보다 잘게 넣지 않는다. 화소 하나짜리 무늬는 큰 화면에서 소금을 뿌린 것처럼 보인다.
7. 인물 뒤의 먼 풍경은 `look.json`의 `mist`로 아래로 갈수록 흐리고 어둡게 한다. 위에서 내려오는 빛줄기를 밝게 두고 아래를 가라앉혀야
   인물과 탄과 불꽃이 함께 산다. 이 방의 인물 띠(화면 y 110~520) 밝기 가운뎃값은 36~52로, 메시로 그린 방의 기준(26~40)보다 밝다.
8. 방 전체가 어둡다고 등을 더 켜지 않는다. `look.json`의 `open`을 1보다 조금 작게 하면(이 방은 0.89) 밝은 데는 그대로 두고 그늘만 열린다.
9. 등은 깜빡이지 않는다. 고인 빛이 그림에 구워져 있어서 등만 꺼지면 빛이 까닭 없이 남는다.
10. 막 4와 막 5에서 Stage 가 얹던 보랏빛은 이제 구운 방에는 얹지 않는다(2026-12-24). 미리 보기에서 잿빛이면 게임에서도 잿빛이다. `white`의 초록을 올려 상쇄하던 옛 방법을 쓰지 않는다. 그 방법은 색을 얹지 않는 스토리 모드에서 방을 푸르스름하게 만든다.

### 배경을 가라앉히기

구운 배경은 벽돌의 줄눈과 창살까지 또렷해서 그대로 두면 적과 발판이 묻힌다. 게임은 뒤로 18px 넘게 물러난 면을 둘레의 평균색 쪽으로 45% 당기고,
밝은 곳을 누르고, 채도를 12% 뺀다(`baked.gdshader` 의 `settle`). 게임 면에 있는 발판의 앞면과 인물과 장치는 건드리지 않는다. 흐림을 쓰지 않은 것은
번진 그림이 초점이 나간 사진처럼 보였기 때문이고, 바탕색의 대비만 줄인 것은 거의 달라지지 않았기 때문이다.

둘레의 평균색은 `tools/bake/calm.py` 가 방마다 256 x 256 짜리 그림 하나에 깊이 넷으로 나누어 적는다. `roomfile.py gather` 가 방을 묶을 때 저절로 부른다.
세기는 설정의 접근성 탭에 있는 "배경 그림"의 또렷함으로 바꾼다. 100% 가 기본(`calm` 1), 150% 가 구운 그대로(0), 50% 가 가장 어둡고 흐린 것(2)이다.
시험할 때는 `EOY_CALM` 으로 값을 준다.

멀리 있는 불 켜진 창과 등도 함께 어두워진다. 봉쇄 구역에서는 화면에서 240 이던 창이 110 으로 줄어, 어둠이 덮이면 불빛으로 읽히지 않았다. 가라앉지 않는 것은 더해서 그리는 빛줄기뿐이다.
그래서 창 둘레의 안개를 `beams()` 에 한 겹 더 적어(`near` 와 `stop` 으로 창 앞의 얇은 층만 남긴다) 불빛의 번짐을 되살렸다(`blackout_0.gd` 의 `yard` 와 `car`).

평균색은 깊이 넷으로 나뉘어 있다. 뒤로 뻗은 바닥이나 비스듬한 벽이 그 경계를 지나면 두 칸의 색이 달라 금이 보일 수 있다. `calm.py` 는 묶을 때 그런 자리를 재어,
두 칸이 눈에 띄게 다르면 섞을 폭을 자리표의 `soft` 에 적는다. 셰이더(`calm_soft`)는 그 폭에서만 두 칸을 섞는다. `soft` 가 없는 방은 전과 똑같이 그려진다.
이 고침(2026-12-24, 함정 통로)보다 먼저 묶은 방에는 `soft` 가 없다. `python tools/bake/calm.py all` 을 돌리면 다시 굽지 않고 넣을 수 있다.

산만함은 두 가지로 잰다. 하나는 이웃한 점의 밝기(Lab 의 L)가 2 넘게 다른 점의 비율이고, 다른 하나는 인물의 대비를 그 둘레 잔무늬의 대비로 나눈 값이다.
옥상은 21.4% 에서 13.8% 로, 뒷골목은 20.0% 에서 10.9% 로 줄었고, 뒷골목의 인물이 두드러지는 정도는 5.5 에서 6.5 로 올랐다.
방법은 [시각적 혼란을 줄이는 법](https://gamedeveloper.com/design/how-to-reduce-visual-confusion-in-your-game)과
[Dead Cells 의 접근성 갱신](https://www.gamespress.com/Dead-Cells-Breaking-Barriers-Free-Update-Makes-Game-More-Accessible-to),
[INSIDE 의 조명](https://blog.playdead.com/articles/the_lighting_of_inside/lighting_of_inside.html)에서 가져왔다.

### 게임이 켜고 끄는 등

이야기를 따라 불이 켜지고 꺼지는 방이 있다(`cut_0` 의 하역장). 어둠을 덮었다 걷는 것으로는 벽에 고인 빛과 그림자가 생기지 않으므로, 그 등들이 켜진 모습을 한 벌 더 구워 평소의 그림 위에 얹는다.
게임은 켜진 등에 가까운 자리일수록 그 그림을 많이 비친다. 등이 모두 켜지면 셈으로 흉내 낸 빛이 아니라 그 등들로 비춘 그림이 그대로 보인다.
한 벌을 더 싸는 것은 자리를 많이 먹으므로 등이 닿는 데만 굽고, 평소와 달라지지 않는 자리는 `pack` 이 알아서 뺀다.

방 파일에는 다음을 적는다.

```gdscript
const BULBS: int = G.L0 | G.L1 | G.L2 | G.L3 | G.L4                                   # 켜고 끄는 등은 저마다 다른 빛 묶음에 둔다

func setting() -> Dictionary:
	return { ..., "lights": 0xFFFF & ~BULBS,                                           # 평소의 그림에서는 이 등들을 뺀다
		"again": {"x": [10670.0, 13200.0], "lights": BULBS, "scale": 0.78}}           # 한 벌 더 구울 자리와 켜는 등, 화질의 배율

func zones() -> Dictionary:
	return { ..., "lit": {"scale": 1.2, "spp": 96, "lights": 0xFFFF, "lit": true}}     # 켜진 등의 유리. 등이 켜진 모습에만 있다

func beams() -> Array:                                                                 # 등에서 내려오는 빛줄기에도 "lit": true 를 적는다
	return [{"name": "bulb0", ..., "fog_lights": G.L0, "lit": true}]

func rig() -> Dictionary:                                                              # x 는 왼쪽부터 적은 등의 자리, from 과 ramp 는 켜진 그림이 드러나기 시작하는 자리와 폭, reach 는 등 하나가 맡는 거리
	return { ..., "bulbs": {"x": LAMPS, "from": 10680.0, "ramp": 260.0, "reach": 300.0}}
```

게임에서는 `BakedRoom.live.bulbs(PackedFloat32Array([1.0, 0.4, 0.0, 0.0, 0.0]))` 처럼 왼쪽 등부터 밝기를 준다. 그런 등이 없는 방에서는 거짓을 돌려준다. 등이 여섯을 넘으면 셰이더의 배열(`bulb_x`)을 늘려야 한다.
미리 볼 때는 `bake.py view` 에 `--lit 1`(모두 켬)이나 `--lit 11000`(왼쪽 둘만 켬)을 붙인다. `check` 와 `match` 와 `seams` 는 등이 꺼진 평소의 모습으로 잰다.

평소에 켜져 있다가 꺼지는 등이면 `bulbs` 에 `"rest": 0.8` 처럼 아무도 건드리지 않았을 때의 밝기를 적는다. `relay_station_2` 의 송신탑은 켜진 채로 시작해 차단기를 내리면 꺼진다.
`again` 의 `"zones"` 는 한 벌 더 구울 자리들이고(접시만 달라지는 `relay_station_0`), `"never"` 는 자리마다 켜졌을 때도 받지 않는 빛 묶음이다.
두 방의 등은 전파 간섭(`scripts/Interference.gd`)이 켠다. 신호가 나가기 1초 전부터 밝아지고, 나가는 동안 옅은 물결이 안테나에서 퍼진다.
물결이 떠나는 자리는 `rig()` 의 `"air"` 에(접시는 `[가운데 x, y, z, 반지름, 겨누는 쪽 x, y, z]`, 탑은 `[꼭대기 x, y, z, 처음 반지름, 끝 반지름]`), 물결을 앞에서 가리는 건물은 `"hides"` 에 적는다.

등이 켜질 때 꺼지는 등도 있으면 `again` 에 `"off": 빛 묶음` 을 적는다. 데이터 센터와 저지선의 셔터는 잠긴 동안 문틀의 등이 붉고, 적을 다 정리하면 붉은 등이 꺼지고 초록 등이 켜지며 셔터가 올라간다. 저지선에서는 문밖의 투광등과 화물차의 전조등도 그때 함께 들어온다.
그런 문은 방 파일의 `rig()` 에 `"gates": [닫히는 초, 열리는 초]` 를 적고, 셔터의 그림은 `moves` 에 `"lift": [x, y]` 로 놓는다. 게임은 `BakedRoom.live.bolt(true)` 로 잠그고 `bolt(false)` 로 푼다(`StageClear`).
판정은 없고 그림만 움직인다. 셔터가 벽 속의 홈으로 올라가 가려지려면 `mass` 가 앞 끝의 테를 가져야 한다(`"lip": false` 를 적지 않는다). 테가 없으면 올라간 셔터가 벽의 앞에 그려진다.

어두운 방에서 쓰는 `lamp_at` 과 `lamp_on` 은 전역의 어둠(`lights_out`)이 방과 사람을 함께 덮을 때만 듣는다. 밝은 방의 등 몇 개만 켜고 끄는 데에는 맞지 않는다.
불이 꺼진 뒤에도 옅게 남길 벽등은 방 파일의 `rig()` 에 `"embers": [[유리의 x, y, 비추는 바닥의 높이, 바닥에 번진 빛의 반너비, 남는 정도(0~1)]]` 로 적는다(넷까지). 구운 그림이 그 자리에서만 덜 어두워진다.
빛 속에 서면 들킨다는 규칙은 이 등을 모르므로 경비가 내다볼 수 있는 자리에는 두지 않는다. `escape_conceal_0` 의 턱 둘에 있다.

### 타이틀 화면

타이틀도 같은 광선 추적기로 굽지만 방의 도구와는 따로 논다. 카메라가 서는 자리가 셋(제목, 메뉴가 놓이는 벽, 모드를 고르는 문)으로 정해져 있어서, 자리마다 그 눈에서 본 그림을 굽고 그 사이의 벽만 성기게 채운다.

| 파일 | 하는 일 |
|---|---|
| `tools/bake/TitleScene.gd` | 벽, 문, 저장고 단지, 옥상, 요원을 짓고 등을 놓는다. 빛 묶음(`G`)마다 따로 굽는다. |
| `tools/bake/TitleTracer.gd` | 요원을 추적기에 끼운다. `agent_parts.gdshaderinc`의 모양을 격자 하나에 재어 담고, 추적기는 그 격자를 도형으로 읽는다. |
| `tools/bake/title.py` | 굽고, 현상하고, 제목과 번호를 칠하고, 묶는다. 굽는 그림의 표는 `SHOTS`, 게임에서 그리는 차례와 화질은 `SHEET`에 있다. |
| `assets/title/title.room` | 그림 27장을 묶은 파일(0.84 MB). 켜자마자 보이는 화면이라 웹에서도 `index.pck`에 들어간다. |
| `scripts/ui/TitleBaked.gd` | `TitleArt`의 세 층에 그림을 얹는다. 스위치가 꺼졌거나 파일이 없으면 `TitleArt`가 예전 그림을 그린다. |

```
export BAKE_RAW=<내 폴더>
python tools/bake/title.py shoot                                          # 모두 굽는다. 카드를 혼자 쓰면 1분쯤 걸린다. --only wall,roof 처럼 고를 수 있다
python tools/bake/title.py draft home sky,mid,+air:mid,wall,roof,agent <그림.jpg>   # 묶기 전에 겹쳐 본다. + 는 더하는 빛이다
python tools/bake/title.py pack                                           # 현상 값과 칠만 바꿨으면 굽지 않고 이것만 돌린다
python tools/map_shots.py run <폴더> --scene ui --only title,title_menu,title_continue,title_level,title_doors --shards 2
```

1. 문의 등은 빛만 따로 구운 장이다. 그 등을 켠 화면에서 끈 화면을 뺀 값이라, 세기 1로 더하면 함께 구운 것과 같다. 등을 옮기면 그 등의 장(`door0`과 `core0` 따위)만 다시 굽는다.
2. 글이 놓이는 데는 `calm`이 가라앉힌다. 메뉴와 난이도는 빈 벽에, 문의 설명은 문 앞의 길에 놓인다. 메뉴의 벽 오른쪽에는 요원의 그림자를 드리워 벽이 비어 보이지 않게 했다. 등을 밝게 했으면 PC와 폰의 사진에서 글과 바탕의 대비(4.5 이상)를 다시 잰다. 폰은 부제가 제목에 더 붙어 있어 먼저 모자란다.
3. 자리(`TitleArt.HOME`, `DOORS_AT`, `BOARD_AT`, `DOOR_X`, `STREET_Y`)는 `Title.gd`가 글을 놓는 데 쓰므로 바꾸지 않는다. 바꾸면 `SHOTS`의 눈과 상자도 함께 바꾼다.
4. 벽이나 제목이 달라지면 시작 그림(`assets/splash.png`)도 다시 뽑는다. 방법은 `tools/SplashShot.gd`의 첫머리에 있다. 두 그림이 다르면 켜지는 순간에 화면이 튄다.
5. 벽에 눈이나 렌즈를 두지 않는다. 제목의 O와 메뉴 위와 문 사이에 VEIL의 눈을 박아 두었는데, 눈알 모양이 거슬린다는 지적을 세 번 받고 2027-01-01에 모두 뺐다. 고른 글을 비추는 푸른 빛(`beam`, `beam2`, `torch`)은 어디에서 오는지 그리지 않고 그 자리에만 떨어뜨린다. 앱과 브라우저 탭의 아이콘(`icon.png`)도 눈알에서 VEIL의 두건 얼굴로 바꿨고, `tools/IconShot.gd`가 뽑는다.
6. 난이도 화면의 그림자는 윤곽(`shade`)만 구워 벽에 비춘다. 자리와 크기는 `title.py`의 `CASTS`에 있다. 겨누는 자세는 눈과 총이 한 줄에 놓이고, 몸이 앞으로 실리고, 두 다리가 벌어져야 윤곽만으로 읽힌다. 총구와 상대는 50px쯤 떼어 놓는다.
7. 스킬 트리 앞에 선 요원도 같은 묶음의 `back`이다. 표지(`tools/CoverShot.gd`)는 아직 예전 그림의 재료로 그린다.

### 막의 첫 그림

브리핑, 막 카드, 사망 화면, 크레딧, 기록 재진입의 뒤에 놓이는 그림 다섯(`ActScene`)도 타이틀의 도구로 굽는다. 눈은 막마다 하나이다(`ActsScene.VIEW`). 게임에서는 그림이 좌우로 3px(먼 것)와 9px(가까운 것)만 흔들리므로, 화면보다 사방으로 24px 넓게 구운 장을 겹치는 것으로 충분하다.

| 파일 | 하는 일 |
|---|---|
| `tools/bake/ActsScene.gd` | 다섯 곳을 짓는다. 요원과 재질과 빛 묶음은 `TitleScene.gd`에서 물려받는다. |
| `tools/bake/acts.py` | 굽고, 막마다 현상하고(`LOOKS`와 `act0`~`act4`), 묶는다. 굽는 그림의 표는 `SHOTS`에 있다. |
| `assets/title/act0.room` | 1막의 묶음(0.24 MB). 처음 켠 사람이 곧 보는 그림이라 웹에서도 `index.pck`에 들어간다. |
| `assets/baked/acts/act1.room` ~ `act4.room` | 2막부터 5막까지의 묶음(0.05 ~ 0.24 MB). 웹에서는 방의 그림처럼 따로 받고, 브리핑이 뜰 때 다음 막의 것을 미리 받는다(`BakedSheet.ahead`). |
| `scripts/ui/BakedSheet.gd` | 두 층(`far`, `near`)에 그림을 얹고 움직인다. 이야기 화면의 그림도 모두 이것이 그린다. 스위치가 꺼졌거나 6초가 지나도 받지 못하면 부른 화면이 예전 그림을 그린다. |

```
export BAKE_RAW=<내 폴더>
python tools/bake/acts.py shoot 0 [--only near,who] [--res 0.5 --spp 0.5]   # 막의 번호는 0부터 센다. 본 해상도로 한 막에 30초에서 1분쯤 걸린다
python tools/bake/acts.py view 0 <그림.jpg> [--none] [--crop x,y,w,h]       # 묶기 전에 게임과 같은 차례로 겹쳐 본다. --none 은 사람이 없는 그림이다
python tools/bake/acts.py pack 0                                             # 묶고 RoomList.gd 를 다시 적는다. 0.35 MB 를 넘으면 화질을 낮춘다
python tools/map_shots.py run <폴더> --scene ui --only briefing_first,briefing_act2,briefing_act3,briefing_act4,briefing_act5,death,reentry_last,credits_over --shards 2
```

1. 사망 화면에는 사람을 세우지 않으므로 사람은 따로 굽고 묶음의 표에 `who`를 적는다. 사람이 드리운 그늘(`cast`)은 사람이 있을 때와 없을 때(`bare`)의 바닥을 함께 구워 견준 검은 그림이다.
2. 움직임은 묶음의 표에 적는다. `spin`은 [축의 x, y, 초당 라디안], `wave`는 [가운데, 폭, 빠르기, 어긋남], `blink`는 [빠르기, 어긋남]이다. 도는 날개는 축의 정면에서 구워야 돌려도 어긋나지 않는다.
3. 왼쪽 절반과 아래는 글이 앉는 자리라 `ActScene._curtain`이 누른다. 그래도 x 420 왼쪽과 y 600 아래에는 작은 불빛을 두지 않는다. 막의 이름과 도움말 뒤에서 점이 비친다. 대비는 도움말의 줄에서 가장 먼저 모자라며, 폰의 독일어는 도움말이 두 줄이라 한 줄 위까지 잰다.
4. 빛줄기를 보이려면 안개가 있어야 한다. 보통은 z -240 뒤에만 안개가 있으므로, 그보다 앞에 줄기를 세우려면 `room`에 `FULL`을 준다. 빛줄기는 따로 구워 `over_light`로 더할 몫만 뽑는다. 밑그림과 함께 현상한 밝기에서 밑그림의 밝기를 뺀 값이라, 그대로 더해도 하얗게 타지 않는다.
5. 5막의 재질과 빛(이어 댄 쇠판, 갓등 하나, 라이벌의 보랏빛)은 방보다 먼저 정한 것이다. 5막의 방을 지을 때 이 그림을 따른다.

### 드라이브와 결말의 그림

목표 카드의 드라이브, 드라이브를 처리하는 화면 넷, 결말 아홉도 같은 도구로 굽는다. 장면은 `tools/bake/StoryScene.gd`가 짓고 `tools/bake/story.py`가 굽고 묶는다. 쓰는 법은 막의 첫 그림과 같고, 막의 번호 대신 이름(`drive`, `disposal_destroy`, `end_leave_lo` 따위)을 적는다.

```
export BAKE_RAW=<내 폴더>
python tools/bake/story.py shoot end_truth [--res 0.5 --spp 0.4]     # 본 해상도로 한 장에 25초쯤, 반 해상도로 10초쯤 걸린다
python tools/bake/story.py view end_truth <그림.jpg>
python tools/bake/story.py pack end_truth                            # assets/baked/story/end_truth.room
python tools/map_shots.py run <폴더> --scene ui --only disposal_extract,ending_truth,ending_truth_done --shards 1
```

1. 목표 카드의 드라이브만 처음 켠 사람이 보므로 `index.pck`에 넣고(`assets/title/drive.room`), 나머지는 따로 받는다. 처리 화면은 마지막 막의 브리핑이 뜰 때, 결말은 처리를 고른 뒤의 브리핑이 뜰 때 받는다(`DisposalArt.ahead`, `EndingArt.ahead`).
2. 결말의 장면은 1m 를 32px 로 줄여 짓는다. 요원을 눈에서 350~460px 앞에 세우면 화면에서 200px 쯤이 되고, 방에 쓰던 차와 전봇대와 관이 그대로 맞는다. 땅은 눈보다 22~37px 아래에 두고 `_spot(화면의 x, 눈에서의 거리)`로 자리를 잡는다. 땅이 눈앞까지 오므로 굽는 표에 `near: 1240`을 적는다.
3. 하늘과 먼 도시(`parts/Night.gd`)는 화면 가운데의 눈을 기준으로 자리를 잡는다. 결말은 눈이 비켜서 있으므로 `_n(화면의 x)`로 바꿔 적는다.
4. 요원의 몸짓은 `WALK`, `CARRY`, `OFFER`, `STAND`, `SIT`에 적혀 있다. `_pose`가 끝나면 오른손의 자리가 `hand`에 남고 `_carried`가 거기에 드라이브를 매단다. 몸에 붙이는 것은 `_on_body`로 자리를 잡는다.
5. 불과 연기는 장면과 함께 굽지 않는다. 그림에는 불이 비춘 빛만 담고, 불꽃은 게임이 그 위에 얹는다. 파기의 불은 10번의 방법으로 만들고, 연기와 불티는 `assets/shaders/fire.gdshader`가 그린다. `story.py`에서 `Fire("이름", 밑의 가운데, 크기, wide=…)`로 적으며, `wide`는 밑의 너비가 그 칸에서 차지하는 몫이다. 불이 통이나 화구보다 넓으면 허공에서 타는 것처럼 보인다.
6. 결말 truth 의 장막은 가닥 380개를 하나씩 이은 것이다. 가닥은 물이 둥근 돌을 돌아 흐르는 길과 같은 식(`_veer`)으로 얼굴을 비켜 흐른다. 두 눈의 비율은 게임 속의 `VeilFace.gd`를 따른다. 벽과 바닥까지 비추면 장막이 묻히므로 등은 좁게 둔다(`_spotlight`).
7. 글이 앉는 자리는 `EndingArt._curtain`과 `DisposalArt`의 그늘이 누른다. 결말은 왼쪽 위(제목)와 y 550 아래(자막), 처리 화면은 y 90 위(VEIL 의 한 줄)와 y 540 아래(이름 넷과 설명)다. 그 자리를 가로지르는 이음매나 밝은 선은 두지 않는다.
8. 드라이브는 손에 쥐는 납작한 쇠 카트리지 하나다(`StoryScene._drive`). 목표 카드, 처리 화면 넷, 결말 여섯, 코어의 눈동자(`tunnel.gdshader`), 붓으로 그린 예전 그림(`DisposalArt.cartridge`)이 모두 같은 치수를 쓴다. 앞판은 반 크기 (96, 58), 두께는 24 이고, 가운데의 좁은 틈에 네모난 표시등 열다섯 개가 한 줄로 켜져 4.7초에 한 번 밝아졌다 어두워진다(`StoryScene._pips`, `story.py`의 `BREATH`). 서버 장비의 표시등이다. 전에는 VEIL 의 얼굴을 이루는 빛 가닥을 조금씩 기울여 넣었는데, 이 크기에서는 무엇인지 알아볼 수 없다는 말을 들었다(2027-01-02). 얼굴이나 손잡이를 붙이지 않는다.
9. 처리 화면의 그림은 누르고 있는 정도(p, 0 ~ 1)를 따라 나아간다. 그림마다 `on`(세기), `go`(자리), `reel`(여러 장이 든 판의 몇째 장), `rise`(불길의 높이)에 [p, 값]의 목록을 적으면 게임의 `BakedSheet.to(p)`와 도구의 `story.still(pics, p)`가 같은 셈으로 겹친다. 움직이는 것은 장면의 `phase`로 한 장씩 굽고 `film()`으로 판 하나에 모은다.
10. 파기의 불길과 그 결말(`end_destroy_hi`)의 드럼통 불은 `tools/bake/burn.py`가 공기의 흐름을 풀어 만든다. 판에는 빛의 세기만 담고 색과 높이는 `assets/shaders/flame_film.gdshader`가 정한다(폭발의 불꽃과 같은 색 차례). 드라이브의 뒤에 두 겹, 앞에 낮은 한 겹을 얹고 앞쪽 쇠살을 그 사이에 한 번 더 놓아야 불이 살대 사이로 솟는다. `burn.py`의 `paint`와 셰이더는 같은 셈이므로 함께 고친다.
11. 결말의 그림은 이야기를 따라 나아갈 수 있다. `EndingResolver`의 줄에 `art`(그 줄이 나올 때 그림이 나아가는 정도)와 `dip`(그림이 잠깐 어두워졌다가 다시 밝아지는 것)을 적으면
    `Ending`이 `EndingArt.go`와 `dip`을 부른다. 지금은 잔류의 두 장만 쓴다. 맡긴 판(`end_leave_hi`)은 불이 켜진 복도로 문이 열린 방이고, 끝에서 드라이브의 틈이 밝아지며
    벽의 카메라에 하늘빛 등이 켜진다. 끊은 판(`end_leave_lo`)은 닫힌 방이고, 문 밑으로 새던 빛과 방의 빛이 차례로 꺼져 드라이브의 표시등만 남는다. 요원은 그리지 않는다. 이미 떠난 뒤다.
12. 마지막 복도의 끝 방(`core_end`)과 드라이브를 뽑는 손(`core_hand`)은 층이 둘보다 많다. `BakedSheet.also`에 층의 이름과 노드를 적어 넘기고, 얼마나 잡고 당기고 들어 올렸는지는 `CoreEnd.gd`의 `grab`, `up`, `lift`로 정한다.
    드라이브보다 앞에 온 엄지는 구울 때 받은 깊이로 잘라 한 번 더 담는다(`front()`). 자르는 깊이는 앞의 것과 뒤의 것이 실제로 놓인 깊이를 재서 그 사이로 잡는다. 어림으로 잡았더니 드라이브 뒤에 댄 손끝이 앞판에 얼룩으로 비쳤다.

### 가까이서 보이는 손 (2027-01-01)

드라이브를 뽑는 손을 처음 구웠을 때 "손 모양이 너무 기괴해. 너무 뼈만 남은 듯한 느낌이야"라는 말을 들었다. 재어 보니 이유가 셋이었다.

1. 손가락이 가늘었다. 어른의 손가락은 굵기가 20mm, 엄지는 23mm 이고 장갑을 끼면 4mm 쯤 굵어지는데, 반지름을 어림으로 적어 30% 가늘게 지었다. 지금은 2 를 1mm 로 삼아 적는다(`shape_drive.comp`의 `GRIP_R`).
2. 마디를 이은 막대만 있고 살이 없었다. 엄지 밑의 두툼한 살과, 엄지에서 집게손가락까지 걸친 살을 따로 채워야 손으로 보인다(`grip()`의 `heel`과 그 아래 네 줄).
3. 손가락 끝이 공 모양이었다. 끝마디는 손톱 쪽으로 눌려 납작하고 옆으로 넓다(`phalanx()`).

자세는 `tools` 밖에서 숫자로 풀었다. 얇은 것을 힘 빼고 집을 때의 굽힘은 뿌리 44도, 둘째 마디 44도, 끝마디 20도쯤이다. 이 값에서 멀어지면 벌을 주고, 드라이브와 받침을 뚫으면 더 큰 벌을 준다.
약지와 새끼손가락은 손바닥 쪽으로 다 접어 감춘다. 조금만 내밀면 손 밑에 정체 모를 조각이 보인다.
손을 고칠 때는 재질을 입히기 전에 흰 석고처럼 한 색으로 그려서 먼저 본다. 그때 사람 손으로 보이지 않으면 가죽을 입혀도 사람 손이 되지 않는다.

## 야외와 지하의 재질과 부품

막 1의 방 열셋과 튜토리얼 방을 지을 때 쓰는 재질과 얼룩과 하늘과 부품이다. 방을 짓는 사람은 이 절만 읽고 시작하면 된다. 그림을 나누는 규칙과 합격 기준과 여럿이 나눠 짓는 규칙은 `baked_rooms.md`에 있고, 방마다의 주광원과 그 방만의 물건은 `art_direction.md` 3.1의 표에 있다.

| 파일 | 들어 있는 것 |
|---|---|
| `tools/bake/parts/Common.gd` | 벽, 천장과 바닥, 땅, 발판의 받침, 등. 아래의 다섯 부품 파일이 모두 물려받으므로 어느 것으로 불러도 된다. |
| `tools/bake/parts/Street.gd` | 거리, 옥상, 주차장, 철탑 |
| `tools/bake/parts/Rail.gd` | 선로, 승강장, 객차, 터널 |
| `tools/bake/parts/Water.gd` | 하수도와 펌프장 |
| `tools/bake/parts/Ruin.gd` | 철거 현장 |
| `tools/bake/parts/Drill.gd` | 훈련장 |
| `tools/bake/parts/Cool.gd` | 막 2의 냉각동과 응축실. `Common.gd`를 물려받는다. |
| `tools/bake/parts/Store.gd` | 막 2의 물류 창고. `Cool.gd`를 물려받는다. |
| `tools/bake/parts/Armor.gd` | 막 2의 함정 통로. `Cool.gd`를 물려받는다. |
| `tools/bake/parts/Seal.gd` | 막 2의 실험 구역과 검문소. `Store.gd`를 물려받는다. |
| `tools/bake/parts/Power.gd` | 막 2의 변전소. 옥외의 고압 설비와 실내의 배전 설비가 들어 있고 `Common.gd`를 물려받는다. |
| `tools/bake/parts/Ward.gd` | 막 2의 격리 병동. `Cool.gd`를 물려받는다. |
| `tools/bake/parts/Comms.gd` | 막 2의 봉쇄 구역(통신 장비실). `Cool.gd`를 물려받는다. |
| `tools/bake/parts/Data.gd` | 막 3의 서버실과 데이터 센터. `Comms.gd`를 물려받는다. |
| `tools/bake/parts/Watch.gd` | 막 3의 통제 회랑. `Armor.gd`를 물려받는다. |
| `tools/bake/parts/Hangar.gd` | 막 3의 격납고와 숨은 방. `Armor.gd`를 물려받는다. |
| `tools/bake/parts/Hoist.gd` | 막 4의 화물 리프트와 감시 회랑. `Cool.gd`를 물려받는다. |
| `tools/bake/parts/Motor.gd` | 막 4의 육교 밑 길. `Common.gd`를 물려받는다. |
| `tools/bake/parts/Fall.gd` | 막 4의 붕괴 갱도와 막 5의 파기 탈출 세 방. `Motor.gd`를 물려받는다. |
| `tools/bake/parts/Mast.gd` | 막 4의 통신 중계소. `Common.gd`를 물려받는다. |
| `tools/bake/parts/Exit.gd` | 막 5의 탈출로. 비상 갱도, 봉쇄 게이트, 정비 갱도, 무인 회랑. `Rail.gd`를 물려받는다. |
| `tools/bake/parts/Yard.gd` | 막 4의 정비 야드. `Motor.gd`를 물려받는다. |
| `tools/bake/parts/Tower.gd` | 막 4의 송신탑 마당. `Mast.gd`를 물려받는다. |
| `tools/bake/parts/Core.gd` | 적을 막아 내는 방 둘(막 4의 저지선, 막 5의 반응로 제어실). `Common.gd`를 물려받는다. |
| `tools/bake/parts/Loom.gd` | 막 5의 핵심 회수(중앙 배선실, `wiring_0`). 케이블이 두건처럼 드리운 갱과 장치 다섯, 자재 열차. `Core.gd`를 물려받는다. |
| `tools/bake/parts/Unlit.gd` | 어두운 방 시험판의 불 꺼진 층. `Watch.gd`를 물려받는다. |
| `tools/bake/parts/Night.gd` | 밤하늘과 먼 풍경 |
| `tools/bake/gl/matter_street.comp`, `shape_street.comp` | 위의 부품이 쓰는 재질과 도형의 계산. 이 재질을 하나라도 쓴 방만 이 셰이더로 굽는다. |
| `tools/bake/start_room.py` | 이 절에 적힌 토막으로 방의 첫 모습을 만든다. |
| `tools/bake/compare.py` | 지은 방을 정답 그림과 색으로 견줘, 크게 다른 자리를 표 한 장에 모은다. |
| `tools/bake/fit.py` | 구워 둔 그림이 지금 코드가 짓는 방과 맞는지 본다. 전에 구운 방을 다시 묶기 전에 꼭 돌린다. |
| `tools/bake/plandiff.py` | 방을 고친 뒤 새로 구워야 할 그림만 고른다. |
| `tools/bake/holes.py` | 옆면이나 윗면이 구워지지 않아 뒤가 비치는 자리를 먼 것까지 포함해 찾고, 방의 자리로 적는다. |
| `tools/bake/rooms/zz_*.gd` | 부품을 늘어놓은 진열용 방. 부품 하나가 어떻게 생겼는지 볼 때 굽는다. 게임에는 나오지 않는다. |

### 시작하는 법

```
export BAKE_RAW=<나만 쓰는 폴더>                                       # 여럿이 같은 폴더를 쓰면 남의 날것이 섞인다
python tools/bake/start_room.py look  back_alley_0 <그림을 둘 폴더>    # 아래의 토막을 반 해상도로 구워 본다. 저장소에는 아무것도 남지 않는다
python tools/bake/start_room.py write back_alley_0                    # 같은 토막으로 rooms/back_alley_0.gd 와 look.json 을 만든다
python tools/bake/bake.py shoot back_alley_0 --res 0.5 --spp 0.2      # 고치면서 보는 굽기
python tools/bake/bake.py view  back_alley_0 <그림.jpg> --cam "640,440;2160,440"
python tools/bake/holes.py      back_alley_0                          # 빠진 옆면과 윗면을 찾는다. 반 해상도로 구운 것이면 된다
python tools/bake/bake.py shoot back_alley_0 --spp 0.3                # 큰 덩어리가 자리를 잡으면 온전한 해상도로 굽고
python tools/bake/compare.py    back_alley_0 <그림을 둘 폴더>          # 정답과 견줘 크게 다른 자리 열 곳을 표로 본다
```

`compare`는 `check`가 알려 주지 않는 것을 찾는다. `check`는 깊이만 견주므로, 그림에 담기지 않고 사라진 막대나 뒤집힌 차례나 등에서 떨어진 번진 빛은 지나친다. 젖은 바닥과 타일의 번들거림, 굵은 관의 5~8px 어긋남은 다르게 나와도 괜찮다.

이미 지은 방이 있으면 `write`는 멈춘다. `sewers_1`과 `watchtower_0`처럼 머리말에 "지금은 뼈대다"라고 적힌 회색 덩어리만 새 토막으로 바꾼다.

`write`가 만든 방은 발판마다 받침이 있고 장치가 제자리에 놓인 데서 시작한다. 토막은 큰 덩어리와 주광원까지만 정한 것이라 그대로 두면 비어 보인다. 거기서 크기와 빛을 고치고, 그 방만의 물건과 자국을 더한다.

부품은 어느 그림에 담길지를 스스로 나누므로 부르기만 하면 된다. 손으로 더하는 것은 `baked_rooms.md` 3.2의 표대로 넣는다. 굵은 상자는 `k.solid`, 여러 도형으로 된 한 물건은 `k.card`와 `k.uncard` 사이에 짓는다. 바닥이나 벽 뒤로 깊이 들어가는 상자를 `k.block`으로 그냥 놓으면 가려져야 할 윗면이 앞의 것 위에 그려지므로 이것도 `k.solid`로 놓는다. `k.fold`를 연 동안에는 부품을 부르지 않는다. 부품이 연 것을 닫으면서 바깥의 것까지 닫힌다.

눈앞으로 내려오는 경사로처럼 앞뒤로 기운 면은 `k.slope(x0, x1, [[위쪽 y, 먼 z], [아래쪽 y, 가까운 z]])`로 열고 `k.unfold()`로 닫는다. 그 사이에 넣는 상자는 면과 같은 각도로 `rot`의 x 를 돌린다. 양옆의 벽은 `k.fold`로 세운다. 어귀의 위 끝이 눈높이(카메라 가운데보다 190 위)보다 높아야 그 너머로 하늘이 보인다. 본보기는 `parking_lot_0`의 `_ramp`다.

앞뒤로 100px 넘게 부른 둥근 통은 한 장에 담으면 비켜설 때 납작한 판처럼 보인다. `k.ring(x, z, 반지름, y0, y1, front)`으로 앞으로 부른 반 바퀴(`true`)와 안쪽이 들여다보이는 뒤 반 바퀴(`false`)를 따로 열고 `k.unfold()`로 닫는다. 통 속의 바닥은 앞뒤로 토막 내어 `k.card`에 담고, 토막의 깊이는 가운데가 아니라 이웃한 벽과 앞뒤가 뒤바뀌지 않는 쪽 끝으로 적는다. 나선 경사로(`st.ramp`)가 그렇게 지은 본보기다.

좌우와 위아래로 함께 기운 둥근 면(접시 안테나 같은 것)은 `k.fold`나 `k.slope` 한 장에 담으면 카메라가 비켜설 때 위와 아래가 어긋난다. 도형을 `k.fold` 하나에 모두 짓고 닫은 뒤, 돌려받은 번호로 `k.bands(번호, 눈의 x, 그림의 왼쪽 끝, 오른쪽 끝, [[위 끝, 아래 끝, [[x, z], ...]], ...])`를 부르면 그 면을 가로띠로 나눠 띠마다 제 깊이를 준다. 그림의 끝은 그 눈에서 본 화면의 자리(`Kit.spot`)이고, `[x, z]`는 띠의 가운데 높이에서 잰 면의 자리로 여덟까지 적는다. 셈은 `Mast.gd`의 `dish`가 해 두었으므로 접시는 그것을 부르면 된다.

앞이나 뒤를 이쪽으로 두고 선 차는 `parking_lot_0`의 `_nose`를 옮겨 쓴다. 앞모습은 옆에서 본 윤곽대로 꺾인 `k.slope`에, 양 옆은 `k.fold(앞 끝, 뒤 끝, y0, y1, 눈의 x, 보는 쪽)` 둘에 담는다. 마지막 인자에 1(오른쪽)이나 -1(왼쪽)을 적은 면은 등을 돌린 자리에서 그려지지 않는다. 차체처럼 양 옆이 따로 있는 것은 이것을 꼭 적는다.

바닥은 실내면 `hall`, 야외면 `road`가 깐다. 견본 방이 쓰는 `p.ground`와 `p.under`를 함께 부르면 바닥이 겹치므로 둘 가운데 하나만 쓴다. 다만 컨베이어의 구덩이는 `p.ground`만 낸다. 그래서 창고 세 방처럼 `conveyors`가 있는 방은 `hall(..., {"ground": map})`으로 부른다. 그러면 천장은 `hall`이, 바닥과 구덩이와 가시 도랑은 `p.ground`가 깔고, 판의 두께는 66이 된다. 두 함수가 돌려주는 `floor_`는 바닥의 덩어리 번호다. 장치를 놓을 때 `dev.base`에 넘기고, 바닥에 납작하게 붙는 것을 더할 때 `k.reopen(floor_)`로 연다. `rig()`의 `slab`은 바닥 위에서 터진 빛이 바닥판 밑으로 새지 않게 가리는 값으로, 바닥의 윗면과 판의 아랫면과 앞 끝의 z를 차례로 적는다. 판의 두께는 `road`가 13, `hall`이 26이다. `write`가 이 값들을 채워 준다.

판에 담긴 화소를 모두 더해 2,400만을 넘지 않아야 하므로, `write`는 방의 너비를 보고 `near`의 배율을 정한다. 실내는 2600px, 하늘이 트인 방은 3600px까지 1.9배로 담기고, 그보다 긴 `subway_1`은 1.33배, `pump_station_0`은 1.11배까지 내려간다. 세로 방은 키에 맞춰 1.72~1.77배가 된다. 바닥판 아래의 흙과 천장 위의 어두운 채움은 볼 것이 적어서 `low` 자리에 1.0~1.2배로 담긴다. 물건을 더한 뒤에는 `bake.py pack`이 적어 주는 화소를 보고 다시 맞춘다.

화소는 바닥에서 가장 많이 늘어난다. 길이나 들판 같은 넓은 윗면은 그 위에 선 것과 서로 가리는 깊이마다 가로로 잘리고, 조각마다 여백이 붙기 때문이다. 그래서 바닥에 선 것의 밑동은 바닥에 1px도 묻지 않고, 여럿 세우는 나무와 풀은 깊이를 예닐곱 단으로 모은다. 안개에 잠긴 숲과 들판, 물가의 어두운 바닥은 자리를 따로 나눠 1.0~1.7배로 담는다. `perimeter_0`은 이렇게 해서 3,460만에서 2,200만으로 줄었다.

첫 광선은 z 90에서 떠난다. 물가의 가까운 둑이나 갈대처럼 그보다 앞에 짓는 것이 있으면 그 자리에 `"near": 340.0`을 적는다. 적지 않으면 그것이 통째로 빠지고 하늘이 비친다. 굴의 굽은 천장도 벽에서 반지름만큼 앞으로 나오므로 z 90을 넘기 쉽다(`subway_1`은 z 130까지 나온다). 첫 광선보다 앞에 놓인 그림이 있으면 굽는 도구가 "첫 광선보다 앞에 있어"로 시작하는 줄에 그 이름을 적는다.

좌표는 게임과 같은 px이고 y는 아래로, z는 보는 사람 쪽으로 커진다. 1 m가 32px이고 요원의 키가 56px이다. 요원은 z 0에서 걷고, 발판의 앞 끝은 z 6.4, 뒷벽은 z -240(`BACK`)이다. 앞 끝은 굽기 직전에 `Sill.gd`가 26 앞으로 낸다.

발판의 자리는 `st.decks(map)`으로 읽는다. 하나가 `Vector3(왼쪽 끝, 오른쪽 끝, 밟는 윗면)`이고 차례는 배치 자료와 같다. 손으로 옮겨 적으면 맵을 고칠 때 그림이 어긋난다.

장치는 움직이는가로 나눈다. 나가는 문의 틀, 움직이는 발판의 레일, 셔터의 틀, 대피 칸처럼 움직이지 않는 것은 `Devices.place(map, 방)`가 제자리에 지어 방과 함께 굽고, 그 이름을 `rig()`의 `devices`에 넘기면 게임이 다시 그리지 않는다. 문짝, 손잡이, 엄폐물, 움직이는 발판처럼 움직이거나 상태가 바뀌는 것은 굽지 않는다. `Devices.mount`는 장치가 붙을 벽 덩어리를 뒷벽에서 앞으로 내밀어 짓는다. 끝의 문은 z -16에 선 벽에, 대피 칸은 z -15의 덩어리에 달리므로 그 뒤에 광고판이나 통로를 두면 가린다. 자리는 `Devices.mounts(map, 방)`이 알려 준다.

### 방마다 쓸 부품

한 줄이 부품 하나다. `st`는 Street, `rl`은 Rail, `wt`는 Water, `ru`는 Ruin, `dr`은 Drill, `s`는 Night이고, `D`는 발판의 배열, `GROUND`는 바닥, `CEIL`은 천장의 아랫면이다. `s.`로 시작하는 줄은 먼 풍경이다. 함께 적은 시차(0.98, 0.90, 0.62)를 보고 부품이 `sky`나 `far` 자리를 고르므로, `zones()`에 `Night.zones()`를 합쳐 두어야 한다. 하늘이 있는 토막이면 `write`가 합쳐 준다.

토막은 모두 장치까지 넣어 반 해상도로 구워 보았다. 방 하나에 9~18초가 걸렸고, 인물이 다니는 띠의 밝기 가운뎃값은 28~43으로 나왔다. 갓등이 여섯인 훈련장만 가운데 화면이 58이다. 막 1의 아래 끝인 34에 못 미치는 화면은 등을 더하거나 `fill`과 `moonlight`를 올려 맞춘다. 가로 방을 온전한 해상도로 묶어 재니 판의 화소가 1,250만에서 2,340만이었다. 펌프장이 가장 많으므로 거기에 물건을 많이 더하면 배율을 더 낮춰야 한다. 세로 방 셋은 본 품질로 구워 재니 화소가 1,660만에서 1,970만, 파일이 1.6 MB에서 2.3 MB였다. 세로 방의 한도는 2.5 MB라서 가장 큰 감시탑에 물건을 많이 더하면 배율을 1.5까지 낮춘다.

**`back_alley_0`** 너비 2800, 바닥 600. 왼쪽은 울타리와 트인 하늘이고 x 900 부터 SILO-7 의 외벽이다.
```gdscript
# 낱말: {"1": ["SILO-7", 150, true]}
s.sky({"moon": Vector4(330.0, 170.0, 19.0, 0.19)})                                    # 하늘(par 0.98)
s.city(-40.0, 1100.0, 500.0, 40.0, 150.0, 0.90, {"seed": 5})                          # 먼 도시
s.silo(560.0, 640.0, 300.0, 0.62)                                                     # 울타리 너머의 SILO-7 본체
s.works(60.0, 420.0, 640.0, 170.0, 0.62, {"seed": 4})                                 # 저장 탱크와 굴뚝
s.moonlight(Vector3(1400.0, 400.0, 0.0), Vector3(-0.45, -0.9, 1.4), 0.22, 8)           # 왼쪽 위에서 드는 약한 달빛
st.skylight(0.0, 2800.0, 400.0, 0.20)                                                 # 하늘에서 내려오는 고른 빛
floor_ = st.road(-160.0, 2960.0, GROUND, BACK - 60.0)                                          # 젖은 길과 경계석
st.fence(-160.0, 900.0, GROUND, -200.0, {"holes": [[250.0, 34.0]]})                   # 뜯긴 구멍으로 들어온 울타리
st.lamp_post(560.0, GROUND, -150.0, 1.0, {"glow": glow})                              # 길의 가로등(세기 2400)
var face: Dictionary = st.skin(Parts.CONC, Vector4(180.0, 140.0, 0.9, 0.6))
st.wall_with(900.0, 2960.0, -300.0, GROUND, BACK, Kit.M.CONCRETE, face)               # 외벽
k.letters("1", Vector3(1740.0, 250.0, BACK), 150.0, Kit.F.WALL, Color(0.55, 0.54, 0.50), 0.70)      # 대형 스텐실. 낱말은 words.json 에 있고 마지막 값은 칠이 남은 정도다
for x in [1290.0, 2090.0]: st.wall_lamp(Vector3(x, 330.0, BACK), 44.0, {"power": 1300.0})           # 외벽의 가로등. 주광원
for i in [0, 1]: st.stand(D[i].x, D[i].y, D[i].z, GROUND, -60.0)                      # 벽이 없는 데는 제 다리로 선다
for i in [2, 3, 5]: st.shelf(D[i].x, D[i].y, D[i].z, BACK)                            # 까치발로 붙은 격자 발판
st.scaffold(D[4].x, D[4].y, GROUND, [D[4].z], BACK)                                   # 비계
st.downpipe(1630.0, -300.0, GROUND, BACK)                                             # 빗물관
st.dumpster(1400.0, GROUND, -190.0)                                                   # 벽에 붙여 둔 쓰레기통
```

**`rooftops_0`** 너비 1280, 바닥 2380(높이 2500, 위로 오른다). 너비가 340 을 넘는 발판이 가운데 건물의 지붕이고, 좁은 것은 그 벽이나 이웃 건물의 벽에서 내민 디딤이다.
```gdscript
s.sky({"horizon": GROUND - 130.0, "moon": Vector4(1010.0, GROUND - 410.0, 19.0, 0.19)})      # 먼 것의 높이도 바닥을 기준으로 적는다
s.city(-40.0, 1320.0, GROUND + 10.0, 40.0, 130.0, 0.98, {"seed": 3})                  # 아주 먼 도시. 하늘과 한 장에 담긴다
s.city(-40.0, 1320.0, GROUND + 130.0, 150.0, 280.0, 0.90, {"seed": 9})                # 먼 도시. 위로 올라가도 밑이 드러나지 않게 밑동을 내린다
s.tank(300.0, GROUND + 40.0, 90.0, 150.0, 0.62)                                       # 건물 사이 틈의 저장 탱크
s.moonlight(Vector3(640.0, 1200.0, 0.0), Vector3(0.7, -1.0, 1.4), 0.60, 8)            # 오른쪽 위의 달빛. 주광원
st.skylight(0.0, 1280.0, 700.0, 0.16)                                                 # 아래로 갈수록 저절로 어두워진다
floor_ = st.road(-160.0, 1440.0, GROUND, -320.0)
var own: Array = st.terraces(D, GROUND)                                               # 가운데 건물의 지붕 여섯과 몸통. 벽의 자리를 돌려준다
own.append(st.terrace(D[21].x, D[21].y, D[21].z, D[20].z, 6.4, {"windows": false}))   # 출구를 받치는 옥탑
var next: Array = [st.terrace(-180.0, 326.0, 1430.0, GROUND, -60.0, {"back": 6.0, "walk": false}), st.terrace(1026.0, 1460.0, 1430.0, GROUND, -60.0, {"back": 6.0, "walk": false, "mat": Kit.M.BRICK})]      # 양쪽의 이웃 건물. 밟지 못하므로 난간벽을 두른다
for i in [0, 2, 4, 10, 13, 15, 17, 19]: st.shelf(D[i].x, D[i].y, D[i].z, -28.0, 6.4, {"on": own})      # 가운데 건물의 벽(z -28)에서 내민 디딤
for i in [6, 7, 9, 11]: st.shelf(D[i].x, D[i].y, D[i].z, -66.0, 6.4, {"on": next})    # 이웃 건물의 벽(z -66)에서 내민 디딤
st.stand(D[8].x, D[8].y, D[8].z, D[5].z, -60.0, 6.4, {"feet": [850.0, 888.0]})        # 지붕에 다리를 딛고 오른쪽 이웃 건물로 건너는 발판
st.nest(1150.0, D[22].z, 1430.0)                                                      # 이웃 옥상의 저격수 둥지
st.nest(130.0, D[23].z, 1430.0)
```

**`sewers_0`** 너비 3900, 바닥 600, 천장 190. 게임의 물이 y 530 까지 차오르므로 등과 전선은 그 위에 둔다.
```gdscript
var conc: Dictionary = wt.skin(Parts.CONC_DARK, Vector4(150.0, 110.0, 1.0, 0.9))
var brick: Dictionary = wt.skin(wt.BRICK, Vector4(0.0, 0.0, 1.0, 0.8))
floor_ = wt.hall(-160.0, 2360.0, CEIL, GROUND, BACK, {"gaps": [Rect2(1080.0, BACK, 150.0, 234.0)], "pits": [Rect2(760.0, BACK, 1600.0, 140.0)]})      # 천장과 바닥. 격자 자리와 물길 자리를 뚫어 둔다
wt.wall_with(-160.0, 760.0, CEIL, GROUND, BACK, Kit.M.CONCRETE, conc, [wt.bore(260.0, 480.0, BACK, 62.0, {"skin": conc})])                            # 콘크리트 유입관
wt.wall_with(760.0, 2360.0, CEIL, GROUND, BACK, Kit.M.BRICK, brick, [wt.brick_arch(1320.0, GROUND, BACK, 118.0, 40.0, 220.0, {"skin": brick})])      # 벽돌 반원 아치
wt.drain_grate(1080.0, 1230.0, CEIL, BACK, -6.0, {"up": 60.0, "power": 6000.0})       # 길가의 등이 격자로 든다. 주광원
wt.fill(-160.0, 2360.0, CEIL + 30.0, 0.60)                                            # 앞에서 받치는 약한 빛
wt.bulkhead(Vector3(520.0, 300.0, BACK), 9.0, 90.0)                                   # 유입관 옆의 벽등
for i in [0, 2, 3]: wt.ledge(D[i].x, D[i].y, D[i].z, BACK)                            # 벽에서 내민 돌 턱
wt.pipe_bridge(D[1].x, D[1].y, D[1].z, GROUND, BACK)                                  # 녹슨 점검 통로. 관이 바닥에서 올라와 다시 바닥으로 들어간다
wt.pipe_mouth(1820.0, 420.0, BACK, 28.0, {"drip": GROUND})                            # 물이 떨어지는 관 입구
wt.bulkhead(Vector3(1700.0, 508.0, BACK), 9.0, 90.0, 30.0)                            # 물가의 낮은 벽등. 젖은 보도에 길게 비친다
wt.water(760.0, 2360.0, GROUND + 7.0, BACK, -100.0, {"wall": BACK, "gloss": 0.5, "foam": 0.4, "flow": 0.8, "tint": Color(0.024, 0.032, 0.029)})      # 보도 뒤의 흐린 물길
```

**`sewers_1`** 너비 1280, 바닥 3280, 천장 90(높이 3400, 아래로 내려간다). 물이 y 2520 까지 차올랐던 자국이 마른 콘크리트와 젖은 벽돌의 경계다.
```gdscript
var dry: Dictionary = wt.skin(Parts.CONC_DARK, Vector4(150.0, 110.0, 0.8, 0.5))
var wetb: Dictionary = wt.skin(wt.BRICK, Vector4(0.0, 0.0, 1.0, 0.9))
floor_ = wt.hall(-160.0, 1440.0, CEIL, GROUND, BACK, {"gaps": [Rect2(784.0, -166.0, 32.0, 32.0)], "pits": [Rect2(-160.0, BACK, 1600.0, 150.0)]})      # 천장과 바닥. 맨홀 자리를 뚫는다
wt.light_well(800.0, CEIL, -150.0, 16.0, {"up": 30.0, "power": 180000.0, "back": 0.10, "spread": 4.0})      # 꼭대기 맨홀. 발판이 없는 x 720~900 으로 떨어져 벽을 훑는다. 주광원
wt.wall_with(-160.0, 1440.0, CEIL, 1300.0, BACK, Kit.M.CONCRETE, dry, [wt.bore(980.0, 560.0, BACK, 44.0, {"skin": dry}), wt.bore(300.0, 720.0, BACK, 34.0, {"skin": dry})])
wt.wall_with(-160.0, 1440.0, 1300.0, GROUND, BACK, Kit.M.BRICK, wetb, [wt.confluence(860.0, 1960.0, BACK, 170.0, {"skin": wetb, "fall": GROUND + 7.0})])      # 동심원 벽돌의 합류정
for e in [[CEIL + 60.0, 0.36], [900.0, 0.40], [1700.0, 0.65]]: wt.fill(-160.0, 1440.0, e[0], e[1])      # 앞에서 받치는 약한 빛. 어두운 벽돌 쪽을 더 준다
for d in D: wt.ledge(d.x, d.y, d.z, BACK, 6.4, {"moss": d.z > 1500.0, "spikes": map["spikes"]})      # 관 입구의 턱. 가시가 난 턱에는 도랑을 내고 가시를 세운다
wt.bulkhead(Vector3(700.0, 1690.0, BACK), 9.0, 110.0, 60.0)                           # 합류정 옆의 벽등
wt.rungs(1100.0, 780.0, 1270.0, BACK)                                                 # 오른쪽의 작은 발판을 잇는 디딤쇠
k.mark(Kit.K.TIDE, Vector3(640.0, 1560.0, BACK), Vector2(700.0, 40.0), Kit.F.WALL, Color(0.24, 0.22, 0.17), 0.8)      # 물이 찼던 줄
wt.water(-160.0, 1440.0, GROUND + 7.0, BACK, -90.0, {"wall": BACK})                    # 바닥 안쪽에 고인 물이 위의 빛을 되비춘다
```

**`subway_0`** 너비 2000, 바닥 420, 천장 60. 왼쪽은 역의 타일 벽이고, 오른쪽으로 갈수록 SILO-7 의 관이 타일을 덮는다.
```gdscript
var tile: Dictionary = rl.skin(Color(0.46, 0.45, 0.40), Vector4(0.0, 0.0, 0.9, 0.35))
floor_ = rl.hall(-160.0, 2160.0, CEIL, GROUND, BACK, {"floor": {"tint": Color(0.17, 0.165, 0.150), "b": Vector4(64.0, 0.3, 0.0, 0.0), "takes": true}})
rl.wall_with(-160.0, 2160.0, CEIL, GROUND, BACK, Kit.M.TILE, tile)                    # 타일 벽
rl.fill(-160.0, 2160.0, CEIL + 30.0, 0.38)
rl.roundel(420.0, 200.0, BACK, 52.0, {"band": 190.0})                                 # 원형 역 표지 모자이크와 띠
rl.work_lights([Vector3(120.0, 96.0, -90.0), Vector3(520.0, 104.0, -90.0), Vector3(930.0, 98.0, -90.0), Vector3(1340.0, 106.0, -90.0), Vector3(1800.0, 98.0, -90.0)], [1, 4], {"power": 260.0, "glow": glow})      # 임시 작업등 줄. 다섯에 둘만 켠다
rl.dead_tube(300.0, 110.0, -150.0, CEIL)                                              # 꺼진 형광등. 마지막에 42.0, true 를 더 적으면 한쪽이 끊겨 처진다
for d in D: rl.platform(d.x, d.y, d.z, GROUND, BACK, 6.4, {"tile": 1})                # 승강장 가장자리의 콘크리트 턱
rl.stairs(960.0, GROUND, BACK, BACK + 110.0, 38, 1.0, {"blocked": true})              # 막힌 계단. 위에서 가로등빛이 샌다
rl.column(700.0, CEIL, D[0].z, -150.0)
rl.bench(250.0, GROUND, -190.0)
wt.main_pipe([Vector3(1500.0, 150.0, BACK), Vector3(1500.0, 150.0, BACK + 26.0), Vector3(2160.0, 150.0, BACK + 26.0)], 17.0, GROUND, {"wall": BACK})      # 타일을 덮는 SILO-7 배관. 벽에서 나와 화면 밖으로 간다
```

**`subway_1`** 너비 4600, 바닥 420, 천장 60. 열차가 요원의 줄을 지나간다. 벽의 대피 칸 다섯은 장치가 짓는다. 지금 방의 선로는 요원의 발밑에 있고 벽은 43 물러나 있다("선로를 달리는 열차" 절). 아래 본보기는 부품을 부르는 법만 본다.
```gdscript
var tile: Dictionary = rl.skin(Color(0.40, 0.40, 0.36), Vector4(0.0, 0.0, 1.0, 0.5))
var ring: Dictionary = rl.skin(Parts.CONC_DARK, Vector4(150.0, 100.0, 0.9, 0.8))
floor_ = rl.hall(-160.0, 4760.0, CEIL, GROUND + 9.0, BACK, {"deep": 280.0, "z1": 58.0, "roof_z": 9.0, "lip": false, "mat": Kit.M.GRAVEL, "floor": {"tint": Color(0.105, 0.089, 0.071), "b": Vector4(1.0, 4.4, 0.3, 0.5)}})      # 바닥은 자갈이다
floor_ = rl.track(-160.0, 4760.0, GROUND + rl.RAIL_TOP, 12.0, {"worn": true, "bed": 12.0, "wide": 46.0})      # 레일의 윗면이 밟는 선이다. 대피 칸의 푸른 띠도 이 높이에 깔린다
rl.wall_with(-160.0, 420.0, CEIL, GROUND + 9.0, BACK, Kit.M.TILE, tile)               # 역의 타일이 여기서 끊긴다
rl.wall_with(420.0, 4760.0, CEIL, GROUND + 9.0, BACK, Kit.M.CONCRETE, ring, [rl.portal(4270.0, GROUND + 9.0, BACK, 84.0, 70.0, 50.0, {"skin": ring})])      # 맨 콘크리트와 끝의 연결 통로
rl.track(4040.0, 4520.0, GROUND + 9.0, -400.0)                                        # 통로 너머 옆 선로에 환승홀의 객차가 서 있다
rl.carriage(4400.0, GROUND + 3.0, -352.0)
rl.haunch(420.0, 4760.0, CEIL, BACK, 60.0)                                            # 천장과 벽 사이의 둥근 모서리
rl.fill(-160.0, 4760.0, CEIL + 30.0, 0.40)
for x in [420.0, 1330.0, 1690.0, 2900.0, 3560.0]: rl.rib(x, CEIL, GROUND + 9.0, BACK, {"r": 60.0})      # 터널의 뼈대. 간격을 흩는다
var clear: Array = map["cover_niches"].map(func(x: float) -> Array: return [x - 114.0, x + 114.0])      # 대피 칸 앞에는 받침벽을 세우지 않는다
for i in [0, 1, 2]: rl.fragment(D[i].x, D[i].y, D[i].z, GROUND + 6.0, BACK, 6.4, 0, {"clear": clear})      # 끊어진 승강장 조각
for i in [3, 4, 5]: rl.stand(D[i].x, D[i].y, D[i].z, GROUND + 6.0, -70.0)             # 선로 옆 점검 단
rl.ad_frame(1800.0, 200.0, BACK, 190.0, 84.0, {"tear": 0.55})                         # 찢어진 대형 광고판
for e in [[300.0, 160.0], [980.0, 160.0], [2680.0, 50.0], [3300.0, 110.0], [3860.0, 160.0]]: rl.bulkhead(Vector3(e[0], 170.0, BACK), 9.0, e[1], 60.0)      # 작업등. 가운데 구간은 어둡다. 주광원
rl.cables(500.0, 1580.0, 150.0, BACK)                                                 # 전선 다발. 양 끝은 배전함으로 들어간다
rl.semaphore(3420.0, GROUND + 6.0, BACK + 20.0, 120.0)                                # 꺼진 신호등 기둥. 켜진 신호등은 게임이 그린다
```

**`subway_2`** 너비 2600, 바닥 420, 천장 30. 발판이 되는 객차 지붕이 바닥에서 212 위라서 객차를 높은 선로에 세운다.
```gdscript
var tile: Dictionary = rl.skin(Color(0.40, 0.40, 0.36), Vector4(0.0, 0.0, 1.0, 0.45))
floor_ = rl.hall(-160.0, 2760.0, CEIL, GROUND, BACK, {"floor": {"tint": Color(0.17, 0.165, 0.150), "b": Vector4(64.0, 0.3, 0.0, 0.0), "takes": true}})
rl.wall_with(-160.0, 2760.0, CEIL, GROUND, BACK, Kit.M.TILE, tile, [rl.bored(2290.0, GROUND, BACK, 116.0, {"skin": tile, "power": 420.0})])      # 끝의 진입 갱구
rl.fill(-160.0, 2760.0, CEIL + 30.0, 0.36)
rl.viaduct(-160.0, 2120.0, D[0].z + rl.ROOF, GROUND)                                  # 높은 선로와 그 다리
rl.carriage(600.0, D[0].z + rl.ROOF, 6.4, {"long": 700.0, "open": [1], "foggy": [3]})               # 불 켜진 객차. 기구 하나에 34. 주광원
rl.carriage(1700.0, D[1].z + rl.ROOF, 6.4, {"long": 700.0, "power": 20.0, "dead": [1, 4]})          # 반쯤 꺼진 객차
for i in [2, 3]: rl.stand(D[i].x, D[i].y, D[i].z, D[0].z + rl.ROOF + 5.0, -34.0)      # 객차 문 밑의 디딤판. 선로 위에 선다
rl.stand(D[4].x, D[4].y, D[4].z, GROUND, -30.0)                                       # 다리 옆의 점검 단
rl.work_lights([Vector3(980.0, 96.0, -90.0), Vector3(1190.0, 104.0, -90.0), Vector3(1400.0, 98.0, -90.0)], [1], {"power": 260.0, "glow": glow})
```

**`watchtower_0`** 너비 1280, 바닥 2380(높이 2500, 위로 오른다). 발판 스물여섯 가운데 열여덟이 철탑에, 넷이 비계에, 넷이 둥지에 달린다.
```gdscript
s.sky({"horizon": GROUND - 130.0, "moon": Vector4(250.0, GROUND - 450.0, 19.0, 0.19)})
s.city(-40.0, 1320.0, GROUND + 10.0, 40.0, 130.0, 0.98, {"seed": 6})                  # 아주 먼 도시
s.silo(960.0, GROUND + 60.0, 360.0, 0.90)                                             # 골조 사이로 오르는 내내 보이는 본체
s.works(60.0, 620.0, GROUND + 40.0, 200.0, 0.62, {"seed": 8})                         # 땅 가까이의 저장 탱크와 굴뚝
s.moonlight(Vector3(640.0, 1200.0, 0.0), Vector3(-0.7, -1.0, 1.4), 0.40, 8)
st.skylight(0.0, 1280.0, 700.0, 0.20)
floor_ = st.road(-160.0, 1440.0, GROUND, -320.0)
var t: Dictionary = st.tower(620.0, D[21].z + 27.0, GROUND, -150.0, {"low": 250.0, "high": 172.0, "depth": 0.34, "leg": 7.0, "panels": 9})      # 철탑
st.switchback(620.0, D[21].z + 27.0, GROUND, -150.0)                                  # 탑 속의 계단
st.control_room(620.0, D[21].z - 16.0, -190.0, {"r": 140.0, "walk": 28.0, "head": 112.0})      # 꼭대기의 팔각 관제실. 주광원
for i in [0, 1, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21]: st.landing(D[i].x, D[i].y, D[i].z, t)      # 철탑에 붙은 정비 참
st.scaffold(84.0, 416.0, GROUND, [[D[2].z, D[2].x, D[2].y], [D[3].z, D[3].x, D[3].y], [D[4].z, D[4].x, D[4].y], [D[5].z, D[5].x, D[5].y]], -60.0, 6.4, {"tie": 400.0})      # 왼쪽 바깥 비계
st.nest(1150.0, D[24].z, GROUND, -44.0, 6.4, {"dir": -1.0})                           # 저격수 둥지. 기둥 하나에 둘이면 아래 것은 mast 를 끈다
st.nest(1150.0, D[22].z, GROUND, -44.0, 6.4, {"mast": false, "dir": -1.0})
st.nest(120.0, D[23].z, GROUND, -120.0)
st.nest(120.0, D[25].z, GROUND, -120.0, 6.4, {"mast": false})
```

**`parking_lot_0`** 너비 5600, 바닥 600, 천장 140. 왼쪽의 경사로로 내려와 빈 주차 구획과 정비 칸과 세차 칸을 지나 경비 부스로 간다. 셔터 셋(x 760, 1750, 4530)은 장치가 짓는다. 아래의 토막은 너비가 3000이던 때의 것이고, 지금 것은 `tools/bake/rooms/parking_lot_0.gd` 에 있다.
```gdscript
# 낱말: {"1": ["11", 120, true], "2": ["12", 120, true], "3": ["13", 120, true], "4": ["14", 120, true]}
var conc: Dictionary = st.skin(Parts.CONC, Vector4(150.0, 100.0, 0.9, 0.6))
floor_ = st.hall(-460.0, 3160.0, CEIL, GROUND, BACK, {"deep": 420.0})                          # 천장과 바닥. 경사로 자리까지 깊고 먼 벽만큼 넓다
st.wall_with(-460.0, 520.0, CEIL, GROUND, -640.0, Kit.M.CONCRETE, conc)               # 경사로 뒤의 먼 벽
st.wall_with(470.0, 3160.0, CEIL, GROUND, BACK, Kit.M.CONCRETE, conc)
st.fill(-160.0, 3160.0, CEIL + 30.0, 0.38)
st.ramp(230.0, CEIL, GROUND, -400.0, {"r": 186.0})                                    # 지상으로 오르는 나선 경사로
st.bulkhead(Vector3(20.0, 400.0, -640.0), 12.0, 420.0, 60.0)                          # 먼 벽의 등. 앞의 나선이 윤곽으로 선다
for i in [0, 1, 2, 3, 4, 5, 6]: st.hung_deck(D[i].x, D[i].y, D[i].z, CEIL)            # 천장에 매단 점검 발판
for i in [7, 8]: st.stand(D[i].x, D[i].y, D[i].z, GROUND, -46.0)                      # 낮은 디딤 둘
st.duct(600.0, 2720.0, CEIL + 56.0, -210.0, -150.0, 34.0, CEIL)                       # 천장 덕트
for x in [560.0, 1060.0, 1640.0, 2320.0]: st.bulkhead(Vector3(x, 330.0, BACK), 9.0, 160.0 if x == 1640.0 else 70.0, 90.0)      # 나트륨 벽부등. 하나만 세게 켠다. 주광원
st.bays(860.0, 5, 128.0, GROUND, -200.0, -20.0, ["1", "2", "3", "4"])                 # 주차 구획과 바닥 번호. 낱말은 words.json
for x in [924.0, 1180.0]: st.wheel_stop(x, GROUND, -196.0)
st.car(2010.0, GROUND, -150.0, -1.0, 0, {"dust": 0.8, "blocks": true})                # 바퀴 빠진 승용차. 밟을 수 있어 보이지 않게 z -100 보다 뒤에 둔다
st.booth(2670.0, GROUND, -170.0, {"power": 90.0, "spill": 14.0})                      # 시설 쪽 경비 부스
```

**`demolition_zone_0`** 너비 3200, 바닥 600. 머리 위에서 잔해가 떨어지는 두 구간(x 700~1500, 1800~2800) 위의 깨진 바닥판은 장치(`dev.mount`)가 짓는다.
```gdscript
s.sky({"clouds": 0.7})
s.city(-40.0, 1500.0, 500.0, 40.0, 150.0, 0.90, {"seed": 11})
s.crane(1180.0, 640.0, 430.0, 250.0, 0.62, -1.0)                                      # 빈터 너머의 타워 크레인
s.moonlight(Vector3(1600.0, 400.0, 0.0), Vector3(0.4, -0.9, 1.4), 0.20, 8)
st.skylight(0.0, 3200.0, 400.0, 0.18)
floor_ = st.road(-160.0, 3360.0, GROUND, BACK - 260.0, 9.0, {"mat": Kit.M.GRAVEL, "tint": Color(0.092, 0.078, 0.062), "b": Vector4(0.6, 4.2, 0.2, 0.0), "curb": false})      # 흙과 자갈의 땅. 건물보다 뒤까지 깐다
ru.cutaway(-160.0, 660.0, GROUND, BACK - 200.0, BACK, {"floors": 5})                  # 벽이 뜯겨 층 단면이 드러난 건물
ru.fill(-160.0, 1480.0, 60.0, 0.24)                                                   # 방 속의 벽지와 타일이 읽히게 앞에서 받친다
var conc: Dictionary = ru.skin(Parts.CONC, Vector4(130.0, 92.0, 0.9, 0.6))
ru.wall_with(660.0, 1480.0, -300.0, GROUND, BACK, Kit.M.CONCRETE, conc, [ru.torn_wall(820.0, 1280.0, 90.0, 500.0, BACK, 1050.0, 300.0, 130.0, {"skin": conc})])      # 뚫린 벽
ru.stub_wall(1880.0, 2420.0, 60.0, GROUND, BACK, 1)                                   # 헐리다 만 벽
for i in [0, 2, 4, 6, 7]: ru.remnant(D[i].x, D[i].y, D[i].z, GROUND, -70.0)           # 끊긴 기둥에 얹힌 바닥판 조각
for i in [1, 3, 5]: st.scaffold(D[i].x, D[i].y, GROUND, [D[i].z], BACK)               # 비계 발판
st.tripod_lamp(1600.0, GROUND, -90.0, Vector3(1080.0, 330.0, BACK), {"power": 2600.0, "plug": st.generator(1720.0, GROUND, -130.0), "glow": glow})      # 공사 투광등과 발전기. 주광원
for e in [[600.0, 60.0, 34.0], [1960.0, 70.0, 40.0], [2660.0, 80.0, 46.0]]: ru.rubble(e[0], GROUND, -130.0, e[1], e[2], {"brick": 0.4})
ru.hoarding(2780.0, 3360.0, GROUND, -230.0, {"gone": [1]})                            # 끝의 가림막
```

**`demolition_zone_1`** 너비 2800, 바닥 600. 잔해는 머리 위를 지나는 컨베이어에서 떨어지고(x 480~1240, 1480~2620) 가운데 캐노피 밑만 쉴 자리다.
```gdscript
s.sky({"clouds": 0.7})
s.city(-40.0, 1500.0, 500.0, 50.0, 170.0, 0.90, {"seed": 13, "big": 0.6})
s.moonlight(Vector3(1400.0, 400.0, 0.0), Vector3(-0.4, -0.9, 1.4), 0.20, 8)
st.skylight(0.0, 2800.0, 400.0, 0.18)
floor_ = st.road(-160.0, 2960.0, GROUND, BACK - 160.0, 9.0, {"mat": Kit.M.GRAVEL, "tint": Color(0.092, 0.078, 0.062), "b": Vector4(0.6, 4.2, 0.2, 0.0), "curb": false})
ru.crusher(330.0, GROUND, -170.0, 1.0)                                                # 파쇄기. 가운데에서 왼쪽 224, 오른쪽 290, 위 136
ru.conveyor(Vector3(430.0, 470.0, -170.0), Vector3(1260.0, 110.0, -170.0), {"legs": [760.0, 1010.0], "foot": GROUND})      # 머리 위로 오르는 붐
ru.conveyor(Vector3(1470.0, 120.0, -170.0), Vector3(2640.0, 90.0, -170.0), {"legs": [1580.0, 1960.0, 2230.0, 2560.0], "foot": GROUND})
var roof: float = ru.canopy(1200.0, 1520.0, 250.0, GROUND, -210.0, -20.0)             # 양철 캐노피. 천장 높이를 돌려준다
st.shade_lamp(Vector3(1360.0, 330.0, -110.0), 22.0, 1000.0, 330.0 - roof, {"rope": true, "glow": glow})      # 캐노피 밑 작업등. 주광원
ru.truss_walk(D[2].x, D[2].y, D[2].z, -60.0, 6.4, {"hang": roof})                     # 캐노피에 매단 트러스 발판
for i in [0, 1, 3, 4, 5]: ru.plate_bridge(D[i].x, D[i].y, D[i].z, GROUND, -60.0)      # 잔해에 걸친 철판
for e in [[1900.0, 120.0, 90.0], [2420.0, 90.0, 60.0]]: ru.rubble(e[0], GROUND, -200.0, e[1], e[2], {"brick": 0.3})
```

**`pump_station_0`** 너비 6200, 바닥 600, 천장 110. 왼쪽부터 걸름망, 펌프 홀, 방류 수문이다.
```gdscript
s.sky({})
s.city(900.0, 2700.0, 520.0, 50.0, 170.0, 0.90, {"seed": 21, "mirror": true})         # 방류구 너머 강 건너의 불빛
var conc: Dictionary = wt.skin(Parts.CONC, Vector4(150.0, 100.0, 0.9, 0.7))
floor_ = wt.hall(-160.0, 6360.0, CEIL, GROUND, BACK, {"earth": false})
wt.wall_with(-160.0, 6360.0, CEIL, GROUND, BACK, Kit.M.CONCRETE, conc, [wt.brick_arch(265.0, GROUND, BACK, 110.0, 80.0, 220.0, {"skin": conc}), wt.bore(5860.0, 470.0, BACK, 90.0, {"skin": conc, "open": true, "wet": 0.2})])      # 왼쪽의 취수구와 끝의 뚫린 방류구
wt.fill(-160.0, 6360.0, CEIL + 30.0, 0.34)
wt.trash_rack(130.0, 400.0, 330.0, GROUND, BACK + 36.0)                               # 취수구를 막은 걸름망
for x in [1320.0, 2480.0, 4330.0]:
	var out: Vector3 = wt.pump(x, 584.0, -170.0, {"up": 330.0})                       # 달팽이 펌프. 큰 관이 물리는 자리를 돌려준다
	wt.main_pipe([out, Vector3(out.x, 262.0, out.z), Vector3(x + 620.0, 262.0, out.z), Vector3(x + 620.0, CEIL, out.z)], 21.0, GROUND, {"wall": BACK})
for e in map["discharge_jets"]: wt.main_pipe([Vector3(e["x"], CEIL - 6.0, -13.0), Vector3(e["x"], GROUND - 88.0, -13.0)], 12.0, GROUND, {"saddle": false})      # 게임이 그리는 방류구의 급수관을 천장까지 잇는다
wt.gauge_board(2100.0, GROUND, BACK, {"power": 300.0})                                # 계기반과 갓등. 주광원
for x in [620.0, 3420.0, 4780.0]: st.shade_lamp(Vector3(x, 300.0, -150.0), 20.0, 500.0, 300.0 - CEIL, {"glow": glow})      # 홀의 갓등. 계기반보다 약하다
for i in D.size(): wt.pipe_bridge(D[i].x, D[i].y, D[i].z, GROUND, BACK, {"right": "ceil" if i % 3 == 1 else "floor", "ceil": CEIL})      # 배관 위 점검 보도
wt.sluice(5460.0, GROUND, BACK, 110.0, 120.0, {"open": 0.3})                          # 방류 수문
```

**`perimeter_0`** 너비 3600, 바닥 600. 왼쪽은 숲과 넓은 하늘이고 오른쪽 끝이 정문이다. 땅을 훑는 등은 게임이 그린다. 이 방은 다 지었으므로 `rooms/perimeter_0.gd`를 야외의 본보기로 본다. 아래는 처음의 토막이다. 지금은 외벽을 울타리 너머로 물려 비스듬히 세웠고, 길 아래에 배수로를 팠고, 벽등 아홉의 간격과 밝기를 저마다 다르게 두었다.
```gdscript
s.sky({"moon": Vector4(420.0, 160.0, 19.0, 0.19)})
s.trees(-40.0, 1100.0, 640.0, 260.0, 0.62, {"seed": 7, "pines": 0.8})                 # 울타리 너머 숲. pines 는 바늘잎나무의 비율이다
s.silo(1720.0, 650.0, 300.0, 0.62)                                                    # 정문 틈의 안마당 쪽
s.moonlight(Vector3(1800.0, 400.0, 0.0), Vector3(-0.5, -0.9, 1.4), 0.22, 8)
st.skylight(0.0, 3600.0, 400.0, 0.20)
floor_ = st.road(-160.0, 3760.0, GROUND, BACK - 60.0)
st.fence(-160.0, 960.0, GROUND, -200.0)
var face: Dictionary = st.skin(Parts.CONC, Vector4(180.0, 140.0, 0.9, 0.6))
st.wall_with(960.0, 2920.0, 40.0, GROUND, BACK, Kit.M.CONCRETE, face)                 # 다가오는 외벽
for i in [1, 3, 6]: wt.headwall(D[i].x, D[i].y, D[i].z, GROUND, BACK)                 # 외벽 배수 구조물의 윗면
for i in [2, 4, 5]: st.shelf(D[i].x, D[i].y, D[i].z, BACK)                            # 점검 사다리 참
st.stand(D[0].x, D[0].y, D[0].z, GROUND, -60.0)
wt.rungs(1690.0, D[2].z, GROUND, BACK)                                                # 참으로 오르는 디딤쇠
st.booth(2975.0, GROUND, -170.0, {"power": 90.0, "spill": 14.0})                      # 정문 초소. 주광원
st.gate(3060.0, 3390.0, GROUND, -200.0, {"gap": 70.0, "lamp": 30.0})                  # 조금 열린 정문
st.boom_gate(3040.0, GROUND, -60.0, 1.0, 160.0)                                       # 내려진 차단봉
for x in [2380.0, 2490.0]: st.jersey(x, GROUND, -110.0)
```

**`training`** 너비 3800, 바닥 600, 천장 20(튜토리얼). 배치 자료가 `MapData` 에 없으므로 자리를 손으로 적었다. 진짜 자리는 `scripts/Tutorial.gd` 와 `scripts/gfx/rooms/Training.gd` 에 있다.
```gdscript
var conc: Dictionary = dr.skin(Parts.CONC, Vector4(150.0, 100.0, 0.7, 0.4))
floor_ = dr.hall(-160.0, 3960.0, CEIL, GROUND, BACK, {"earth": false, "spikes": [{"x": 3210.0, "w": 100.0}], "floor": {"tint": Color(0.170, 0.168, 0.162), "b": Vector4(120.0, 0.0, 0.0, 0.0), "takes": true}})
dr.wall_with(-160.0, 3960.0, CEIL, GROUND, BACK, Kit.M.CONCRETE, conc, [dr.observation(330.0, 800.0, 98.0, 222.0, BACK, {"power": 150.0}), dr.observation(1660.0, 2130.0, 98.0, 222.0, BACK, {"power": 0.0}), dr.observation(2740.0, 3110.0, 98.0, 222.0, BACK, {"power": 0.0})])      # 관찰실의 긴 창 셋
dr.fill(-160.0, 3960.0, CEIL + 60.0, 0.16)
dr.lockers(28.0, GROUND, BACK, 3)                                                     # 옷장
dr.ply_wall(236.0, GROUND, -170.0, 9, 2, [[2, "door"], [6, "window"]])                # 합판 벽
dr.ply_wall(760.0, GROUND, -190.0, 5, 2, [[2, "window"]])
dr.ply_wall(1690.0, GROUND, -170.0, 10, 2, [[7, "window"]])
dr.ply_wall(2196.0, GROUND, -170.0, 12, 3, [[1, "window"], [4, "door"], [8, "window"], [10, "window"]])
dr.ply_wall(3110.0, GROUND, -170.0, 6, 2, [[4, "window"]])
dr.target_rail(1852.0, 2122.0, 290.0, -140.0, CEIL)                                   # 표적을 매단 레일
for e in [[1886.0, 0.86], [1976.0, 1.0], [2070.0, 0.78]]: dr.paper_target(e[0], 290.0, -140.0, e[1])
dr.sandbags(1958.0, GROUND, -60.0, 5, 3)
dr.sandbags(3470.0, GROUND, -60.0, 4, 2)
dr.blast_bay(2716.0, 3056.0, GROUND, -190.0)                                          # 폭파 칸
for e in [[1050.0, 510.0, 180.0], [1300.0, 400.0, 160.0], [1500.0, 310.0, 160.0]]: st.scaffold(e[0] - e[2] * 0.5, e[0] + e[2] * 0.5, GROUND, [e[1] - 12.0], BACK)      # 점프 발판 셋
for x in [420.0, 1290.0, 1850.0, 2430.0, 2880.0, 3290.0]: st.shade_lamp(Vector3(x, 268.0, -110.0), 22.0, 1000.0, 268.0 - CEIL, {"rope": true, "glow": glow})      # 갓등 여섯. 주광원
```

### 부품의 이름과 인자

자주 쓰는 인자만 적었다. 나머지 인자의 뜻과 기본값은 함수 위의 주석에 있다. `{ }` 속은 이름을 붙여 넘기는 선택 인자다. 기둥, 보, 난간, 사다리, 배선은 견본 방이 쓰는 `Parts.gd`의 것을 그대로 쓴다.

**공통(`Common.gd`)**

| 부르는 법 | 무엇 |
|---|---|
| `hall(x0, x1, 천장, 바닥, back, {deep, earth, floor, roof, gaps, pits, spikes, z1, roof_z})` | 실내의 천장과 바닥을 화면 밖까지 채운다. `gaps`와 `pits`는 천장과 바닥에 뚫을 네모 `Rect2(x, z, 너비, 깊이)`의 배열이다. `spikes`에 배치 자료의 가시를 넘기면 바닥에 난 것만 골라 도랑을 내고 가시를 세운다. `earth`를 끄면 바닥 아래가 흙이 아니라 콘크리트다. 바닥의 덩어리 번호를 돌려준다. 바닥은 벽 밑에서 끊기므로(`deep` 4), 벽 너머까지 이어져 보여야 하는 방만 `deep`을 늘린다. |
| `skin(색, b)`, `wall_with(x0, x1, y0, y1, z, 재질, skin, [뚫는 부품들])` | 구멍 난 벽. 벽을 뚫는 부품(`bore`, `brick_arch`, `confluence`, `portal`, `adit`, `bored`, `torn_wall`, `observation`)이 돌려준 네모를 모아 넘기면 나머지를 채운다. |
| `road(x0, x1, y, z0, z1, {mat, tint, b, curb, lip})` | 앞이 잘려 보이는 땅. 위에서부터 포장, 깬 자갈, 흙이다. 땅의 덩어리 번호를 돌려준다. |
| `shelf(x0, x1, y, z0, z1, {on, feet, solid, rail})` | 벽에 까치발로 붙인 격자 발판. `on`에 벽의 네모를 주면 벽이 있는 데에만 까치발이 선다. |
| `stand(x0, x1, y, foot, z0, z1, {feet, solid, rail})` | 제 다리로 선 발판. `foot`은 다리가 닿는 y다. |
| `slab(x0, x1, y, z0, z1, cut, {thick, bars, lip})` | 끝이 뜯겨 철근이 나온 바닥판. `cut`은 뜯긴 쪽(1 오른쪽, -1 왼쪽, 0 둘 다)이다. |
| `run(점들, r, {bend, ring})`, `collar(자리, r, 방향)` | 꺾이는 관, 관이 벽으로 들어가는 자리의 덮개 |
| `fill`, `skylight`, `bulb`, `shade_lamp`, `bulkhead`, `lens` | 빛과 등. 아래 "빛의 세기"에 있다. |
| `rod`, `bar`, `dull`, `post`, `disc`, `base`, `grating`, `lip`, `rebar`, `rebars` | 새 부품을 만들 때 쓰는 조각 |

**거리와 옥상(`Street.gd`)**

| 부르는 법 | 무엇 |
|---|---|
| `lamp_post(x, y, z, dir, {h 256, arm 62, lean, power 2400})` | 가로등. 등의 자리를 돌려준다. |
| `wall_lamp(벽 위의 자리, reach 44, {power 900, yaw 28, feed 60})` | 벽에서 팔을 내민 등 |
| `tripod_lamp(x, y, z, 비출 자리, {power 1300, h 104, plug})`, `generator(x, y, z)` | 공사 투광등과 발전기. `generator`가 돌려준 자리를 `plug`에 주면 전선이 땅을 기어간다. |
| `pole(x, y, z, {h 290, guy})`, `wires(a, b, 처짐)` | 전신주와 전선 |
| `fence(x0, x1, y, z, {holes, posts, coil})`, `gate(x0, x1, y, z, {gap, lamp})`, `boom_gate(x, y, z, dir, 길이, 들린 각)`, `jersey(x, y, z, 반 길이, 각)` | 철조망 울타리, 옆으로 미는 정문, 차단봉, 방호벽 |
| `scaffold(x0, x1, 땅, [널의 높이], z0, z1, {posts, tie, rail})` | 비계. 높이를 `[y, x0, x1]`로 적으면 그 사이에만 널을 깐다. 뒤에 벽이 없으면 `tie`에 붙들 기둥의 x를 적는다. |
| `window(x, y, z, w, h, {lit, style, broken, bars, spill})`, `door(x, y, z, {power 150, cold})` | 창과 철제 정비문 |
| `downpipe(x, y0, y1, z)`, `aircon(x, y, z, {hang, dir})`, `roof_unit(x, y, z)`, `water_tank(x, y, z)`, `parapet(x0, x1, y, z0, z1)`, `machine_room(x0, x1, y, z0, z1, {door, vent, ladder})` | 빗물관, 실외기, 옥상의 공조기와 물탱크와 난간벽과 기계실 |
| `terrace(x0, x1, y, foot, z1, {back, mat, lit, walk, windows})`, `terraces(D, GROUND)` | 옥상 하나와 그 아래 몸통. `terraces`는 넓은 발판을 모두 옥상으로 지어 벽의 네모들을 돌려준다. |
| `manhole(x, y, z, r, 열림)`, `dumpster(x, y, z)`, `bags(x, y, z, n)`, `duct(x0, x1, y, z0, z1, h, 천장)` | 맨홀, 쓰레기통, 쓰레기 자루, 천장 덕트 |
| `bays(x0, n, 폭, y, z0, z1, 낱말들)`, `wheel_stop(x, y, z)`, `ramp(x, y0, y1, z, {r 186})`, `hung_deck(x0, x1, y, 천장)` | 주차 구획과 바닥 번호, 멈춤턱, 나선 경사로, 천장에 매단 발판 |
| `car(x, y, z, dir, 종류, {dust, blocks, on})`, `truck(x, y, z, dir)` | 승용차(0)와 승합차(1), 화물차. 앞뒤 끝면과 지붕까지 굽는다. 승합차는 앞이 가파른 차라서 앞창이 끝면 한 장에 담긴다. 지붕은 땅에서 62px 이라 y 536 의 낮은 발판 밑에 세우면 짐받이가 꼭 얹힌다 |
| `booth(x, y, z, {power 90, spill 14})`, `control_room(x, y, z, {r, walk, head, power 105})` | 초소, 팔각 관제실. 관제실은 밑판의 두께가 16이라서 발판 위에 얹을 때 `y`를 발판의 윗면 - 16으로 적고, 회랑의 앞 끝(`z + r + walk`)이 0보다 뒤에 오게 한다 |
| `tower(x, y0, y1, z, {low, high, depth, leg})`, `landing(x0, x1, y, 탑)`, `nest(x, y, foot, z, z1, {mast, power 60})`, `switchback(x, y0, y1, z)` | 철탑, 철탑에 붙인 발판, 저격수 둥지, 탑 속의 계단 |

**지하철(`Rail.gd`)**

| 부르는 법 | 무엇 |
|---|---|
| `track(x0, x1, y, z, {bed, wide, worn, third, gone})` | 선로와 침목과 자갈. y는 침목의 윗면이고 레일의 윗면은 `RAIL_TOP`(5.6)만큼 위다. 덩어리의 번호를 돌려주므로, `subway_1`처럼 레일의 윗면을 밟는 방은 그것을 `floor_`로 쓴다. 자갈 바닥의 번호를 쓰면 대피 칸 앞의 푸른 띠가 그림에서 빠진다. |
| `platform(x0, x1, y, foot, z0, z1, {tile, holes})`, `fragment(x0, x1, y, foot, z0, z1, cut, {clear})` | 승강장, 끊어진 승강장 조각. `clear`에 대피 칸의 구간을 주면 받침이 입구를 막지 않는다. |
| `viaduct(x0, x1, y, foot, z1, {legs})` | 높은 선로와 그 다리. 객차의 지붕을 높이 올려야 할 때 밑을 채운다. |
| `carriage(x, y, z1, {long 624, power 34, dead, open, foggy, cab})`, `gangway(x0, x1, y, z1, 덮개)` | 객차 한 량과 두 객차 사이의 이음. y는 레일의 윗면이고 지붕은 `ROOF`(122)만큼 위다. 객차를 세울 선로의 z는 `z1 - CAR_Z`(55)다. |
| `rib(x, 천장, 바닥, z0, {r, leg, steel, cap, from})`, `haunch(x0, x1, y0, z0, r, {from})`, `portal(x, y, z, r, leg, deep)`, `adit(x, y, z, r, {power 220})`, `bored(x, y, z, r, {power 420})` | 터널의 뼈대(`leg`는 기둥의 오른쪽 반 폭, `steel`이면 녹슨 강재, `cap`은 굴이 끝나 잘린 끝이 보이는 쪽), 둥근 귀퉁이(`from`은 벽에서 이만큼 나온 데부터 짓는다), 아치 통로, 널로 버틴 갱구, 둥근 갱구 |
| `column(x, y0, y1, z)`, `bench(x, y, z)`, `roundel(x, y, z, r, {band})`, `ad_frame(x, y, z, 반 너비, 반 높이, {tear})`, `dead_tube(x, y, z, 천장, 반 길이, 처짐)` | 타일 기둥, 의자, 원형 역 표지, 광고판, 꺼진 형광등 |
| `cables(x0, x1, y, z, {n, ends})`, `semaphore(x, y, z, h)`, `work_lights(걸 자리들, 켤 차례, {power 120})`, `stairs(x, y, z0, z1, 단, dir, {blocked, leak})` | 전선 다발, 꺼진 신호등, 임시 작업등 줄, 막힌 계단 |

**하수도와 펌프장(`Water.gd`)**

| 부르는 법 | 무엇 |
|---|---|
| `water(x0, x1, y, z0, z1, {wall, foam, flow, gloss, tint})`, `fall(x, y0, y1, z, 반 너비)`, `sheet(x, y0, y1, z, 반 너비, 양)` | 물, 떨어지는 물줄기, 벽을 타는 물의 막 |
| `pipe_mouth(x, y, z, r, {grille, flap, drip})`, `bore(x, y, z, r, {open, wet})`, `brick_arch(x, y, z, r, leg, deep)`, `confluence(x, y, z, r, {fall})` | 벽에서 나온 관, 벽을 뚫은 관, 벽돌 반원 아치, 동심원 벽돌의 합류정 |
| `drain_grate(x0, x1, 천장, z0, z1, {up, power 2600, lean, back})`, `light_well(x, 천장, z, r, {up, power 3200, back, spread})` | 길가의 등이 드는 격자, 맨홀에서 떨어지는 빛 |
| `ledge(x0, x1, y, z0, z1, {moss, broken, spikes})`, `headwall(x0, x1, y, foot, z0, z1, {r, drip})`, `rungs(x, y0, y1, z)` | 벽에서 내민 돌 턱(`spikes`를 주면 제 높이에 난 가시의 도랑까지 낸다), 외벽의 배수 구조물, 디딤쇠 |
| `trash_rack(x0, x1, y0, y1, z)`, `sluice(x, y, z, w, h, {open, water})` | 취수 걸름망, 수문 |
| `pump(x, y, z, {up, size})`, `main_pipe(점들, r, foot, {wall, hang, saddle})`, `gate_valve(자리, r)`, `gauge_board(x, y, z, {power 300})` | 달팽이 펌프, 굵은 관, 밸브, 계기반과 갓등. `pump`는 토출관 끝의 자리를 돌려주므로 `main_pipe`를 거기서 잇는다. 반지름이 9를 넘는 관은 벽 쪽으로 꺾지 말고 천장이나 바닥으로 보낸다. 앞뒤로 뻗은 굵은 관은 카메라가 옆에 섰을 때 굽은 데가 벌어져 속의 검은 단면이 보인다. |
| `pipe_bridge(x0, x1, y, foot, back, {left, right, ceil})`, `pipe_walk(x0, x1, y, 관의 y, z, r)` | 관 위의 점검 보도. `pipe_bridge`는 관이 바닥에서 올라와 보도 밑을 지나 다시 들어가는 데까지 한 번에 놓는다. `left`와 `right`에 `"ceil"`을 주고 `ceil`에 천장의 높이를 적으면 그 끝이 천장으로 올라간다. |

**철거 현장(`Ruin.gd`)과 훈련장(`Drill.gd`)**

| 부르는 법 | 무엇 |
|---|---|
| `torn_wall(x0, x1, y0, y1, z, 구멍 x, 구멍 y, r, {brick})`, `stub_wall(x0, x1, y0, y1, z, cut)`, `stump(x, y0, y1, z)`, `cutaway(x0, x1, y, z0, z1, {floors})` | 구멍 뚫린 벽, 헐리다 만 벽, 부서진 기둥, 층 단면이 드러난 건물 |
| `remnant(x0, x1, y, foot, z0)`, `plate_bridge(x0, x1, y, foot, z0)`, `truss_walk(x0, x1, y, z0, z1, {hang, foot})` | 발판이 되는 바닥판 조각, 잔해에 걸친 철판, 트러스 발판 |
| `rubble(x, y, z, 반 너비, 높이, {brick})`, `chunk(자리, 반 크기)`, `hoarding(x0, x1, y, z, {gone, bent})` | 잔해 더미, 콘크리트 덩이, 골함석 가림막 |
| `crusher(x, y, z, dir)`, `conveyor(꼬리, 머리, {legs, foot})`, `canopy(x0, x1, y, foot, z0, z1)` | 파쇄기, 컨베이어, 양철 캐노피. 컨베이어의 다리는 260px마다 하나쯤 세운다. |
| `ply_wall(x0, y, z, 장, 줄, [[차례, "door"]])`, `sandbags(x, y, z, n, 줄)`, `target_rail(x0, x1, y, z, 천장)`, `paper_target(x, y, z, 크기)` | 합판 벽, 모래주머니, 표적 레일과 종이 표적 |
| `blast_bay(x0, x1, y, z)`, `lockers(x, y, z, n)`, `observation(x0, x1, y0, y1, z, {power 260})` | 폭파 칸, 옷장, 관찰실의 긴 창 |

**냉각동과 응축실(`Cool.gd`)**

막 2의 주된 빛은 형광등이다. 비추는 빛의 색은 `Cool.WHITE`, 켜진 관은 `Cool.TUBE`로 적고, 기계의 칠은 `MACHINE`, 강판 벽은 `PANEL`, 덕트의 철판은 `SHEET`를 쓴다. 호박색은 나가는 문에서만 나온다.

| 부르는 법 | 무엇 |
|---|---|
| `louver(x0, x1, y0, y1, z, 기울기, {pitch, chord, posts, link, stuck})`, `actuator(자리, 막대가 있는 쪽, 길이)` | 바깥 공기를 들이는 댐퍼와 그것을 여닫는 전동기. `stuck`에 `{줄: 기울기}`를 주면 그 날개만 걸려 있다 |
| `filter_bank(x0, y1, z, 칸, 줄, 칸의 크기, 칸마다의 때와 빛)`, `filter(자리, 반 크기, 때)` | 필터를 끼운 벽, 빼 둔 필터 하나 |
| `duct(점들, r, {hang, top, wall})`, `reducer(x0, x1, y, z, r0, r1)`, `intake_box(x, 반 너비, y0, y1, z0, z1)`, `plenum(lo, hi, 이음매)` | 둥근 덕트, 굵기가 바뀌는 토막, 벽에서 나오는 함, 공기를 모으는 큰 함. 덕트가 옆벽으로 들어가면 마지막 점을 벽에 두고 `wall`을 켠다 |
| `fan_cell(x, y, r, 칸의 반 크기, z)`, `wheel(x, y, r, z, 날개 수)` | 송풍기의 구멍과 창살, 따로 도는 날개 |
| `panels(이음매의 x들, y0, y1, z, 뚫을 네모들)`, `sash(x0, x1, y0, y1, z, 세로 살, 가로 살)`, `steel(a, b, 반 너비, 반 두께)` | 강판 벽, 유리벽의 틀, 굵은 H 형강 |
| `mast_deck(기둥 x, x0, x1, y, foot, head)`, `scissor(x0, x1, y, foot)`, `hung(x0, x1, y, 천장, 막대의 x들)` | 기둥에 매달린 점검 발판, 가위처럼 접히는 작업대, 천장에 매단 창살 발판 |
| `batten(자리, 반 길이, 세기, 비추는 쪽, 천장)`, `gauge(자리, r, 바늘)`, `pilot(자리, 켜짐)` | 형광등, 계기, 작은 표시등 |
| `exchanger(x0, x1, y, z, r, {tint, ends, head, seams, straps, beds})`, `far_shell(x0, x1, y, z, r, 땅, 받침의 x들, 재질)` | 누운 원통 열교환기와, 안개 속에 멀리 누운 통. 양 끝은 볼트로 문 덮개(`"flat"`)나 둥근 경판(`"dome"`)이다 |
| `cradle(x, y, z, r, 받침 위, foot)`, `stack(x, y0, y1, z, r)` | 통을 받치는 안장과 콘크리트, 포개 놓은 두 통 사이의 받침 |
| `sight(x, y, z, r, {water, power})`, `vanes(x, y, z, r)` | 통에 낸 점검창과 그 속에서 물살에 도는 바람개비. 바람개비는 움직이는 그림에 따로 짓는다 |
| `flanged(x, y, z, r, 색)`, `hand_valve(자리, r, 관이 가는 쪽)`, `highbay(자리, r, 세기, 천장)` | 관을 맞문 플랜지, 손잡이 바퀴가 달린 밸브, 높은 천장의 등 |
| `scroll(x, y, z, r, 두께, 토출관이 닿는 높이, foot)`, `receiver(x, y, foot, z, r, {to, bands})`, `blank(x, y, z, r, 색)` | 바닥에 선 원심 송풍기, 네 다리로 선 공기 탱크, 쓰지 않는 구멍을 막은 철판 |
| `slant(a, b, y0, y1, 재질, o)`, `walk(a, b, y, 난간 색)`, `arm_deck(x0, x1, y, 보의 x들, 보가 박힌 z)` | 비스듬히 선 벽 한 면, 벽을 따라 도는 점검 통로 한 토막, 벽이나 받침에서 뻗은 보가 드는 발판 |
| `culvert(map, 등, 채움 빛, {piers, lamps, wet, tints, drains})`, `sump(map, 등, 채움 빛, [구덩이의 왼쪽, 오른쪽, 뒷벽], {piers, lamps, pools, valves})` | 바닥 밑이 물이 고이는 배수로인 것과, 덕트와 깊은 구덩이와 배수관이 이어지는 것 |
| `tower(x0, x1, y0, foot, z0, z1, 칸, 색)`, `undercroft(map, 등, 채움 빛, {piers, lamps, valves})` | 먼 마당의 냉각탑, 바닥 밑의 통로 |
| `water_box(lo, hi, foot, {cols, rows, split, door})`, `trunk(x0, y, z, r, 갈라지는 x, 두 끝, {gap, joints, slim})`, `lines([관의 점들], z, r, 앞 끝, {})`, `hold(x, y, z, r, 매단 높이)` | 관이 모이는 물상자, 둘로 갈라지는 굵은 관, 나란히 뻗는 가는 관 한 무리, 관을 매단 고리 |
| `open_tank(x, z, r, 테, 수면, foot, {pool, bridge})`, `tank_room(map, 등, 채움 빛, {tanks, lids, pumps, drains})` | 물이 보이는 둥근 탱크, 바닥 밑의 물탱크실 |
| `coil_bank(x0, x1, y0, 줄 수, z, {pitch, back, plates, head, gone, beads, glint})`, `pan(x0, x1, y, z0, z1, foot, {legs, depth})` | 층층이 쌓은 응축 코일과 그 밑의 물받이. `gone`에 관을 떼어 낸 자리를 적으면 그 틈으로 뒷벽이 보인다 |
| `riser_deck(x, x0, x1, y, foot, head, z, r, 색)`, `rack(x, 관의 y들, z, r, top)`, `crossing(x0, x1, y, z0, z1, 난간 색, 기둥의 z들, low)` | 세움관에 얹은 발판, 여러 관을 거는 틀, 물 위를 건너 뒷벽으로 가는 점검 다리 |
| `arm_lamp(자리, 벽, r, 세기, {feed})`, `strip_lamp(x, y0, y1, 벽, 세기)`, `sunk_lamp(자리, 바닥, 세기)` | 벽에서 뻗은 벽등, 세로로 선 형광등, 물속에 선 등 |
| `gutter(map, 등, 채움 빛, {spouts, dry, lamps, flow})`, `cistern(map, 등, 채움 빛, {columns, wells, falls, pipes})` | 바닥 밑이 물이 흐르는 배수로인 것과, 기둥이 선 넓은 저수조인 것 |

발판과 다리의 밑은 `Cool.SOLE`(0.7px)만큼 바닥에서 띄우고, 천장에 매단 것은 천장에서 그만큼 내린다. 바닥 속으로 묻으면 두 그림이 서로를 꿰뚫어 잘게 나뉜다. 바닥 밑은 여섯 방이 모두 다르다. 새 방을 지을 때 `undercroft`, `culvert`, `sump`, `tank_room`, `gutter`, `cistern` 가운데 앞뒤 방과 다른 것을 고른다.

잔잔한 물이 천장에 만드는 빛 그물은 `rig()`의 `glim`에 여덟째 값으로 1을 적으면 나온다. 적지 않으면 하수도처럼 흐르는 물의 잘게 갈라진 무늬가 된다. 물속의 등만으로 천장을 밝히면 유리 너머가 먼저 하얗게 타므로, 수면 바로 밑에 위를 보는 넓은 빛을 따로 둔다. 넓은 빛의 세기는 넓이로 나눈 값이라 1 안팎이면 넉넉하다.

**변전소(`Power.gd`)**

전선은 어디서 와서 어디로 가는지 눈으로 따라갈 수 있어야 하고, 전기가 흐르는 것은 모두 애자가 받친다. 설비를 짓는 함수가 단자의 자리를 돌려주므로 전선을 거기에 잇는다. 방 파일에서는 `const PowerParts: GDScript = preload("res://tools/bake/parts/Power.gd")`로 부른다. 옛 그림의 방이 `Power`라는 이름을 이미 쓰고 있다. 등의 색은 `PowerParts.WHITE`와 `PowerParts.TUBE`, 설비의 칠은 `CASE`, 철골은 `MAST`, 자기는 `GLAZE`다. 번쩍이는 것과 신호의 색은 게임의 장치만 쓴다.

| 부르는 법 | 무엇 |
|---|---|
| `insulator(a, b, r, {to, pitch})`, `hang(걸이, 원반 수)`, `strain(a, 전선 쪽, 원반 수)` | 세워 쓰는 애자, 매달린 애자 줄, 전선을 당겨 잡는 애자 줄 |
| `wire(a, b, 처짐, r, 두 가닥의 사이)`, `on_wire(a, b, 처짐, x)`, `span(a, b, 처짐, r, 안개)`, `lay(점들, r, 땅의 덩어리)` | 단자와 단자 사이의 전선, 그 전선 위의 한 점, 송전탑 사이의 먼 전선, 땅을 기는 케이블 |
| `mast(x, y0, y1, z, 반 폭, 칸)`, `gantry(다리의 x들, z, top, foot, {beam, spikes})` | 엇살로 엮은 기둥, 문형 철구 |
| `table(x0, x1, y, foot, 설비의 깊이들, 다리의 x들, 종류)`, `perch(x, top, foot, z)`, `control(x0, x1, foot, z, 높이, 축이 닿는 높이)` | 앞쪽이 점검 발판인 설비 가대, 설비 하나를 올리는 받침, 조작함 |
| `disconnector(xa, xb, y, z, h, r)`, `breaker(x, y, z, 크기)`, `meter(x, y, z, 크기)`, `prop(x, y, z, top, r)`, `through(벽의 x, y, z, 길이, r, 쪽)` | 단로기, 차단기, 변류기, 도체를 받치는 애자, 벽을 뚫고 나온 부싱 |
| `transformer(x0, x1, top, foot, z1, z0, {ribs, box, ladder, low})`, `radiator(x0, x1, y0, y1, z1, z0, {legs})`, `bushing(자리, 기울기, 길이, r)`, `oil_drum(x0, x1, y, z, r, 몸통의 윗면, 관의 x)`, `firewall(x0, x1, top, foot, z1, z0, 씨앗)` | 변압기의 몸통, 방열기, 부싱, 기름통, 방화벽 |
| `gallery(x0, x1, y, 받침의 x들, 박힌 깊이)`, `wing(x0, x1, y, 벽의 x, 쪽)`, `bench(x0, x1, y, 배전반의 앞면, 까치발의 x들)` | 몸통이나 벽에 매인 발판, 벽의 옆면에서 내민 발판, 배전반 위에 얹은 발판 |
| `bus_duct(x0, x1, y0, y1, z1, z0, foot, 기둥의 x들)`, `trough(x0, x1, y, 바닥 앞 끝의 z, {deep, many, fat, walls, split})` | 저압 모선의 덕트, 케이블이 층층이 얹힌 바닥 밑의 통로. 통로가 깊으면 `split`을 켜서 앞뒤 두 장에 담는다 |
| `switchgear(칸의 경계들, top, foot, z1, z0, 칸마다의 글자, {glow, spill, group})`, `opened(x0, x1, top, 열린 데의 위, foot, z1, z0, 문짝의 끝, {lines, power, group})` | 배전반 한 묶음과, 케이블 칸의 문을 열어 둔 한 칸. 글자는 `w` 계기 창, `g` 둥근 계기, `p` 표시등, `v` 바람구멍, `n` 빈 칸이다 |
| `tray(x0, x1, 밑면, z1, z0, 케이블들, 봉의 x들, 천장)`, `downpour(시작 x, 선반의 밑면, foot, z, 벽, 케이블들, 가로대들)` | 천장 밑의 케이블 선반, 선반에서 수직구로 쏟아지는 케이블 |

**물류 창고(`Store.gd`)**

붙박이 운반대는 굴림대와 강판 활송대뿐이고, 짐이 얹혀 있어도 멈춰 있다. 벨트와 노란 화살표는 게임의 컨베이어에만 있어야 플레이어가 무엇이 움직이는지 헷갈리지 않는다.

| 부르는 법 | 무엇 |
|---|---|
| `dock_door(x, foot, z, w, h, 올라간 정도)`, `dock_seal(x, foot, z, w, h, 짐칸의 w, 짐칸의 h)`, `leveler(바닥 번호, x, foot, z, 걸쳤는가)` | 레일을 타고 곧게 오르는 도크 문, 트레일러와 벽 사이의 고무 방석, 짐칸에 걸치는 강판. `dock_door`가 돌려주는 네모를 벽에 뚫는다 |
| `trailer_bay(x, foot, z, w, h, 깊이, {group, power, lamps})`, `trailer_rear(x, foot, z, w, h)` | 문이 열린 트레일러의 속, 잠긴 뒷문 |
| `dock_lamp(벽의 자리, 등의 자리, 비출 자리, 세기)`, `wall_tube(자리, 반 길이, z, 세기)` | 팔이 꺾이는 도크 작업등, 문 위의 형광등. 도크 작업등의 세기를 0으로 두면 꺼진 등이다 |
| `rack_run(기둥의 x들, foot, top, z, 층의 y들, 채움, {skip, wide, kinds, tall, back, over, boxy, dusk})` | 긴 면이 앞을 보는 랙. `채움`은 (층, 칸)을 받아 짐이 있을 확률을 돌려주는 함수다. 뒤가 환하면 `boxy`를 켠다 |
| `rack_deep(x0, x1, foot, top, z0, z1, 층의 y들, 짐을 볼 면, 채움, {bay, eye, cap, rows, end})`, `rack_end(x0, x1, foot, top, z, 층의 y들, 채움, {rows})` | 뒤로 길게 뻗어 한 점으로 모이는 랙과 그 끝의 엇살 틀. 통로의 한쪽만 보이면 `eye`에 통로 앞에 선 눈의 x를 적는다 |
| `load_(종류, x0, x1, y, z0, z1, 키, 주사위)`, `beams_down(x0, x1, foot, z, 단)` | 깔판에 얹은 짐 하나(비닐로 싼 것, 궤짝, 드럼통, 자루, 철망 상자, 두루마리, 긴 관, 덮개를 씌운 더미), 바닥에 내려 쌓은 빔 |
| `crane(두 기둥의 x, z, foot, top, 승강대의 높이, 레일의 두 끝, {group, power, load})`, `crane_end(x, z, foot, top, 승강대의 높이)` | 옆에서 본 스태커 크레인, 통로 저편에 선 스태커 크레인 |
| `rollers(x0, x1, y, z0, z1, {legs, foot, hang, top})`, `rollers_out(x0, x1, y, z0, z1, {legs, foot, stop})`, `spur(번호, a, b, y, 반 너비)` | 옆으로 뻗은 굴림대, 앞으로 뻗은 굴림대, 비스듬히 합쳐지는 굴림대 |
| `chute(x, w, y0, z0, y1, z1, {legs, foot, high, steel})`, `slide(a, b, z0, z1, {legs, foot, high})`, `sorter(x0, x1, y, z0, z1, {legs, foot})`, `spiral(x, z, r, y0, y1, foot, 바퀴 수)` | 앞으로 내려오는 활송대, 옆으로 내려오는 활송대, 높이 지나는 분류선, 짐을 돌려 올리는 나선 컨베이어 |
| `sleeves(y, top, 봉의 x들)` | `hung` 으로 매단 발판의 봉에 씌우는 밝은 관. 뒤가 어두워 봉이 묻히는 자리에 쓴다 |
| `roll_gate(x0, x1, y0, foot, z, 막의 아래 끝, {bars, box, motor, slat, round, groove})`, `seven(숫자, 자리, 키, 색, 세기)` | 막이 통에 감기는 큰 문, 계근대의 숫자판. 화면을 크게 차지하는 문은 `slat` 과 `groove` 로 띠를 넓히고 골을 밝힌다 |
| `forklift(x, foot, z, dir)`, `roll_cage(x, foot, z)`, `wrapper(x, foot, z)`, `hang_sign(낱말, x, y, z, 천장, {half, board, ink})` | 지게차, 철망 수레, 깔판을 비닐로 감는 기계, 통로의 이름을 적은 매단 판 |
| `desk_room(창의 네모, z, foot, {deep, power, flip, left, right})` | 창 너머의 작은 사무실. 따로 선 집에 넣을 때는 `left`와 `right`로 집보다 좁게 줄인다 |
| `gantry(x0, x1, y, foot, 기둥의 x들, 기둥의 앞면, 사다리의 x)`, `rolling(x0, x1, y, foot)` | 컨베이어 뒤에 선 두 기둥이 드는 점검 발판, 바퀴 달린 작업대 |
| `pit_lip(구덩이의 끝, gy, 바닥이 이어지는 쪽, 바닥의 앞 끝)` | 컨베이어 끝의 흰 실금을 덮는 판. 그 자리에 실금이 보일 때만 쓴다 |
| `gallery(map, 등, 채움 빛, {piers, lamps})` | 전선 묶음이 방의 끝에서 끝까지 가는 바닥 밑의 통로 |

**격리 병동(`Ward.gd`)**

병동은 벽과 창과 문이 되풀이되는 곳이므로, 무엇이 남아 있고 무엇을 치웠는지로 방마다 다르게 한다. 창 너머의 방은 `clad`로 벽을 세울 때 구멍을 내고, `opening`으로 창틀을 끼우고, `cell`로 속을 짓는다.

| 부르는 법 | 무엇 |
|---|---|
| `clad(x0, x1, 위, foot, z, 타일이 끝나는 높이, 구멍들)`, `glazed(밝기, 때)`, `limed(밝기, 흘러내린 때)`, `vinyl(밝기)` | 아래는 타일이고 위는 회칠인 벽, 그 두 재질, 왁스를 먹인 바닥. `clad`는 덩어리의 번호를 돌려준다 |
| `opening(벽의 번호, 창의 네모, z, 세로 살의 x들)`, `cell(x0, x1, foot, 벽의 뒷면, 뒷벽의 z, {rear, tone, floor, tall, holes})`, `high_window(벽의 번호, 창의 네모, z, 모습)` | 관찰창의 틀, 창 너머의 방, 위층의 창(`open`, `shut`, `plate`) |
| `door(x, foot, z, {seals, plate, lit, flip, group})`, `handrail(x0, x1, y, z)`, `clock(자리, r, 시, 분)` | 병실의 문(봉인 띠의 수와 명판), 벽의 손잡이, 벽시계 |
| `tube_bed(x0, foot, z, {open, shine})`, `glass_tube(x0, x1, y, z, r, {shine, open, pad, dim})`, `pod(x0, x1, y, foot, {pad})`, `iron_bed(x0, foot, z, {made, flip, tone})` | 유리관 침상, 유리관 하나, 윗면을 밟는 이동식 유리관, 쇠침대. 투명한 유리는 없으므로 두꺼운 쇠 모자와 위아래의 봉과 가는 반짝임으로 유리를 짐작하게 한다 |
| `curtain(x0, x1, 레일의 높이, foot, z, 천장, [[왼쪽, 오른쪽, 모양], …])` | 천장에 매단 커튼 레일. 모양은 `tied`와 `drawn`이다 |
| `exhaust(x0, x1, y, 벽, {arms, rings, body, tie, arm, deep, tint})`, `riser(x, 반 너비, 위, 덕트의 윗면, 벽, 덕트의 뒤 끝)`, `filter_house(x0, x1, y, 벽, {arms})` | 윗면을 밟는 배기 덕트, 지붕으로 올라가는 배기관, 배기관 중간의 필터함 |
| `exam_lamp(자리, 쪽, 세기, 천장, {group, r, inner, outer})`, `roof(x0, x1, y, 뒤, 앞, 천창들, 칸의 수들)`, `ray(지나는 자리, 쪽, 세기, 등의 반 크기, 퍼짐, group)` | 진료등, 천창이 난 지붕, 아주 먼 데서 곧게 드는 빛 |
| `drains(x0, x1, y, z, 가지의 x들)` | 바닥 밑의 배수관 |

**봉쇄 구역(`Comms.gd`)**

통신 두절 구역의 부품이다. 불이 켜진 그림과 꺼진 그림을 함께 굽고 게임이 등 여섯을 따로 켜고 끈다. 불이 나간 화면은 `SHOT_RUN=0`, 왼쪽부터 등 셋을 되찾은 화면은 `SHOT_RUN=3`처럼 찍는다(`tools/MapShots.gd`).

| 부르는 법 | 무엇 |
|---|---|
| `racks(경계들, 머리, foot, 칸마다의 글자, z1, z0, {lit, top})` | 장비 랙 한 줄. 글자는 `m` 문이 닫힌 것, `o` 장비가 보이는 것, `e` 장비를 빼 간 것이다. `lit`을 적으면 표시등이 켜지고, 위에 `runway`를 얹을 때는 `top`을 적어 랙의 머리도 굽는다 |
| `trough(x0, x1, y, 통의 밑면)`, `runway(x0, x1, y, 랙의 머리, 케이블이 내려가는 x들)`, `work_stand(x0, x1, y, foot)` | 랙의 머리를 덮은 케이블 통, 랙에 기둥으로 얹은 케이블 선반, 바퀴 달린 작업대. 셋 다 윗면을 밟는다 |
| `cooler(x0, x1, y, foot, [판의 왼쪽, 오른쪽])`, `battery(문의 경계들, 머리, foot)` | 멈춘 항온항습기, 축전지 함 |
| `lift(문의 가운데 x, [탑의 왼쪽, 오른쪽], 위, foot, 탑의 앞면, 뒷벽, {half, head, stop, gap, power, group})` | 층 사이에 멈춘 화물 승강기. 카 속의 비상등이 반쯤 벌어진 문틈으로 샌다. 뒷벽에 카가 들어갈 구멍을 내야 한다 |
| `dead_board(네모, z, 열, 줄, 떼어 낸 칸들, 회선들)`, `blind(x0, x1, y0, 아래 끝, z)`, `phone(x, y, z)`, `dead_lamp(x, 반 길이, y, z, 천장, 처진 만큼)` | 꺼진 상황판, 블라인드, 수화기가 늘어진 전화, 꺼진 형광등 |
| `far_wing(x0, x1, foot, z, 마당이 시작되는 z, 불 켜진 창들, 꺼진 창들, group)`, `side_leak(끝 벽의 옆면 x, foot, 문틀의 뒤, 문틀의 앞, 높이, 벌어진 틈, 세기, group)` | 마당 건너의 건물(창의 묶음마다 층과 밝기를 적는다)과, 끝 벽의 옆구리에 조금 벌어진 화물 문 |
| `access_floor(x0, x1, ground, 뒤, 앞, 가시들, {top})`, `lid(x0, x1, y, 뒤, 앞)`, `ladder_tray(x0, x1, y, z1, z0, 케이블들, 봉의 x들, 천장)`, `cellar(x0, x1, y0, y1, 앞)` | 들어 올린 바닥, 천장판, 천장 밑의 케이블 선반, 바닥 밑의 콘크리트 |

**서버실(`Data.gd`)**

막 3의 서버실은 색이 하나뿐이므로 빛이 떨어지는 모양과 통로의 방향으로 방을 가른다. 열람실은 책상의 단말과 유리 너머의 통로, 본실 복도는 유리벽 뒤 통로에서 복도 바닥으로 눕는 부채꼴의 빛, 스위치룸은 한 점으로 모이는 광섬유, 데이터 센터는 천장의 둥근 광창이 볼거리다. 모두 무채색에 가까운 군청(`CAB`, `SHELL`)이고 빛은 `ICE` 하나다.

유리 너머 통로의 바닥(`lane_floor`)은 어둡고 무광이다. 밝거나 번들거리면 유리의 살과 랙의 모서리가 그것을 비스듬히 잘라, 흰 종이를 오린 세모로 보인다. 옆방(`annex`)의 문 너머까지 바닥을 깔면 두 바닥이 한 높이에서 겹쳐 같은 세모가 생기므로 창이 있는 데까지만 깐다. 벽 글씨는 벽판의 네 배쯤 밝은 `SIGN`으로 칠하고 획을 얇게 하며(`words.json`의 넷째 값 1), 방의 이름에는 `sign_lamp`를 단다.

켜진 화면과 통로 끝의 빛은 뒤의 면과 함께 가라앉으면 흰 종이처럼 보인다. 그래서 `reader`와 `wall_screen`과 `patch_frame`은 그 그림만 자리 `lit`에, `aisle_end`와 `canyon`은 자리 `lane`에 담는다. 이 부품을 쓰는 방은 `zones()`에 두 자리를 적고, `look.json`의 `layers`에 번지는 빛(`halo`)을 적는다. 번지는 빛은 `k.card`에 담은 것에만 얹힌다.

| 부르는 법 | 무엇 |
|---|---|
| `stack_front(x0, x1, foot, 단, z, 틈들, {high, tone, lit, few, rail})`, `stack_side(x, 쪽, foot, 단, z1, z0, {…})`, `pod(x0, x1, foot, 단, z, 밝기, 켜진 몫, 등의 밝기)`, `servers(왼쪽, 오른쪽, y, z, 색, 켜진 몫, 등의 밝기, 난수)` | 앞을 보는 랙의 줄, 안으로 물러나는 랙의 줄, 통로와 통로 사이에 선 랙 묶음의 앞면, 랙 한 대. `few`와 켜진 몫은 등이 켜진 장비의 몫(0~1)이다. 등이 없으면 책장으로 읽힌다 |
| `canyon(x0, x1, foot, 단, z1, z0, 등들, group, {tone, few, lit, end})`, `aisle_end(x0, x1, 위, foot, z, 세기, 벽을 씻는 빛, group, {dip})` | 곧은 랙 통로 하나(양옆의 랙, 천장의 등, 밝은 끝벽), 통로의 끝벽만 |
| `glazing(벽의 번호, 네모, z, 세로 살의 x들, 가로 살의 y들, {thick, wide, tall, sill})`, `leaf(x0, x1, 위, foot, z, 쪽)`, `annex(x0, x1, foot, 높이, 앞, 뒤, 밝기)` | 유리벽의 틀, 유리문 한 짝, 구멍 너머의 작은 방 |
| `data_floor(x0, x1, ground, 뒤, 앞, [[x0, x1, 깊이, z, 처음 가닥, 끝 가닥], …], {deep, tone})`, `bed(x0, x1, y, 아래, 뒤, 앞)`, `ceiling(x0, x1, y, 뒤, 앞, 밝기)`, `recessed(자리, 반 길이, 세기, group, {glass, lean, inner, outer})` | 이중 바닥과 그 밑의 케이블 바구니, 바구니가 놓인 바닥, 천장판, 천장에 묻은 긴 등(세기 0 이면 꺼진 등) |
| `bridge(x0, x1, y, foot, {feed, drop})`, `tray_deck(x0, x1, y, 천장, 봉의 x들, 케이블이 내려가는 x들)`, `chassis(x0, x1, y, 랙의 앞면, 팔의 x들)`, `trolley(x0, x1, y, foot)` | 윗면을 밟는 넷. 랙 위의 케이블 다리, 천장에 매단 케이블 받침, 랙의 기둥에 팔로 건 스위치 섀시, 바퀴 달린 작업대 |
| `trunk_line(x0, x1, y, 천장, [[z, 가닥들], …], 걸이의 x들)`, `climb(x, 반 너비, y, foot, z)` | 천장의 케이블 간선(가닥마다 시작하는 x 를 적어 오른쪽으로 갈수록 굵어진다), 바닥으로 내려가는 케이블 사다리 |
| `patch_frame(x0, x1, 위, foot, z, 문짝이 시작하는 높이, 밝게 켜진 포트들, 밝기, 어둑하게 켜진 몫)`, `strands([[x, y], …], 모이는 자리, 반 높이, 깊이들, {plug})`, `round_port(가운데, r, 구멍의 반 크기, z, 색)` | 패치 패널을 채운 랙(광섬유가 나올 단의 높이들을 돌려준다), 한 자리로 모이는 광섬유, 벽의 둥근 인입구 |
| `counter(x0, x1, 위, foot, z1, z0, 이음매들)`, `reader(자리, 세기, group, {w, h, cast})`, `wall_screen(자리, w, h, 세기, group)`, `stool(x, foot, z)`, `steel_door(x0, x1, 위, foot, z)`, `sign_lamp(x, y, 반 길이, z, 세기, group)` | 열람대, 책상의 단말, 벽의 단말, 등받이 없는 의자, 닫힌 철문, 벽 글씨를 비추는 등 |

**카메라가 움직이지 않는 방.** 데이터 센터처럼 `camera_mode`가 `FIXED`인 방은 눈이 하나뿐이다. 그래서 둥근 벽처럼 깊이가 제각각인 것도 `k.card` 한 장에 진짜 깊이로 지어 담으면 원근이 정확하다. 이때 `k.card`에 적는 깊이는 그리는 차례와 가라앉는 정도만 정한다. 게임은 -18 에서 가라앉히기 시작해 -90 에서 끝까지 가라앉히므로, 배경은 -290 쯤에 두고 주된 빛은 -45 쯤에 둔다. 배경보다 앞에 둔 빛은 그 앞을 지나는 물건을 덮으므로, 앞을 지나는 봉과 줄기는 그보다 더 앞의 깊이에 담는다. 시험할 때는 카메라를 `960,450,0.6667`처럼 배율까지 적는다.

멈춘 방의 깊은 데에 보스가 떠 있으면 방의 그림을 층으로 나눈다. 그림이 한 층이면 깊이 150 에 뜬 손이 그보다 앞에 있는 발판 위에 그려진다. `rig()`의 `floors`에 `{"자리 이름": z}`를 적으면 그 자리(`k.zone`)의 붙박이를 그 z 에 따로 그리므로, 게임이 층 사이에 보스와 열차를 끼울 수 있다. 중앙 배선실(`wiring_0`)은 뒷벽 -30, 기둥 -15, 발판 -6 의 세 층이다.

한자리를 차지하는 조각들도 따로 굽는다. 부서져 가는 발판의 세 모습처럼 겹쳐 지은 것은 서로를 가려 검게 묻힌다. `zones()`에 조각의 이름으로 `cast`를 적으면 그 조각이 보는 움직이는 것의 종류가 정해진다(`Kit.MOVER`를 왼쪽으로 1에서 5까지 민 비트를 쓴다). 한 선로를 달리는 화차 다섯처럼 떼어 놓고 짓고 싶으면 `k.away["이름"]`에 거리를 적는다. 눈도 함께 옮겨 가므로 제자리에서 본 모습으로 구워진다.

도는 조각에 붙인 고리가 축 위에 보여야 하면 깊이 때문에 밀리는 만큼 당겨 짓는다. 조각의 그림에는 축의 깊이에서 본 모습이 담기므로, 앞으로 나온 고리는 바깥으로 밀린 채 함께 돈다(`Loom.gun_body`). 좌표는 움직이는 범위의 양 끝에서 표시를 얹어 확인한다.

멈춘 방에서 `match`는 화면을 48px 칸으로 훑어 어긋남을 잰다. 접힌 면이 거의 없어서 모서리로는 잴 것이 남지 않는다. 따로 빛을 받는 바닥 밑(`low`)과 요원이 선 자리는 "닮은 무늬를 찾지 못한 칸"으로 남는다.

**함정 통로(`Armor.gd`)**

막 2의 다른 방과 색은 같으므로 재질과 도형으로 가른다. 벽은 콘크리트가 아니라 볼트로 박은 강철 장갑판이다. 큰 판에는 `M.GALV`에 `CLEAN`을 준 것이나 `M.PLAIN`을 쓴다. `M.IRON`과 `M.PAINT`를 큰 판에 쓰면 녹이 고르게 깔려 콘크리트처럼 보인다. 장갑판의 색은 `PLATE`, 뒤로 물러나야 하는 선체는 `HULL`, 탄피는 `BRASS`다. 놋쇠가 밝으면 요원의 노란 탄과 섞이므로 어두운 갈색으로 눌러 두었다.

세 방은 빛이 오는 데가 다르다. 첫 방은 벽 밑의 `guide`가 아래에서 위로, 둘째 방은 천장의 `cove`가 위에서 아래로, 셋째 방은 `baffle` 뒤에 숨은 등이 오른쪽에서 왼쪽으로 비춘다.

| 부르는 법 | 무엇 |
|---|---|
| `armor(lo, hi, {tint, rim, cut, sides, gap, bolts})`, `corners(x0, x1, y0, y1)`, `sheath(x0, x1, z, 줄들)`, `clad(a, b, y0, y1, 줄들)` | 장갑판 한 장과 볼트를 박을 자리, 앞을 보는 벽과 비스듬한 벽을 덮은 판. 줄마다 이음매를 어긋나게 적는다. 가까이 있는 큰 판은 `cut`(갈아 낸 모서리)을 4 아래로 둔다 |
| `guide(x, 벽, 반 길이, 세기, {up, down})`, `guide_side(벽의 x, z, 반 길이, 세기)` | 벽 밑의 유도등. 벽을 아래에서 위로 훑고 바닥으로도 조금 샌다 |
| `leaf(경첩, 뻗은 쪽, 너비, y0, y1, 두께, 잠금쇠의 높이들, {eye})`, `knuckle(축, r, 반 높이)`, `quadrant(바닥 번호, 경첩, r, 각도 둘, y)`, `shut(x0, x1, y0, y1, z, 두께, 가로대들)` | 이쪽으로 열린 방폭문 한 짝과 그 경첩, 문바퀴가 구르는 바닥의 둥근 레일, 닫힌 방폭문 |
| `rib(x0, x1, 벽, 앞, 천장)`, `ledge(x0, x1, y, 까치발의 x들, 벽)`, `knee(x, 벽, 앞, y0, y1)`, `hatchway(x, 문턱, z)` | 강철 늑골, 까치발이 받친 장갑 턱(발판), 까치발 하나, 배에서 쓰는 수밀 해치 |
| `monorail([[x, z], …], y, 매단 자리들)`, `along(선, x)`, `trolley(x, z, y, 물건의 윗면)`, `pod(x, 앞면, y0, y1, {half, gap, power, rail, empty})` | 천장의 외줄 레일과 대차, 포탑을 넣어 두는 격납 포드. `gap`을 주면 문이 벌어져 속이 보인다 |
| `cove(천장 번호, a, b, y, 세기, 묶음, {tilt})`, `veil(이름, a, b, y, 바닥, 묶음, 안개, eye)` | 천장의 긴 틈에 숨긴 등과 그 밑으로 떨어지는 옅은 빛의 막. `veil`은 방의 `beams()`에 넣는다 |
| `sling(x0, x1, y, 천장, 벌어진 길이)`, `trellis(x0, x1, y, 바닥, 살의 간격)` | 벌어진 띠쇠에 매단 발판, 엇갈린 살로 채운 틀의 윗가로대인 발판 |
| `chart(벽 번호, x0, x1, y0, y1, z, [왼쪽 간격, 오른쪽 간격], 가로줄들, 굵은 색, 가는 색)` | 오른쪽으로 갈수록 벌어지는 벽의 눈금. 굵은 줄의 x 들을 돌려준다 |
| `baffle(x, 천장, 아랫변, 뒤, 앞)`, `wire(x0, x1, y, z, 천장, 매단 자리들)`, `dummy(가슴, 크기, {rail, turn, holes, paper})`, `carriage(x, 레일, z, 반 너비)`, `rubber(x, y0, y1, z0, z1, 패인 자리들)` | 천장에서 내려온 방탄판, 과녁을 나르는 레일, 사람 꼴 과녁과 빈 수레, 탄을 받는 고무 벽돌 벽 |
| `rounds(x0, x1, 높이의 함수, z)`, `shell(자리, 방향, 기울기)`, `brass(더미 밑의 가운데, 반 크기, 높이, 탄피의 수)` | 급탄 띠, 탄피 하나, 탄피 더미 |
| `springs(map, 등, 채움 빛, {springs, lamps, girders})`, `magazine(map, 등, 채움 빛, {lanes, lamps})`, `collector(map, 등, 채움 빛, {chutes, legs, lamps})` | 바닥 밑 셋. 건물을 얹은 용수철과 바위, 탄통이 굴러 내려오는 선반, 탄피가 쌓이는 굴림대 |
| `deckplates(바닥 번호, map, 뒤, 앞, 이음매들, 가로 이음매들)`, `close_end(map, 방, 바닥 번호, 묶음, 뒤, 천장, 색)` | 강판을 깐 바닥의 이음매, 강판으로 지은 끝 벽과 장치. `close_end`는 `finish`와 같은 일을 한다 |

물건의 그림자를 볼거리로 쓰려면 등의 렌즈를 작게 한다. 셋째 방은 27 x 24 px 짜리 렌즈로 과녁의 그림자를 두 배로 키워 벽에 던진다. 렌즈가 48 px 이면 같은 그림자가 얼룩으로 보인다. 물건과 벽이 나란해야 그림자가 일그러지지 않는다.
**실험 구역과 검문소(`Seal.gd`)**

실험 구역의 부품은 지우고 막은 자국이고, 검문소의 부품은 사람을 세우고 들여다보는 자리다. 레이저와 포탑은 게임의 장치가 그리므로 여기에 두지 않는다.

| 부르는 법 | 무엇 |
|---|---|
| `blackout(창의 네모, z, {glow, open, reach, thin, drips})`, `censor(x0, x1, y, 키, z, 흘러내린 길이)` | 롤러로 검게 칠한 관측창, 벽에 적힌 줄을 덮은 검은 칠. 창에 `glow`를 주면 테두리와 붓질 사이로 빛이 샌다. 롤러는 옆으로 민다. 세로로 밀면 커튼으로 보인다 |
| `dragged(지나간 자리들, 두 줄의 사이, y, 바닥의 덩어리 번호)` | 무거운 것을 끌고 간 자국. 번호는 `k.solid`가 돌려준 값이 아니라 그 바로 뒤에 읽은 `k.masses.size() - 1`이다 |
| `shield_door(x0, x1, 윗끝, foot, z, 레일의 두 끝, {thick, tint})` | 레일에 매달려 옆으로 밀리는 두꺼운 문. 문짝 앞면의 z 를 돌려주므로 봉인을 그 값에 댄다 |
| `barred(x0, x1, y, z, f)`, `strapped(x0, x1, 높이들, z, f)`, `braced(x0, x1, 윗끝, foot, z, f, 줄의 수)`, `plugged(x0, x1, 윗끝, foot, z, 나온 길이)` | 봉인 넷. 빗장, 용접한 강판 띠, 형강과 가로보, 부어 굳힌 콘크리트의 차례로 두꺼워진다 |
| `blanked(x, y, z, 반 크기, 덕트의 아랫면, 큰 덕트의 y)`, `stub_rack(x0, x1, y, foot, 관들)`, `severed(map, 등, 채움 빛, 다발들, {piers, lamps})` | 막아 버린 덕트 구멍, 잘라 낸 배관의 토막을 얹은 받침 발판, 잘린 전선 다발이 늘어진 바닥 밑의 통로 |
| `balcony(x0, x1, y, foot, 벽, 당김봉의 높이)`, `paint_tower(x0, x1, y, foot, z0, z1)` | 관측창 앞에 놓인 보도 한 토막, 칠하던 사람이 딛던 바퀴 달린 비계 |
| `queue_rail(기둥의 x들, foot, z)`, `bench(x, 자리의 수, foot, z, 색, 떨어져 나간 자리들)`, `counter(x0, x1, foot, z0, z1, 세기, 빛 묶음)` | 줄을 세우는 난간, 기다리는 의자, 유리 없는 접수대 |
| `glass_booth(x0, x1, z, 깊이, foot, 천장, Vector2(속의 등, 처마 밑의 등), 빛 묶음)` | 방탄 유리를 끼운 검문 부스. 창의 네모를 돌려준다. 유리는 맞은 자국 둘로 알린다. 속의 등을 9보다 밝히면 자국이 묻힌다 |
| `scanner(x0, x1, foot, z0, z1, 빛 묶음)`, `photo_spot(x, foot, 벽, 세기, 빛 묶음, 바닥 번호)` | 가방을 들여다보는 기계, 얼굴을 찍는 자리 |
| `embrasure(벽에 뚫은 네모, z, 벽의 살갗, 한 단의 깊이, 세기, 빛 묶음)` | 두꺼운 벽에 계단으로 깎아 낸 감시 틈. 속의 작은 네모를 돌려준다. 벽 자체에 뚫은 첫 구멍의 두 옆과 밑은 벽을 지은 쪽이 `k.face`로 굽는다 |
| `pylon(x0, x1, y, foot, 기둥의 반 너비, 엇가새)`, `ledge(x0, x1, y, 벽, 받침들, {dim, drop, lean, foot})` | 두 기둥이 드는 감시 보도, 벽에서 내민 콘크리트 턱 |
| `steel_door(x, foot, z, 반 너비, 키, 색)`, `cctv(자리, 바라보는 쪽)` | 여닫이 철문, 감시 카메라 |
| `troffer(x, y, z, 반 크기, 세기, 빛 묶음, 판의 밝기)`, `cove(x0, x1, y, 벽, 세기, 빛 묶음)`, `footing(map, 등, 채움 빛, 기둥들, {lamps, stop, thick})` | 천장에 박은 네모난 등, 벽을 훑는 홈 조명, 앞으로 갈수록 굵어지는 바닥 밑의 기초 |

**통제 회랑(`Watch.gd`)**

막 3은 얼음 백 하나로 짓는 막이라 색으로는 방이 갈리지 않는다. 그래서 세 방은 빛이 떨어지는 모양이 서로 다르다. 첫 방은 감시 화면으로 찬 벽이 앞의 조작대와 바닥을 비추고, 둘째 방은 통제실의 유리창이 복도 바닥에 창 모양의 빛을 떨구고, 셋째 방은 둥근 게이트가 등진 빛을 낸다. 등은 `ICE`, 빛나는 유리는 `LIT`, 벽은 `SLATE`, 물러나는 강철은 `NAVY`, 빛을 등진 물건은 `DUSK`로 칠한다. 다섯 색은 빨강과 초록과 파랑의 비율이 비슷해서, 세 방의 화면 열네 자리에서 인물 띠의 색상이 모두 222~226도로 나온다. `Armor.gd`의 `PLATE`와 `HULL`은 초록으로 기울어 있으므로 막 3에서는 색을 따로 적어 부른다.

| 부르는 법 | 무엇 |
|---|---|
| `view(유리의 네모, z, 종류, 밝기, 묶음, 깊이)` | 감시 화면에 비친 방. 0 승강장, 1 창고의 랙 사이, 2 관이 지나는 기계실, 3 문이 열린 복도, 4 골목의 가로등, 5 계단, 6 기둥이 늘어선 홀, 7 신호 없음이고 10을 더하면 좌우가 바뀐다 |
| `bank(x0, w, y0, y1, z, 밝기 여섯, 종류 여섯, {big, flip, power, halo, feeds})`, `monitor(네모, z, 종류, 밝기, 세기)` | 화면 여섯이 모인 한 벌, 화면 하나. 밝기가 0이면 꺼진 유리이고, `bank`에서 음수면 화면을 떼어 낸 자리다. `bank`는 켜진 화면들의 유리를 돌려준다. 어두운 방에서 쏘아 끄는 화면이면 `rig()`의 `"screens"`에 담는다 |
| `console(x0, x1, 바닥, z, {legs, sets, keys})`, `seat(x, 바닥, z, 돌린 각도)` | 조작대, 바퀴 달린 의자 |
| `casement(x0, x1, y0, y1, z, 세로 살들, 가로 살들)` | 벽에 뚫은 긴 창의 틀. 벽에 뚫을 네모를 돌려준다 |
| `iris(x, y, z, r, 벽, {plates, step, gap, glow, core, line, out, rams})`, `grille(x, y, z, r, 기운 각도)`, `plug(x, y, z, r)`, `hoop(x, y, z, 바깥, 안쪽, 두께, 색)` | 둥근 검증 게이트, 구멍을 막은 쇠창살, 빼내어 옆으로 굴려 놓은 문짝, 앞을 보는 둥근 테. 갈 수 없는 게이트는 `glow`와 `core`와 `line`을 0으로 두어 불을 끄고 창살로 막는다. 배경의 환한 구멍은 진짜 문보다 문처럼 보인다 |
| `lining(x0, x1, z, 줄들)`, `tiles(바닥 번호, map, 뒤, 앞, 이음매들, 가로 이음매들, 바람구멍들)` | 볼트가 보이지 않는 마감판, 이중 바닥의 이음매와 바람구멍 |
| `gondola(x0, x1, y, 천장, 막대의 x들)`, `hooks(x0, x1, y, 천장)`, `drive_deck(x0, x1, y, [왼쪽 천장, 오른쪽 천장])` | 발판 셋. 화면을 갈아 끼우는 점검대, 천장의 덕트에서 내려온 띠쇠가 든 판, 게이트를 움직이는 기계의 덮개 |
| `under_tiles(map, 등, 채움 빛, {feet, tray, lines, lamps})`, `batteries(map, 등, 채움 빛, {racks, piers, lamps})`, `gearway(map, 등, 채움 빛, {motor, shaft, rests, gears, piers, lamps})` | 바닥 밑 셋. 전선이 지나는 낮은 틈, 축전지를 쌓은 방, 문짝을 굴리는 전동기와 긴 축 |

감시 화면 속의 방은 붙인 그림이 아니라 지은 방이다. `view`는 유리 뒤 19px 속에 바닥과 벽이 소실점으로 모이는 방을 납작하게 눌러 짓고 등을 하나 켠다. 그래서 화면 속에도 등 밑이 밝고 구석이 어둡다. 밝기가 고른 네모를 포개는 `feed`는 조작대 위의 작은 화면에만 쓴다. `check`는 이 방의 깊이까지 재므로 화면이 있는 자리가 모두 어긋난 것으로 나온다. 화면의 그림은 한 면에 붙어 있어야 맞으니 그대로 둔다.

창 모양의 빛은 등이 멀어야 떨어진다. 둘째 방의 등은 창에서 4200px 떨어져 있고 창마다 하나씩 있으며, 빛이 퍼지는 각도를 그 창의 너비에 맞춘다. 창 뒤 360px에 등을 두면 바닥 끝에서 창 모양이 1.8배로 벌어져 이웃한 창의 빛과 섞인다. 통제실에는 천장을 짓지 않는다. 복도에서는 보이지 않고, 지으면 이 빛을 막는다.

둥근 게이트의 판들은 구멍의 밑을 가지런히 맞춘다. 앞테의 안쪽에는 가는 빛의 띠를 한 줄 두른다. 겹친 판이 모두 옅은 색이라 이 줄이 없으면 문의 둘레가 어디인지 흐려진다. 구멍을 한가운데로 모으면 눈알이나 스피커로 보이고, 밑을 맞추면 사람이 걸어 들어가는 통로로 보인다.

**격납고와 숨은 방(`Hangar.gd`)**

막 3 의 빛은 얼음빛(`Hangar.ICE`)이다. 앞 막에서 빌려 온 부품은 녹색이 도는 회색이라서, 방을 다 지은 뒤 `frost()`를 한 번 불러 남색이 도는 회색으로 옮긴다. `keep_clean()`은 끝까지 관리되던 곳에서 빌려 온 철골의 녹을 누른다.

| 부르는 법 | 무엇 |
|---|---|
| `yoke(자리, 안쪽 반지름, 두 기둥의 안쪽 x, 천장)`, `rosette(자리, 반지름)` | 병기를 물고 있던 요람과 그 뒤의 받침판. 걸쇠마다 벌어진 만큼이 다르다 |
| `gate(맞물리는 변의 x, y, z, 왼쪽 -1 또는 오른쪽 1)`, `track(x0, x1, y, 벽, z)` | 옆으로 밀려 열리는 덧문 한 짝과 그 레일. 등장 장면에서 갈라지는 덧문도 같은 부품으로 굽는다 |
| `legs(기둥의 x들, 윗끝, foot, z, 가새)`, `perch(x0, x1, y, 기둥의 x들, z, {drop, rail, step})` | 정비탑의 기둥과 거기에 매단 발판 |
| `plating(x0, x1, z, 줄들, 색, 구멍들)`, `jamb(x0, x1, 벽, 앞면, 윗끝, foot, 나뉘는 높이들)`, `freight(x0, x1, y0, foot, z)`, `side_door(x, foot, z0, z1, 방 쪽)` | 강판을 덧댄 벽, 높은 문의 옆 기둥, 짐이 드나드는 큰 문, 옆벽에 난 철문 |
| `hatch(x0, x1, 바닥, 창살)`, `rails(바닥의 덩어리 번호, x, 반 너비, y, z0, z1)`, `riser(x, z, r, 윗끝, foot)`, `hooded(자리, 반 길이, 세기, 빛 묶음)`, `lamp_rail(x0, x1, y, 천장, z, 등의 x들)` | 바닥의 낮은 해치, 수레의 레일, 벽의 굵은 관, 갓을 씌운 벽등, 천장의 등 레일 |
| `spares(칸의 x들, foot, z, 반 너비, 빈 칸들)`, `lockers(칸의 경계들, 윗끝, foot, z, 깊이, 열린 칸들)`, `chair(x, foot, z, 돌아앉은 쪽)` | 장갑 조각을 세워 둔 걸이, 사물함, 의자 |
| `draped(x0, x1, 윗끝, foot, z0, z1, 모양, {dim, tint, tail, pallet, fold, flat})` | 덮개를 씌운 장비. 모양 0 은 높이가 다른 것 둘, 1 은 키 큰 것, 2 는 둥근 것이다. 옆면과 윗면도 따로 구워서 지나갈 때 두께가 보인다. 따로 굽는 면은 상자의 끝이 아니라 천이 가장 깊이 들어간 자리에 둔다. `fold`는 자락의 주름 깊이다. 멀리 있어 한 장으로 충분한 것은 `flat`을 켠다 |
| `wiring(구멍의 두 끝, 위층 바닥판의 밑면, 슬래브의 윗면, 뒤 끝, 늘어진 전선들)`, `stubs(가장자리의 한 점, 나온 쪽, z0, z1, 수)`, `cavity(네모, z, 세기, 빛 묶음)` | 위층 바닥 밑의 배선, 뜯긴 슬래브에서 나온 철근, 벽 속의 빈 곳. `cavity`는 `Ruin.torn_wall`이 뚫은 구멍 뒤에 댄다 |
| `cell(x, 반 너비, 윗끝, foot, z0, z1, 밝기, 씨앗)`, `studs(기둥의 x들, 윗끝, foot, z)`, `forms(이음매의 x들, 윗끝, foot, z, 띠장의 높이들)`, `chalked(x, y, z, 반 길이, 가위표들)` | 콘크리트 칸, 세우다 만 벽체의 뼈대, 떼지 않은 거푸집, 분필로 그은 시공 표시 |
| `strut(x, 윗끝, foot, z, 비켜난 만큼)`, `shored(map, 등, 채움 빛, 앞줄의 틀들, 뒷줄의 틀들, {leaks, thick})` | 슬래브를 받치는 동바리, 받침틀이 남아 있는 바닥 밑 |
| `flood(유리의 한가운데, foot, 유리가 보는 쪽, 크기, 유리의 색, 유리의 밝기)` | 삼각대에 세운 큰 투광등. 빛은 내지 않으므로 유리 앞에 `k.rect_light`를 단다. 공중에 번지는 빛은 방의 안개에 맡기지 않고 `beams()`에 등의 깊이로 적는다 |
| `ledges(x, 윗끝, foot, z0, z1, 색)` | 파다 만 바위의 옆벽. 방의 끝을 막는다. 옆벽은 비스듬히 보여서 앞뒤로 긴 덩이가 세로줄로 눌리므로 누운 켜를 쌓는다 |

**화물 리프트와 감시 회랑(`Hoist.gd`)**

막 4는 재질과 등에 색을 두지 않는다. 방을 가르는 것은 등이 놓인 자리와, `look.json`이 방마다 얹는 옅은 온기와 찬기다(art_direction.md 1.4). 첫 방은 레일 꼭대기의 투광등이 갱을 위에서 아래로 훑고, 둘째 방은 층 번호 위의 등이 벽에 셋으로 끊긴 빛을 떨구고, 셋째 방은 크레인 운전실 밑의 등이 건너편 벽을 비스듬히 스친다. 감시 회랑은 천장의 긴 등이 군데군데 끊기며 이어지고 대피 칸의 속만 따로 밝다. 등은 `FLOOD`, 콘크리트와 칠한 판은 `ASH`, 철골은 `IRON`을 쓴다. 다른 막의 부품을 가져올 때는 `ash(색)`으로 색을 빼고, 벽에 찍는 번호는 `INKED`로 검게 칠한다.

| 부르는 법 | 무엇 |
|---|---|
| `well(map, 등, 채움 빛, {thick, walls, posts, lamps, drains, back, dim})` | 바닥 밑의 갱. `walls`는 바닥을 받치는 벽의 [왼쪽, 오른쪽]들이고 그 사이는 끝없이 어둡다 |
| `landing(x0, x1, 바닥, 뒤, 앞, 갱 쪽, 두께, seed)`, `spike_bed(가시, x0, x1, 바닥, 뒤, 앞, 가로보의 x들, 비켜 갈 기둥들)` | 갱에 면한 바닥 한 토막, 갱의 입에 걸친 철골과 가시. 가시는 63px마다 한 줄이다 |
| `storeys(세로 벽의 x들, z, 깊이, [칸, 층, 세기]들, {group, base, shut, seed, tint, post})` | 갱 너머로 보이는 층들의 단면. 적은 칸에만 불이 켜진다 |
| `level_mark(번호, 자리, 크기, 세기, 남은 칠, {group, up, floor_, reach, wide})` | 벽에 찍은 층 번호와 그 위의 갓 달린 긴 등 |
| `transfer(x0, x1, y, z, 매단 쇠들, 받침들)`, `hanger_rod(x, 위, 아래, z)`, `slung_deck(자리, 보의 밑, z)` | 갱을 건너는 환승 궤도의 보, 레일을 잡는 매단 쇠, 보에 매달린 화물대 |
| `crane_bridge(x, y, 먼 레일의 z, 앞 레일의 z, 감개의 z, 갈고리의 y)`, `crane_cab(x, y0, y1, z, 위, 빛 묶음)`, `cargo_door(x0, x1, y0, 바닥, z, 내려온 문의 끝)` | 천장 크레인의 두 겹 보와 갈고리, 유리창이 난 운전실, 반쯤 올린 화물문 |
| `light_run(x0, x1, 천장, z, 세기, 빛 묶음, 꺼진 차례들)`, `portal(x, 천장, 바닥, 뒷벽, 반 너비)`, `tray(x0, x1, y, 뒷벽, 팔의 x들)` | 천장에 이어 단 긴 등, 구간이 바뀌는 자리의 틀, 벽을 따라 가는 전선 받침 |
| `niche_fit(x, 바닥, 반 너비, 종류)`, `hangar(x0, x1, 천장, 문턱, 안쪽 벽의 z, 빛 묶음)`, `crawl(map, 등, 채움 빛, {thick, feet, rods, lamps, dim})` | 대피 칸의 뒷벽에 단 것(0 배선함, 1 공구판, 2 벽 전화와 소화기). 벽과 등은 `Devices.niche`가 짓는다, 레일이 들어가 서는 격납고, 전선 받침 두 줄이 지나는 바닥 밑 |

막 4와 막 5의 화면에 얹던 보랏빛은 구운 방에는 얹지 않는다(`StageRivalMarks.gd`). 그래서 `look.json`은 그림만 보고 무채색으로 맞춘다. 막 4의 네 방은 `white`를 [0.98, 1.0, 1.05], `cool`을 [0.985, 1.0, 1.01], `warm`을 [1.0, 1.0, 0.985]로 적었고, 게임 그림의 채도는 0.02~0.05다. 색은 언제나 게임으로 찍은 그림에서 잰다.

갱 너머의 층들은 앞벽의 구멍으로 비스듬히 들여다보인다. 층들이 끝나는 깊이보다 갱의 옆벽을 더 깊이 지어야 옆에서 볼 때 새까만 세로 띠가 서지 않는다. 문으로 하역장을 볼 때는 눈이 문보다 높아 바닥과 그 위에 선 것만 보인다. 그래서 하늘이나 먼 건물이 아니라 컨테이너를 줄지어 세워 문의 위쪽을 채운다.

대피 칸을 품은 벽기둥은 윗면을 y 300에 둔다. 눈높이(y 250)에 가까워 윗면이 가는 그늘 한 줄로만 보인다. 칸의 높이에 맞춰 낮게 끝내면 칸이 회랑에 놓인 매표소처럼 보이고 지붕이 올라설 자리로 읽힌다. y 236까지 높이면 뒷벽의 구간 번호와 글씨를 가린다.

**육교 밑의 길(`Motor.gd`)**

막 4 의 재질은 잿빛이다. 방을 가르는 것은 등의 자리와 재질의 밝기이고, 옅은 온기와 찬기는 `look.json`이 얹는다. 앞 막에서 빌려 온 부품은 녹색이나 갈색이 돌므로, 방을 다 지은 뒤 게임의 장치를 놓기 전에 `ashen()`을 한 번 불러 물기를 뺀다. 안전 노랑과 가시의 붉은 테는 그대로 남는다. 빛은 `Motor.WHITE` 하나만 쓴다.

| 부르는 법 | 무엇 |
|---|---|
| `overpass(바닥판의 양 끝, 상자의 양 끝, [난간, 길바닥, 날개의 밑면, 상자의 밑면], 몸을 나누는 깊이들, {cut})` | 상자형 육교. 앞 끝은 게임 면에서 잘린 단면이고 몸은 뒤로 곧게 물러난다. 다른 물건이 상자를 가로지르는 깊이에서 몸을 나누어야 그리는 차례가 맞는다 |
| `bent(두 기둥의 x, z, 가로보의 윗면, foot, {half, deep, cap, over, drain, word})` | 육교를 받친 기둥 한 줄과 가로보, 빗물을 내리는 관. `word`는 기둥에 검게 적는 번호다 |
| `shed(x0, x1, 윗끝, foot, z, 지붕의 톱니 수, 톱니의 높이, 공기에 묻힌 정도, 밝기, 켜진 창들)` | 멀리 보이는 톱니 지붕의 차고 |
| `bins(x0, x1, foot, z, 층판들, 씨앗, {deep, dim})`, `tyres(x, foot, z, 수, 반지름)`, `hoist(갈고리의 자리, 레일의 밑면)` | 부품 선반, 눕혀 쌓은 바퀴, 천장의 레일에 매단 사슬 도르래 |
| `soil(x0, x1, y, z, {low, tone, stones, power, group})` | 땅의 잘린 앞면. 자갈의 재질(`M.GRAVEL`)은 돌마다 갈색과 푸른색이 섞여 있어서 이 막에서는 `Ruin.earth` 대신 이것을 쓴다 |

**무너지는 방(`Fall.gd`)**

붕괴 갱도(`collapse_0`)와 파기 탈출의 세 방(`escape_destroy_0`부터 `escape_destroy_2`까지)에서 쓴다. 네 방 모두 멈춰 서서 보는 방이 아니라 달리는 방이라, 디딜 자리와 무너진 것이 한눈에 갈려야 한다. 밟는 것은 윗면이 평평하고 앞 모서리에 바랜 흰 칠이 있으며, 무너진 것은 기울었거나 위가 뾰족하고 더 어둡다. 새 잔해를 놓으면 먼저 0.3배로 줄인 그림에서 발판과 섞이지 않는지 본다.

막 5의 방은 다 지은 뒤 게임의 장치를 놓기 전에 `chill()`을 한 번 불러 물기를 뺀다. 안전 노랑과 불씨와 등의 유리는 그대로 남는다. 잉걸불빛은 `EMBER` 하나만 쓰고, 게임에서 찍은 그림에서 붉은 자리의 밝은 쪽 5 %를 가장 밝은 채널로 재어 0.45에 맞춘다. 지금은 승강로의 맨 아래가 0.47, 꺼진 통로가 0.44이다. 연기는 불빛이 벽을 핥는 자리에만 옅게 두고 요원이 달리는 높이에는 두지 않는다. 바깥의 남청과 호박이 돌아오는 `escape_destroy_2`에서는 지붕이 있는 데까지만 `chill()`을 부르고, 하늘과 도시와 가로등은 `Night.gd`와 `Street.gd`의 색을 그대로 쓴다.

| 부르는 법 | 무엇 |
|---|---|
| `lagging(널이 끊기는 x들, x 를 받아 무너진 정도를 돌려주는 함수)`, `footing(x0, x1)`, `roof(x0, x1, {up, sides})`, `rockface(x0, x1, y0, y1, z, {tone, lean, light})` | 흙막이 널을 끼운 벽과 어깨, 버팀틀이 딛고 선 밑단, 천장 한 토막, 암반의 잘린 앞면. `rockface`는 땅의 잘린 앞면에도 쓴다 |
| `steel_set(x, 가운데 줄, {w, d, tint, apart})`, `shore(x0, x1, 보의 윗면, z, 기둥들, 기둥 머리가 비켜난 만큼들)` | 강재 버팀틀과 서둘러 세운 받침틀. `set_line()`이 돌려준 성한 틀의 점들을 옮겨 적으면 휜 틀이 된다. 빛줄기가 기둥 앞을 지나가는 틀에는 `apart`를 적는다. 적지 않으면 앞으로 나온 천장의 보와 한 장에 담겨 빛줄기가 기둥에서 잘린다 |
| `tray(x0, x1, 뒤 끝, 앞 끝, {thick, skin})`, `ride(평면, x0, x1, d0, d1, 높이, tint, 문짝 수)`, `motor(평면, x, 내려온 거리, 반 길이, 반지름, tint)` | 앞으로 기울어 내려앉은 바닥판과 거기 실린 설비. `tray`가 돌려준 평면을 뒤의 둘에 그대로 넘긴다 |
| `spill(x, z, 반 너비, 높이, {foot, deep, bars, tone})`, `shards([[x, y, 반 폭, 각도], ...], z)`, `embers(x, z, 반 너비, 높이, 세기, 빛 묶음, {foot, deep})` | 돌무더기, 더미에 박힌 바닥판 조각, 더미 속에서 타는 불씨. 깨진 콘크리트는 마흔 도보다 가파르게 쌓이지 않으므로 반 너비를 높이의 1.15배보다 넓게 적는다. 더 좁으면 원뿔로 보인다 |
| `lift_gate(x, 문턱, 벌어진 폭, z, {room, deep, wreck, tint})`, `lift_car(x0, x1, 지붕, 바닥, z0, z1, 줄이 올라가는 높이, 보이는 옆면, 세기, 빛 묶음, 문틈)`, `car_wreck(x, 땅, 반 폭, 높이, z, 기울기)` | 승강로의 층 문, 멈춰 선 카, 떨어져 부서진 카. `lift_gate`가 돌려준 네모를 벽의 `gaps`에 넘긴다. 벌어진 폭이 0이면 닫힌 문이다. 카는 불을 끄고 문을 거의 닫아 둔다. 환하게 열린 칸은 타고 나가는 출구로 보인다 |
| `guide(x, 위, 아래, 벽, z, 받침들, 휘는 높이)`, `snapped(x, 위, 아래, z, 말린 크기)`, `perch(x들, 윗면, 벽, 앞 끝, 내려온 길이)` | 안내 레일, 끊어진 줄, 무너진 판을 받친 벽의 받침보 |
| `catwalk(x0, x1, y, z0, z1)`, `torn_edge(x, 빈 쪽, y, 두께, z0, z1)`, `hung_tray(a, b, z, 봉들, 늘어진 길이)`, `tube_lamp(x, 천장, z, 반 길이, 세기, 빛 묶음, 내려앉은 길이)` | 꺼진 바닥에 남은 격자 통로, 뜯긴 바닥판의 끝, 천장에 매달린 배선 통로, 천장의 긴 등. 배선 통로는 발판으로 보이지 않게 얇고 어둡게 두고 게임 면에서 140 넘게 물린다 |

**통신 중계소(`Mast.gd`)**

첫 방(`relay_station_0`)과 둘째 방(`relay_station_1`)의 부품이다. 도파관과 외함과 콘크리트 발판은 셋째 방도 `Tower.gd`를 거쳐 쓴다. 첫 방에서는 큰 접시 하나의 급전부에 달린 작업등이 접시의 속면을 비추고, 접시가 그 빛을 마당에 되비춘다. 오른쪽으로 갈수록 접시가 작아지고 많아진다.

| 부르는 법 | 무엇 |
|---|---|
| `dish(테의 가운데, 반지름, 겨누는 쪽, {long, rows, tint, rim, bands})`, `feed(접시, 세기, {legs, size, group, col})`, `beacon(접시, 더하는 빛, group, 자리)`, `pedestal(접시, 땅, {door, wide, lamp, group})` | 접시 안테나, 그 앞의 급전부와 작업등, 신호를 보내는 동안 켜지는 등, 받침대. `dish`가 돌려준 값을 뒤의 둘에 그대로 넘긴다. 세기가 0이면 작업등을 달지 않는다 |
| `guide(지나는 자리들, 반 너비, 반 높이, {tint, step, flange})`, `rack(x, 땅, 밑면들, z, 두 다리 사이의 반)` | 네모난 도파관과 그것을 받치는 문틀 모양의 받침. 마디마다 곧고, 꺾이는 데는 직각이다 |
| `bent(모서리들, 반 깊이, 반 높이, {cut, step, tint})` | 모서리를 45도로 깎은 도파관. 한 깊이에만 놓이므로 부르는 쪽이 `k.card`로 깊이를 정한다. 나란한 줄은 바깥을 도는 것일수록 `cut`을 크게 적어야 모서리에서도 간격이 같다 |
| `faced(x0, x1, y0, y1, z, 창들, tint, seed)`, `tank(창, z, 종류, 반지름, 반 길이, 간격, 굵기)`, `meters(x0, y, z, 바늘의 각도들, 손잡이들, 켜진 점들)` | 냉각 그릴 창을 낸 송신기의 앞판, 창 속의 코일(0 누운 것, 1 선 것)이나 도자기 통(2), 네모난 계기 한 줄. `faced`와 `meters`는 덩어리를 연 채로, `tank`는 닫은 뒤에 부른다 |
| `tapped(x0, x1, y0, y1, 벽, 땅, 선들의 x)` | 앞판을 떼어 낸 벽의 배전함과 거기서 바닥까지 내려오는 굵은 선. 방해 장치가 물린 자리에 둔다 |
| `plinth(x0, x1, y, 땅, z0, {thick, tint, in, joint})`, `cabinet(x0, x1, y0, 땅, z0, z1, {doors, tint, skip, base})` | 콘크리트로 된 발판, 문이 여럿 달린 옥외용 외함 |
| `strut(a, b, 반지름, tint)`, `guy(아래, 위, 반지름, {tint})` | 비스듬히 뻗은 곧은 막대, 곧게 당긴 지선. `guy`는 아직 쓴 방이 없다. 셋째 방은 앵커 판까지 한 장에 담는 `Tower.stays`를 쓴다 |

접시는 좌우와 위아래로 함께 기울어 있어 `k.bands`로 나눠 담는다. 카메라가 640px 비켜섰을 때 이웃한 띠끼리 1.2px 넘게 벌어지지 않도록 `dish`가 띠의 수를 셈한다. 지름 560인 접시가 69장, 지름 200 안팎인 접시가 14~21장이다. 접시가 마당을 되비추는 빛은 접시 앞에 놓은 `rect_light` 하나로 흉내 내고, 접시를 담은 자리의 `lights`에서는 그 빛을 뺀다.

**탈출로(`Exit.gd`)**

드라이브를 어떻게 할지 고른 뒤에 지나는 네 방(`escape_0`, `escape_extract_0`, `escape_conceal_0`, `escape_leave_0`)에서 쓴다. 네 방은 재질이 같고 빛이 다르다. 비상 갱도는 바닥에 묻은 등이 벽의 숫자를 아래에서 비추고, 봉쇄 게이트는 왼쪽 끝에서 쫓아오는 빛이 셔터 밑으로만 새고, 정비 갱도는 대피 칸의 등 말고는 거의 어둡고, 무인 회랑은 열린 문마다 새벽빛이 든다.

| 부르는 법 | 무엇 |
|---|---|
| `chill(from, marks)`, `stone(tone, seed, 줄눈)`, `iron(tone, o)` | 지금까지 지은 것의 물기를 빼서 차가운 잿빛으로 맞춘다. 게임의 장치를 놓기 전에 부른다. 뒤의 둘은 콘크리트와 칠한 철물의 재질값이다 |
| `uplight(x, y, z, 반 길이, [기운 각도, 고른 각도], 사라지는 각도, 세기, 빛 묶음, 바닥 번호)`, `distance(낱말, 자리, 높이)`, `chevron` | 바닥에 묻은 긴 유도등, 벽에 검게 칠한 남은 거리와 꺾쇠 |
| `door_lamp(자리, 갓의 반 너비, 세기, 빛 묶음, 빛이 번지는 거리)`, `panel_lamp(천장의 자리, 반 크기, 세기, 빛 묶음)`, `hung_lamp(x, 반 길이, 아랫면, z, 천장, 세기, 빛 묶음)` | 갓이 위를 덮은 벽등, 천장에 박은 등판, 봉 둘로 매단 긴 등. 켜진 유리는 `lit` 자리에 담긴다 |
| `climb(단들, 뒷벽, 앞 끝, {floor, roof, riser, fill, cut, lips, up, down})` | 단마다 바닥과 천장의 높이가 다른 통로. 단 하나는 `[왼쪽 끝, 오른쪽 끝, 바닥, 천장, 뒷벽]`이다. 오르는 방, 내리는 방, 떨어지는 방에 모두 쓴다 |
| `plated(x0, x1, 가로 이음매들, z, tint, seed, 구멍)`, `trunk(꺾이는 자리들, z, 반 굵기, tint)`, `gallery(네모, z, 세기, 빛 묶음)` | 쇠판을 이어 댄 벽, 네모난 전선관, 벽의 틈 너머로 보이는 점검 통로 |
| `shutter(x, 반 두께, 바닥, 문짝의 아래 끝, 천장, 뒷벽, 번호, 바닥 번호)`, `drive(x, y, 벽면, 전선관의 높이, tint)` | 내려오다 멈춘 봉쇄 셔터와 그것을 감는 구동부 |
| `louver(네모, z, 빛 묶음, 세기)`, `round_door([x, y, 반지름], 벽면, 바닥)` | 옆 시설의 환기 틈, 닫힌 둥근 철문. 둥근 문의 한가운데에는 둥근 것을 두지 않는다. 테 속에 테가 겹치면 눈으로 보인다 |
| `seat(발치, 돌린 각도)`, `door_frame(x, 반 너비, 윗변, 바닥, 벽면, 벽의 두께, tint)`, `swung_door(돌쩌귀의 x, 왼쪽 -1 오른쪽 1, 너비, 윗변, 바닥, 벽면, tint)`, `bare_room(x, 반 너비, 바닥, 벽의 뒷면, 창이 난 벽, 빛깔, 세기, 빛 묶음, 남긴 물건)` | 의자, 문틀, 직각까지 젖혀 둔 문짝, 창으로 새벽빛이 드는 빈 방. 남긴 물건은 빛줄기 한가운데에 놓여 그림자가 문 밖까지 뻗는다 |
| `bars_down(문구멍의 네모, 살의 앞면, tint)` | 문구멍에 내려져 바닥에 걸린 쇠창살. 바깥이나 환한 방이 보이는데 지나갈 수는 없는 문에 쓴다. 환하게 열린 문은 출구로 읽힌다 |
| `sunbeam(지나는 자리, 가는 쪽, 반지름, 빛깔, 받는 세기, 빛 묶음, 거리)`, `slant_fill([왼쪽 끝], [오른쪽 끝], z, 세기, 빛 묶음)` | 아주 먼 데서 오는 나란한 빛, 천장이 단마다 오르는 방에 보는 쪽에서 드는 약한 빛 |
| `hull(x, z, 반지름, a0, a1, 조각 수, 띠들, 눈의 x)`, `catwalk`, `jet_fan`, `corbel`, `mist`, `fir`, `way_out(dev, map, 방, 천장, 뒷벽, 재질값, 뺄 것)` | 둥근 외벽, 허공의 점검 통로, 송풍기, 까치발, 먼 공기, 바늘잎나무, 나가는 문이 달린 끝 벽 |

- 켜진 유리는 게임이 뒷벽을 가라앉히며 함께 잿빛으로 만든다. 유리만 `lit` 자리에 따로 담고 `look.json`의 `lit`에 `halo`를 적어 둘레에 번지는 빛을 얹는다. 번진 빛은 가라앉지 않으므로 가는 유리는 하얗게 보이지만, 둥글고 큰 유리는 하얀 고리 속의 잿빛 점이 되어 눈알처럼 보인다. 이 부품의 등이 모두 가늘고 긴 까닭이다. 유리는 두께가 4px이 되지 않는 얇은 판으로 둔다. 갓의 깊이만큼 두껍게 두면 위에서 내려다본 윗면까지 그림에 담겨 굵은 잿빛 토막이 된다.
- 창이나 문의 모양대로 잘린 빛은 창 크기의 등으로 만들지 않는다. 좁은 각도로만 빛을 내는 큰 등은 표본이 튀어 그림자의 가장자리가 부스러진다. `sunbeam`처럼 작은 등을 아주 멀리 두고, 그 사이의 하늘 그림은 `k.kind = Kit.LENS`로 놓아 빛을 막지 않게 한다.
- 통로를 비스듬히 훑는 센 빛은 보는 쪽으로 잘린 단면과 발판의 다리까지 하얗게 밝힌다. 그것들은 `cut` 자리에 담고 그 자리의 `lights`에서 센 빛을 뺀다.
- 셔터의 옆면처럼 옆에서 비스듬히 보는 면은 깊게 파지 않는다. 뼈대에 가린 자리는 구워지지 않아 뒤가 비친다. 뼈대는 0.5px만 나오게 하고 나머지는 색으로 가른다.

**정비 야드(`Yard.gd`)**

첫 칸(`car_cover_0`)과 같은 단지의 둘째 칸(`car_cover_1`)에서 쓴다. 세게 켜진 등은 조명탑과 기중기 팔 끝의 작업등 둘이고, 볼거리는 네 기둥 리프트에 들린 탱크차와 엔진을 매단 기중기 차다. 이 방에서는 게임이 골진 화물 컨테이너를 엄폐물로 그린다. 그래서 들어 올린 차는 골진 화물칸이 아니라 둥근 통으로 지었다. 화물칸으로 지었을 때는 몸을 숨길 자리와 배경이 섞여 보였다.

| 부르는 법 | 무엇 |
|---|---|
| `mast(등의 가운데, 땅, 반 너비)`, `lamp(유리의 가운데, 겨눈 자리, 세기, {size, group, inner, outer, shine})` | 살을 엮은 조명탑과 투광등. 세기가 0이면 꺼진 등이다. 켜진 등에는 볼록한 유리가 있어 등이 저쪽을 보고 있어도 켜진 것이 보인다 |
| `genset(x0, x1, y, 땅, z0, z1)`, `gantry(…)`, `scissor(…, 단의 수)` | 발판이 되는 것들. 엔진 발전기의 지붕, 바퀴 달린 정비 갠트리, 가위 리프트 |
| `four_post(양 끝의 x, 앞뒤의 z, 땅, 바퀴길의 높이, 기둥의 위 끝)`, `tanker(가운데 x, 바퀴가 닿는 y, z, 바라보는 쪽, {long, r, tint, tank})` | 네 기둥 차량 리프트와 그 위의 탱크차. 앞바퀴 하나는 떼어 냈다 |
| `tyre_rack(…)`, `culvert(x0, x1, y0, y1, z, 깊이)` | 바퀴 선반, 땅속의 네모난 배수로 |

**송신탑 마당(`Tower.gd`)**

셋째 칸(`relay_station_2`)에서 쓴다. 탑이 마당 한가운데의 콘크리트 기단에 서 있어서 방의 사분의 삼에서 보인다. 기단의 등은 탑만 비추고, 마당은 탑이 되비추는 빛(`rect_light` 하나로 흉내 냈다)과 하늘빛으로 읽힌다. 송신기실에서 나온 도파관은 손잡이가 달린 차단기 함을 지나 기단으로 간다. 그래서 차단기를 내리면 송신이 멎는다는 말이 그림으로도 보인다.

| 부르는 법 | 무엇 |
|---|---|
| `tower(기단 윗면의 가운데, 다리 사이의 반, 위 끝, 마디의 높이, {leg, thin, tint, ring, eye})` | 네모난 철탑. 앞뒤의 면은 한 장씩, 양옆의 면은 접힌 그림이다. `ring`은 지선이 걸리는 고리의 높이들이고, `eye`에는 옆면을 가장 오래 바라보는 카메라의 x를 적는다 |
| `uplight(유리의 가운데, 받침이 앉은 높이, 겨눈 자리, 세기, {size, group, inner, outer, shine, on})` | 두 팔이 머리를 문 투광등. 아래에서 위로 비춘다. 켜고 끄는 등이면 켜진 유리를 담을 자리를 `on` 에 적는다 |
| `stays(앵커 판이 선 자리, 걸리는 모서리의 (x, z), 걸리는 높이들, 화면 밖이라 자를 높이)` | 앵커 하나에서 부챗살처럼 올라가는 지선들과 앵커 판. 같은 세로 면에 놓이므로 한 장에 담는다 |
| `breaker(x0, x1, y, 땅, z0, z1)`, `spare(x0, x1, 땅, z, 반 높이, 칸의 수)` | 지붕이 발판인 차단기 함, 받침목에 뉘어 둔 예비 철골 |

**적을 막아 내는 방 둘(`Core.gd`)**

저지선(`holdout_0`)과 반응로 제어실(`core_defense_0`)은 카메라가 멈춰 있고 눈이 바닥보다 560 높다. 방을 깊게 파면 요원의 뒤에는 잔잔한 바닥만 놓이고 물건과 뒷벽은 요원의 머리 위로 올라가므로, 싸움터를 어둡게 하지 않고도 비울 수 있다. 저지선의 두 문은 적을 다 정리할 때까지 셔터가 내려와 있고, 열린 뒤에 가장 밝은 자리가 된다. 닫힌 동안에는 통로 밑의 작은 등이 적이 서는 바닥을 밝힌다.

| 부르는 법 | 무엇 |
|---|---|
| `gate_wall(방 쪽의 면, 바라보는 쪽, 천장, 땅, 뒤 끝, 문의 뒤와 앞, 문의 위 끝, 낱말)`, `nose(…)` | 끝 벽과 차량 문, 문밖에서 전조등을 켠 화물차. 셔터는 `gate`라는 조각에 따로 담겨 게임이 올리고 내린다 |
| `gate_lamps(방 쪽의 면, 바라보는 쪽, 땅, 문의 뒤와 앞, 문의 위 끝, 잠긴 빛 묶음, 풀린 빛 묶음)` | 문틀을 두른 붉은 등과 초록 등. `lock`과 `go` 자리에 담는다 |
| `blast_wall(…, 문짝이 열린 각도, 낱말, 글씨의 높이)` | 끝 벽과 안쪽으로 열린 두꺼운 문 |
| `pier(…)`, `terrace(가운데, 안팎의 거리, y, 두께, 난간, 밝기)`, `facet(…)` | 앞 끝이 발판이 되는 점검 통로, 가운데를 말굽 꼴로 두른 단, 팔각형의 한 변에 놓는 상자 |
| `ring_desk(…)`, `console_row(…)`, `zone_board(…)`, `lamp_wall(…)` | 고리 모양의 통제 데스크, 제어반 한 줄, 구역 상황판, 계통 표시반 |
| `bell(…)`, `shield_window(…)`, `vessel(…)`, `deep_stem(…)` | 들어 올린 차폐 덮개, 차폐창, 창 너머의 압력 용기, 바닥 밑으로 이어지는 코어의 줄기 |

**케이블이 드리운 갱(`Loom.gd`)**

핵심 회수의 중앙 배선실(`wiring_0`)에서 쓴다. 카메라가 멈춘 방이라 둥근 갱과 휘어진 다발을 카드 한 장에 진짜 원근으로 담는다. 구도를 고른 까닭과 움직이는 부품의 자리는 [`final_boss.md`](final_boss.md) 의 "무대의 그림을 고른 까닭"과 "무대의 부품"에 있다.
노랑은 움직이는 것과 그 끝에만, 바랜 흰 칠은 밟는 모서리에만 쓴다. 보라와 하늘색은 케이블을 흐르는 빛의 색이라 게임이 얹고, 구운 그림에는 넣지 않는다.

| 부르는 법 | 무엇 |
|---|---|
| `sheaf(지나는 자리들, 반지름, 가닥 수, {fine, twist, ties, tone, loose})`, `hood(가운데 x, 쪽, 다발들)`, `swags(벽의 x, 방 쪽, y, z0, z1, 가닥들)` | 케이블 다발, 정수리에서 갈라져 두건처럼 드리운 장막의 한쪽, 벽을 따라 고리마다 늘어진 케이블. 가닥마다 밝기가 다르지 않으면 골판지로 보인다 |
| `well(가운데, 반지름, 앞 끝, 위, 아래, 띠들, 밝기)`, `gallery(가운데, 반지름, y, 나온 길이, 앞 끝)`, `bridge(x, 반 너비, y, z0, z1)`, `far_gate(x, y, z, 빛 묶음)` | 앞이 트인 말굽 꼴의 갱, 갱을 두른 통로의 난간, 허공을 건너는 점검교, 맞은편 벽의 닫힌 문 |
| `balcony(x0, x1, y, foot, 다리의 x들)`, `ledge(x0, x1, y, 까치발들, 뒤 끝)`, `mid_deck(x0, x1, y, 상한 정도)`, `column(x, 위, 아래, z, 밝기)` | 김이 지나가는 격자 발판, 위쪽 발판, 세 모습의 가운데 발판, 기둥 |
| `valve_body(…)`, `signal_box(…)`, `bank(…)`, `gun_mount(…)`, `weight(…)`, `vent(x, y, 추가 찍는 자리인가)`, `eye_ring(자리, r)` | 장치 다섯의 몸과 바닥의 분출구. 장치마다 같은 고리(`eye_ring`)가 있고 케이블의 플러그가 거기에 꽂힌다 |
| `handwheel(…)`, `gun_body(…)`, `gun_barrel(…)`, `deck_chip(i, y)`, `weight_chip(i, …)`, `rope_end(…)`, `loco(x, y)`, `wagon(짐, x, y)` | 움직이거나 부서지는 것. 방과 함께 굽지 않고 `rig()` 의 `loose` 에 적어 따로 굽는다 |

**불이 꺼진 층(`Unlit.gd`)**

어두운 방 시험판(`dark_trial_0`)에서 쓴다. 게임이 방을 어둡게 그리고 등 밑과 손전등이 닿은 자리만 구운 색으로 드러내므로, 다른 방과 거꾸로 짓는다. 방 전체를 불을 다 켠 것처럼 고르게 비추고, 등 셋의 빛과 그림자만 제자리에 넣는다.
어둠 속에서는 구운 그림의 밝기만 검푸르게 남고, 그마저 밝기 0.42에서 잘린다(`baked.gdshader`의 `lights_out` 갈래). 그래서 벽은 0.35 언저리에 두고, 밟는 모서리와 상자의 테두리는 그보다 밝게, 틀과 기계는 그보다 어둡게 둔다. 모두 밝으면 어둠 속에서 한 덩어리가 된다.
손전등의 빛은 z -200 뒤에서 240px마다 셋 가운데 둘 가까이 줄어든다. 알아봐야 하는 물건은 z -300 앞에 둔다. 관제실의 상황판을 z -392에서 -302로 당긴 까닭이다.
등 밑의 바닥은 게임이 가장 밝게 드러내는 데다 뒤의 결까지 가라앉히므로, 긁힌 자국과 바퀴 자국은 다른 방보다 곱절 진하게 둔다. 물건은 등에서 가까운 z -90 앞에 놓아야 그림자가 빛 속에 든다.

| 부르는 법 | 무엇 |
|---|---|
| `gallery(x0, x1, 윗면, 뒤 끝, 난간 밑동의 x들, seed)`, `prop(x, y0, 바닥, z, 반 너비, seed)` | 벽에서 내민 콘크리트 회랑과 그것을 받치는 기둥 |
| `stairs(배치 자료의 flights 한 줄, 바닥)`, `rail(x0, x1, y, z)` | 걸어서 오르내리는 쇠 계단, 뒤쪽 난간. 디딤판의 수와 자리는 판정(`scripts/stage/Flight.gd`)과 같다. 디딤판마다 따로 담겨서 카메라가 오르내리면 윗면이 저마다 열린다. 난간과 버팀 기둥은 뒤에만 있다. 계단 바로 뒤에는 상자 모양의 물건을 두지 않는다. 어둠 속에서 층계의 톱니와 섞인다 |
| `crate(x, 바닥, 너비, 높이, 종류)` | 뒤에 숨는 운반 상자. 판정과 크기가 같다. 0 골이 진 군용 상자, 1 알루미늄 테의 장비 상자, 2 쇠띠를 두른 나무 상자, 3 바람구멍이 난 철제 함 |
| `hang_lamp(자리, 매단 곳의 높이)`, `shine(자리, 바닥, 빛의 반너비, 세기, 빛 묶음)` | 갓등과 그 빛. 켜진 불빛은 게임이 덧그리므로 갓과 줄만 있다 |
| `mimic(네모, z, 빠진 칸들)`, `trace(네모, z, 점들, 색, 굵기)`, `symbol(네모, z, 칸, 종류, 크기, 색)` | 꺼진 상황판과 거기에 붙인 선과 기호. 점과 칸은 판의 왼쪽 위에서 40px 단위로 센다 |
| `desk(x0, x1, 바닥, z, 화면들, 종이들)`, `folding_chair`, `toolbox`, `files`, `office_door`, `notice`, `vent` | 관제 책상과 꺼진 화면, 접는 의자, 공구함, 서류함, 사무실 문, 게시판, 바람구멍 |
| `vessel(x, z, 반지름, 몸통의 위, 아래, 바닥, 칠, 용접한 띠들)`, `manhole(x, y, z, 반지름, 칠)`, `crawlway(map, 두께, 갈빗대의 x들, 빛 묶음)` | 천장까지 닿는 압력 용기와 맨홀, 바닥판 밑의 낮은 틈 |

상황판의 계통도는 이 층을 옆에서 자른 모습이다. 위층 회랑 넷과 계단 셋과 등 셋의 자리는 배치 자료에서 읽어 그리므로 배치를 고치고 다시 구우면 함께 바뀐다. 방을 가르는 벽 셋은 방 파일에 적은 자리다.

**밤하늘과 먼 풍경(`Night.gd`)**

| 부르는 법 | 무엇 |
|---|---|
| `sky({clouds, moon, horizon, top, low, glow, reach})` | 하늘 한 장. 먼 것의 공기 색도 여기서 정해지므로 가장 먼저 부른다. `moon`은 `Vector4(x, y, 반지름, 0.19)`다. `top`은 머리 위, `low`는 지평선 가까이의 공기색이고, `glow`는 도시가 올려 비추는 빛, `reach`는 그 빛이 번지는 높이다. |
| `city(x0, x1, 밑동, 낮은 키, 높은 키, 시차, {seed, lit, big, gap})`, `ridge(x0, x1, 밑동, 키, 시차)`, `trees(x0, x1, 밑동, 키, 시차, {pines})` | 도시, 산등성이, 숲의 윤곽 |
| `silo(x, 밑동, 키, 시차)`, `works(x0, x1, 밑동, 키, 시차)`, `tank`, `chimney`, `column`, `crane(x, 밑동, 키, 팔, 시차, dir)`, `pylon` | SILO-7 본체, 공장 한 무리, 저장 탱크, 굴뚝, 증류탑, 타워 크레인, 송전탑 |
| `moonlight(비출 자리, 빛이 오는 쪽, 세기, 빛 묶음)`, `mirror(x0, x1, foot, z, 밝기)` | 달빛, 물과 유리에만 비치는 하늘 |
| `zones()` | 하늘과 먼 풍경을 굽는 값. 방 파일의 `zones()`에 `merged`로 더한다. |

먼 것의 자리와 크기는 화면에 보이는 px로 적는다. x는 카메라가 방의 왼쪽 끝에 있을 때 보이는 자리이고, 시차가 0.90인 것은 카메라가 1px 갈 때 0.10px만 흐른다. 높이는 방의 바닥을 기준으로 맞아서 지평선은 늘 바닥 - 130, 땅에 선 것의 밑동은 바닥 + 40이다. 시차가 0.95를 넘으면 하늘과 한 장에 담긴다. 위아래로 긴 방에서는 카메라가 오르는 동안 먼 것의 밑이 드러나므로 0.90의 도시는 밑동을 바닥 + 130으로 내리고, 그 뒤에 0.98의 도시를 한 겹 더 둔다.

### 빛의 세기

켜진 등은 한 화면에 하나만 세게 두고 나머지는 그 절반 아래로 낮춘다. 등 사이의 거리는 고르지 않게 한다. 색은 `AMBER`(나트륨)가 기본이고, 찬 빛은 `COLD`다.

| 빛 | 어울리는 세기 |
|---|---|
| `skylight(x0, x1, 400, e)`와 `s.moonlight(..., e, 8)` | 야외 방은 0.18~0.20에 달빛 0.20~0.22를 더한다. 세로 방은 달빛을 0.40~0.60으로 올린다. |
| `fill(x0, x1, CEIL + 30, e)` | 콘크리트와 타일 방은 0.34~0.40, 벽돌 방은 0.60, 갓등이 여섯인 훈련장은 0.16이다. |
| `lamp_post`, `wall_lamp`, `tripod_lamp` | 2400, 1300, 2600 |
| `shade_lamp(자리, r, 세기, 대의 길이)` | 바닥에서 330 위에 달 때 반지름 22면 900~1100, 반지름 20이면 500이다. |
| `bulkhead(자리, r, 세기, 전선관의 높이)` | 반지름 9에 70~160이다. 160이면 벽의 반지름 130px쯤이 밝아진다. |
| `work_lights`, `carriage`, `bored`, `adit` | 등 하나에 260, 기구 하나에 34, 420, 220 |
| `drain_grate`, `light_well` | `up` 60에 6000, `back` 0.10으로 기울인 세로 방의 맨홀은 180000 |
| `gauge_board`, `booth`, `control_room`, `observation` | 300, 90, 105, 150 |

부품에 없는 등은 `k.rect_light(자리, u, v, 방향, 색, 세기, 안쪽 각, 바깥 각, 빛 묶음)`으로 단다. 거리 d에서 받는 세기는 `세기 * 4 * |u| * |v| / d²`이고, 벽이 밝게 읽히는 값이 2.2, 땅에 고인 빛이 1.5~3.5다. 유리의 밝기(`shine`)는 화면에 보이는 값일 뿐이라 세기와 따로 6~9로 정한다.

벽에서 60 넘게 떨어진 등과 하늘을 등진 등에는 인자에 `"glow": glow`를 적는다. 안개에 번진 빛은 그 뒤에 있는 벽의 그림에 함께 담긴다. 그래서 그냥 두면 카메라가 옆에 섰을 때 번진 빛만 등에서 30~60px 떨어져 보이고, 하늘에는 아예 생기지 않는다. `glow`를 적은 등은 번진 빛만 따로 구워 등의 깊이에 얹는다. `glow`는 `write`가 만든 방 파일에 있는 배열이고 `beams()`가 그것을 돌려준다. 이런 등은 빛 묶음 16~128을 차례로 쓰므로 `setting()`의 `fog_lights`는 1로 둔다. `lamp_post`, `wall_lamp`, `tripod_lamp`, `shade_lamp`, `bulb`, `lens`, `work_lights`가 이 인자를 받는다.

벽에 붙은 등은 벽까지가 몇 px 라서 제 둘레만 동그랗게 밝힌다. 그런 등만 드문드문 단 굴은 등과 등 사이가 한 가지 밝기로 이어져, 빨리 달릴 때 지나가는 것이 보이지 않는다. 맞은편 벽에서 되비친 몫으로, 등에서 앞으로 150 쯤 떨어진 허공에 보이지 않는 등(`k.rect_light`)을 하나 두고 벽을 넓게 비춘다.
이 등은 벽등과 다른 빛 묶음에 넣는다. 같은 묶음이면 벽등의 번진 빛을 구울 때 허공의 이 자리까지 뿌옇게 빛난다.
게임이 배경을 가라앉히면 벽등의 유리는 꺼진 것처럼 어두워진다. 인자에 `"glow"`를 적어 둘레의 빛을 따로 굽되, 등이 작으므로 화질(`scale`)을 0.9 로 올리고 깊이를 유리보다 앞에 둔다. 적지 않으면(0.5) 번진 빛이 네모나 보인다. 유리와 쇠망은 `k.card` 하나에 담는다. 나누면 앞으로 나온 쇠망만 가라앉지 않아 밝은 줄로 남는다.
본보기는 `cut_0.gd`의 `_wall_lamp`와 `_pool`과 `beams`이다.

### 재질과 얼룩의 값

부품 대신 `k.block`으로 직접 지을 때 쓴다. `b`는 재질마다 뜻이 다른 네 값이다. 얼룩은 `"takes": true`를 켠 도형에만 붙고, 도형 하나에 255개까지 붙는다.

| 재질(`Kit.M`) | `b`의 네 값 | 어울리는 색(`tint`) |
|---|---|---|
| `BRICK` | 길이, 단의 높이(0이면 15와 5.6), 때, 낡음 | (0.140, 0.093, 0.076), 어두운 하수도는 (0.118, 0.095, 0.083) |
| `TILE` | 가로, 세로(0이면 10.4와 5.2), 때, 떨어져 나간 정도(음수로 적으면 -1에 가까울수록 반듯하고 줄눈이 옅은 타일) | (0.46, 0.45, 0.40), 때 탄 것은 (0.40, 0.40, 0.36) |
| `ASPHALT` | 젖음, 낡음, 고인 물, 되비추는 세기(0이면 0.26) | (0.074, 0.074, 0.076) |
| `GRAVEL` | 자갈이 덮은 정도, 돌의 크기(0이면 4.2), 젖음, 기름 | 자갈 (0.105, 0.089, 0.071), 흙 (0.092, 0.078, 0.062) |
| `WATER` | 물결, 거품(1 이상이면 떨어지는 물), 흐르는 쪽(0 가로, 1 앞뒤), 되비추는 세기 | (0.010, 0.014, 0.013), 흐린 물은 (0.024, 0.032, 0.029) |
| `TIN` | 한 장의 너비, 길이, 녹, 칠한 함석인가. 도형 `WAVE`에 `a` (7.4, 1.5)와 함께 쓴다. | (0.42, 0.43, 0.44), 칠한 것은 (0.085, 0.125, 0.130) |
| `IRON` | 판의 너비, 높이, 녹물, 남은 칠 | (0.080, 0.092, 0.090) |
| `BOARD` | 널의 폭(0이면 상자 하나가 한 장), 갈라짐, 시멘트 자국, 젖음 | (0.175, 0.142, 0.106) |
| `PLAIN` | 흘러내린 때, 고른 정도(0이면 붓 자국이 있고 1이면 고른 회칠), 쓰지 않음, 1이면 빛을 먹는 검은 칠 | 벽은 (0.318, 0.356, 0.334) |
| `GALV` | 녹(-0.6이면 새것), 아연의 꽃무늬를 지우는 정도(0 그대로, 1 매끈함) | 덕트는 (0.300, 0.310, 0.306). 지름이 사람보다 큰 덕트는 둘째 값을 1로 적어야 붓 자국처럼 보이지 않는다 |
| `PANE` | 켜진 불(0.3~0.6), 깨짐, 먼지, 속의 모습(1 맨 유리, 2 커튼, 3 블라인드, 4 선반) | 불의 색 |
| `LEAF`(도형 `BUSH`) | 덤불은 (0.030, 0.042, 0.022), 풀은 (0.040, 0.050, 0.024) 색으로 쓴다. | |

| 얼룩(`Kit.K`) | 마지막 네 값 | 색 |
|---|---|---|
| `WET` | 갈래의 너비(0이면 바닥의 얼룩), 시작하는 높이가 들쭉날쭉한 정도 | 검정에 가까운 색 |
| `MOSS` | 짙어지는 쪽(1 아래, -1 위), 도톰함 | (0.050, 0.066, 0.030) |
| `SALT`, `TIDE` | 쓰지 않는다. 벽돌의 소금기와 물이 찼던 줄이다. | (0.42, 0.41, 0.39), (0.24, 0.22, 0.17) |
| `POSTER` | 그림(0 눈, 1 띠와 원, 2 표, 3 굵은 점), 찢긴 정도, 둘째 잉크, 씨앗 | 종이의 색 |
| `SPRAY` | 모양(0 고리, 1 화살, 2 빗금 셈, 3 꺾인 선), 선의 반 너비, 씨앗 | 물 빠진 색 |
| `MOSAIC` | 조각의 크기, 떨어진 정도, 가운데 원의 크기 | 바탕의 색 |
| `FOAM`, `STREAM` | 고리의 간격(0이면 9). 물의 양(0~1), 올의 너비(0이면 4.2) | (0.235, 0.245, 0.232) |

벽에 칠한 글자는 `k.letters(낱말의 열쇠, 자리, 높이, Kit.F.WALL, 색, 남은 정도)`로 쓴다. 마지막 인자는 밝기가 아니라 칠이 남은 정도이고 0.70~0.80이 알맞다. 낱말은 `rooms/<방>.words.json`에 `{열쇠: [낱말, px, 스텐실인가, 획에 덧대는 두께]}`로 적는다. 마지막 값은 적지 않아도 되고, 그러면 px의 14분의 1이다. 숫자나 큰 글씨는 그대로 두면 되지만, 높이가 20px이 안 되는 한글은 덧댄 획에 받침이 막혀 "환승"이나 "폐쇄"가 뭉개진다. 그럴 때는 `["환승", 54, false, 1]`처럼 px을 54로, 덧대는 두께를 1로 적는다.

### 지킬 것

1. 방의 끝을 화면에 보이지 않는다. 카메라가 끝에 붙으면 z -240의 벽은 방의 끝에서 118px이 더 보인다. 벽과 천장과 바닥은 양 끝에서 160 넘게, z -640의 먼 벽은 330 넘게 더 내민다. `road`의 뒤 끝은 그 위에 선 모든 것보다 뒤까지 깐다. 모자라면 건물 밑으로 하늘이 띠처럼 보인다.
2. 관과 전선과 보는 양 끝이 어디로든 들어가야 한다. 벽과 바닥으로 들어가거나 화면 밖으로 나간다. 사용자가 견본에서 가장 먼저 짚은 것이 가다가 끊긴 관이었다.
3. 발판마다 무게를 받는 것이 눈에 보여야 한다. 벽이 있으면 `shelf`, 없으면 `stand`, 천장이 가까우면 `hung_deck`이다. 까치발이 벽 없는 데에 걸리면 `on`이나 `feet`로 옮긴다.
4. 밟을 수 없는 것의 넓은 윗면은 어두운 색(`SOOTY`)으로 두고 z -100보다 뒤에 놓는다. 순검정(`DULL`)은 넓은 면에 쓰면 구멍처럼 보이므로 가는 난간과 줄에만 쓴다.
5. 바랜 흰 칠(`lip`)은 밟는 앞 모서리에만, 안전 노랑은 움직이는 발판에만 쓴다.
6. 벽을 상자 몇 개로 나눌 때는 같은 `skin`을 준다. 벽의 무늬는 방의 좌표와 씨앗으로 정해지므로 값이 같으면 이음매가 보이지 않는다.
7. 갓등은 물건에서 멀리 단다. 가까우면 그 물건만 하얗게 탄다. 등 뒤에 놓은 가구도 앞면이 타므로 등 앞쪽에 두어 어두운 윤곽으로 보이게 한다. 유리가 등의 머리 속에 묻히면 빛이 나오지 않는다.
8. 달빛의 방향은 z를 1.4쯤 주어 벽에 비스듬히 닿게 한다. 벽과 나란하면 창턱마다 긴 빗금 그림자가 진다.
9. 바닥에 고인 물에 비치는 것은 수면에서 70px 위까지의 벽과 낮은 등이다. 물을 반짝이게 하려면 그 높이에 등을 둔다.
10. 등간격으로 선 세로줄을 만들지 않는다. 터널의 뼈대, 울타리 기둥, 까치발은 간격을 흩는다.
11. 긴 띠등 하나로 방 전체를 밝히지 않는다. 1700px마다 나누지 않으면 거칠고 느리다. `fill`과 `skylight`는 스스로 나눈다.
12. `look.json`의 `layers`에서 `sky`와 `far`의 `sharp`를 0.0으로 둔다. 날을 세우면 먼 것의 윤곽에 밝은 실선이 생긴다. 시차 1.0은 0으로 나누게 되므로 하늘도 0.98에 둔다.
13. 재질의 셰이더를 고친 뒤 첫 번째 굽기는 50초쯤 더 걸린다. 다른 사람이 다른 셰이더로 구워 캐시가 밀려나도 그렇다. 셰이더의 주사위 `h21`, `h31`, `h33`은 받은 수를 정수로 버린 뒤 섞으므로 씨앗에는 31 이상을 곱해 넣는다. 그러지 않으면 이웃한 부품이 같은 무늬로 나온다.
14. 굴(`bore`, `brick_arch`, `confluence`, `portal`, `adit`, `bored`)의 속은 앞에서 본 그림 한 장에 담긴다. 굽은 안쪽은 면으로 나눌 수 없어서다. `check`가 이 속의 깊이가 다르다고 알려도 `truth`의 그림과 나란히 보아 맞으면 넘어간다. 셔터의 두 기둥도 `check`와 `holes.py`에 늘 걸리는데, 게임이 z 0에 그리는 문짝과 맞추려고 일부러 z 0에 담은 것이라 그대로 둔다. `rl.rib`의 옆면은 반달 모양의 고리를 통째로 놓은 것이라, 천장을 넘어 눈앞으로 내려오는 앞쪽 절반이 정답 그림에만 굽은 줄로 나온다. `cut_0`에서 z 237로 적히는 한 줄이 그것이고, 게임의 그림에는 없다. 구멍의 둘레나 벽 앞의 것을 알리면 고친다.
15. `Parts.gd`에도 `track`, `stand`, `chunk`, `saddle`이 있는데 인자가 다르다. 위의 표에 적은 것은 모두 `tools/bake/parts/`의 것이다. 견본 방의 것은 `p.`로 부른다.
16. 굵은 관은 화면과 나란히 놓거나 땅과 천장으로 보낸다. 벽 쪽으로 꺾으면 앞뒤로 뻗은 몸통이 구워지지 않아 이음 테만 뜬다. 가까운 벽(z 60px 안쪽)으로 짧게 들어가는 것은 괜찮다.
17. 땅에 선 두꺼운 원통을 `k.card` 한 장에 담을 때는 가장 앞의 깊이를 적는다. 가운데 깊이를 적으면 앞쪽 땅이 둥근 밑동을 덮는다.
18. 카메라가 위로도 움직이는 방은 가장 높은 카메라(`setting()`의 `view` 셋째 수)에서도 본다. 이단 점프로 담보다 높이 뛰면 담 뒤의 땅과 지붕의 윗면과 먼 풍경의 밑동이 드러난다. 담 뒤의 땅은 `"fog_lights": 0`인 자리에 담는다.
19. 앞에서 곧바로 보이는 나선 철조망은 `COIL` 하나로 지으면 톱니로 보인다. 비스듬히 기운 고리(`TUBE`)를 겹쳐 놓는다. 비스듬한 벽 위의 것은 `COIL`로도 고리로 보인다. 보기는 `rooms/perimeter_0.gd`의 `_outer_wall`에 있다.
20. `k.mass`의 두 모서리는 그 속에 든 벽의 겉과 3px 안으로 맞춘다. 지붕과 벽과 바닥판의 너비가 서로 다르면 덩어리를 나눠 연다. 하나로 묶으면 옆면 그림이 어느 것에도 닿지 않아, 옆에서 볼 때 벽이 통째로 빠진다. 골함석처럼 골이 3px보다 깊은 것은 `"tol": 8.0`을 적는다. 구멍의 옆벽처럼 둘레 상자의 면이 아닌 자리는 `k.face(번호, "l"/"r"/"t", lo, hi)`로 더한다. 차처럼 모서리가 둥근 몸에 면을 더할 때는 `"lip": false`를 적는다. 적지 않으면 앞 끝의 폭 3px 테에 먼 쪽 지붕까지 담겨 가시처럼 솟는다.
21. 틈을 볼 때는 먼저 `pack`을 하고 `seams`를 돌린다. `seams`는 날것이 아니라 게임에 묶인 파일을 본다. `check`와 `seams`가 풍경으로 보고 빼는 z -325 너머는 `holes.py`로 본다.
22. 뒷벽의 밑동은 바닥 아래로, 양 끝은 옆벽 뒤로 8px쯤 넘긴다. 딱 맞추면 두 그림의 흐린 가장자리 사이로 하늘이 1px 실선으로 새는데, 폭이 좁아 `holes.py`도 알리지 않는다.
23. 천장에 매단 보는 천장의 밑면에서 딱 시작한다. 몇 px 라도 묻으면 두 면의 앞뒤가 깊이마다 갈려 넓은 천장이 스무 토막 넘게 썰린다. 바닥에 얹는 것도 같다.
24. 천장은 문 위를 건너는 벽에 닿는 데까지 잇는다. 벽기둥에서 끝내면 요원이 높이 뛰어 화면이 올라갈 때 그 사이로 검은 틈이 보인다.
25. 굽은 천장에 비스듬히 묻히는 벽은 `k.mass`의 `past`에 천장을 이루는 도형들의 번호를 적는다. 적지 않으면 묻힌 몫이 옆면의 그림에 검게 담겨 천장을 덮는다. 그 자리의 광선이 천장보다 앞에서 떠나도록 `zones()`에 `near`도 적는다(처음 값은 90).
26. 열차를 타고 빠르게 지나가는 구간은 화질을 낮춘 자리(`rush`)에 담는다. 가로 13200px 인 `cut_0`은 그렇게 해서 파일을 3.4 MB로 묶었다. 걸어 다니는 구간의 화질은 낮추지 않는다. 그래도 이 방의 화소는 35.6 M(그래픽 메모리 142 MB, 폰은 그 4분의 1)으로 한도 24 M을 넘는다. 방의 길이가 다른 방의 서너 배이기 때문이다. 본편으로 옮길 때는 길이를 나누거나 등이 켜진 모습의 화질을 더 낮춘다.
27. 달리는 구간에서는 화면의 아래 3분의 1에도 지나가는 것을 둔다. 벽보다 앞에 놓은 것은 벽보다 빨리 지나가므로 속도가 드러난다. 요원의 발보다 아래에 낮게 깔고 받침의 간격을 흩는다. 본보기는 `cut_0.gd`의 `_drain`이다.
28. 바닥에 그은 선과 바퀴 자국은 재질이 `Kit.M.FLOOR`인 바닥에 남긴다. `CONCRETE`의 윗면에는 먼지가 칠보다 위에 앉아서 자국이 거의 보이지 않는다.
29. 거칠게 굽는 그림 둘이 모서리를 맞대는 자리에서는 한쪽을 다른 쪽 밑으로 30px쯤 넣는다. 맞대기만 하면 흐려진 가장자리 사이로 빈 데가 비친다. 둘레가 어두운 동안에는 보이지 않다가 폭발이 그 자리를 밝히면 검은 줄로 드러난다.

세로 방 셋(`rooftops_0`, `sewers_1`, `watchtower_0`)도 가로 방과 똑같이 `look`과 `write`로 시작한다. `setting()`의 `view`에 적힌 `Kit.view_of(map)`이 세로 방의 원근을 고르고, `look`은 꼭대기에서 바닥까지의 화면을 위아래로 이어 붙여 준다. 세로 방에서만 틀리기 쉬운 것은 `baked_rooms.md` 3.9에 있다. 앞뒤로 30px 넘게 깊은 것을 새로 지으면 `k.solid`나 `k.mass`로 감싸고, 위와 아래 두 높이에서 `truth`의 그림과 나란히 본다.

### 근거

어두운 밤을 읽히게 그린 게임들은 세부를 늘리지 않고 빛과 깊이를 나눴다. INSIDE는 물건이 적을수록 하나하나가 무거워진다고 보고 [세부를 덜어 냈고](https://blog.playdead.com/articles/the_weight_of_detail/weight_of_detail.html), [등마다 둘레의 안개를 밝혀](https://blog.playdead.com/articles/the_lighting_of_inside/lighting_of_inside.html) 앞뒤를 갈랐다. Ori and the Will of the Wisps는 [자산마다 빛의 방향 그림을 따로 그려](https://www.thegamer.com/ori-and-the-will-of-the-wisps-artists-hand-painted-30000-light-maps/) 한 광원 아래 묶었고, Rayman Legends는 [인물을 빛으로 띄우거나 실루엣으로 만들었다](https://www.wikipedia.org/wiki/Rayman_Legends). 그래서 부품에는 큰 덩어리와 까닭 있는 자국만 두고, 빛은 방마다 하나를 세게 쓰게 했다.

벽돌은 모르타르가 [먼저 삭고](https://www.buildingscience.com/sites/default/files/migrate/pdf/BSI-011_Small_Sacrifices_rev.pdf), 서리 피해는 [땅 가까이에 몰리고](https://www.designingbuildings.co.uk/wiki/Frost_attack), 소금기는 [물이 마르는 자리에 남는다](https://www.greenbuildingadvisor.com/article/efflorescence-water-damage-building-science-podcast). 역의 타일은 뉴욕 [Chambers St 역](https://untappedcities.com/?p=413736)처럼 물이 샌 자리부터 덩어리로 떨어진다. 젖은 땅이 어두워지고 거울처럼 비치는 것은 [Lagarde의 관찰](https://seblagarde.wordpress.com/2012/12/10/observe-rainy-world/)을, 골함석이 자른 끝과 겹친 자리부터 녹스는 것은 [NSW 유산 관리 안내](https://www.environment.nsw.gov.au/sites/default/files/heritage-maintenance-corrugated-roofing-information-sheet.pdf)를 따랐다. 도시 위의 구름이 하늘보다 밝은 까닭은 [도시의 빛을 되비추기 때문](https://pmc.ncbi.nlm.nih.gov/articles/PMC3047560)이다.

치수는 [비계 한 단 2.0 m](https://scaffmag.com/scaffolders-resource/tube-fitting/independent-tied-scaffolds/), [울타리 높이 2.4 m와 눈 50 mm](https://www.spc.int/sites/default/files/tenderfiles/2022-12/Annex%20to%20Scope%20of%20Works%20-%20Fencing%20Specs.pdf), 궤간 1435 mm, [객차 19.5 x 3.12 x 3.8 m](https://en.wikipedia.org/wiki/Seoul_Metropolitan_Subway_rolling_stock), [볼류트 펌프의 케이싱](https://ksb.com/en-global/centrifugal-pump-lexicon/article/volute-casing-pump-1117514), [이동식 파쇄기의 몸](https://metso.com/globalassets/portfolio/lokotrack-lt-series/leaflet-lokotrack-lt106-product-spread-4298-11-23-en-agg.pdf)에서 가져왔다. 승용차, 침목, 승강장의 높이, 벽돌, 모래주머니의 크기는 출처를 찾지 못해 흔히 알려진 값을 썼다.

냉각동은 도는 시설의 속이라 기계실과 발전소를 보고 지었다. 둥근 구멍을 콘크리트에 바로 뚫은 팬 자리와, 고칠 팬을 레일로 옆에 빼고 짝이 되는 팬을 들이는 방식은 [머지 강 밑 터널의 환기소](https://www.gracesguide.co.uk/Queensway_Tunnel)에서 가져왔다. 누운 통의 크기와 배열은 [개빈 발전소의 급수 가열기](https://people.ohio.edu/urieli/thermo/Applied/Chapt.7_11/SteamPlant/Gavin_pics/Closedfwheaters.html)를 보고 잡았다. 안장 하나는 붙박이고 다른 하나는 통이 더워져 늘어날 때 미끄러진다는 것은 [기술자들의 문답](https://eng-tips.com/threads/positioning-of-fixed-and-sliding-saddles-for-a-horizontal-shell-amp-tube-heat-exchanger.450163)의 요약에서 읽었다. 가위식 작업대, 점검창의 바람개비, 공기 탱크의 치수는 출처를 찾지 못해 흔히 알려진 모양을 썼다.

창고는 치수가 정해진 물건이 많아 규격부터 보았다. 도크 바닥이 마당보다 48인치 높고 문의 폭이 9~10피트이며 문짝이 레일을 타고 곧게 오르는 것은 [도크 설계 표준](https://mhi.org/downloads/industrygroups/lodem/dock_planning_101.pdf)에서, 마스트가 바닥의 레일 하나 위를 달리고 꼭대기를 천장의 레일이 잡아 주며 통로마다 한 대씩 서는 것은 [스태커 크레인을 쓰는 창고의 설명](https://www.mecalux.com/blog/asrs-warehouse)에서 가져왔다. 계근대가 길과 같은 높이로 구덩이에 앉고 상판을 네 귀퉁이의 저울이 받치는 것은 [화물차 저울](https://en.wikipedia.org/wiki/Truck_scale)을 따랐다. 멀리 있는 밝은 자리가 플레이어를 끌어당긴다는 [유비소프트 토론토의 레벨 디자이너가 한 말](https://www.pcgamer.com/uk/how-level-designers-make-us-feel-smart)을 따라, 랙 사이 통로의 등은 맨 끝의 것만 환하게 두었다.

응축실은 물이 모이고, 맺히고, 고이는 차례로 지었다. 바닥 밑의 저수조는 [휴스턴의 버펄로 바이유 지하 저수조](https://larryspeck.com/architecture/the-cistern-buffalo-bayou-park/)처럼 거의 어둡게 두고, 얕은 물이 가는 기둥을 되비쳐 높이가 두 배로 보이게 했다. 천장의 빛 그물이 곧은 줄무늬가 아니라 가늘고 또렷한 줄과 그 사이의 옅게 밝은 데로 이루어지는 것은 [물결이 빛을 접는 모양](https://atoptics.co.uk/fz776.htm)을 따랐다. 물이 관의 겉을 타고 층층이 흘러내리는 코일은 [보들로 냉각기](https://beerandbrewing.com/dictionary/nREEqtvPoT)와 증발식 응축기를, 유리로 옆을 막은 물길과 넘침 턱은 [실험용 개수로](https://armfield.co.uk/wp-content/uploads/2020/08/Armfield-Research-Flumes-2020.pdf)를 검색 결과의 요약으로 읽고 가져왔다. 물상자의 갈비와 관이 갈라지는 각은 출처를 찾지 못해 흔히 알려진 모양을 썼다.

함정 통로는 산을 파고 지은 지하 기지와 사격장을 보고 지었다. 문짝의 두께와 잠금쇠, 문 둘을 잇달아 두고 함께 열지 않는 것, 건물을 바위에 바로 놓지 않고 용수철에 얹는 것은 [샤이엔산 기지](https://en.wikipedia.org/wiki/Cheyenne_Mountain_Complex)를 다룬 글들의 검색 요약에서 가져왔다. 벽이 두꺼울수록 틈이 깊어 보이는 것은 [전함의 사령탑](https://jalopnik.com/iowa-class-battleships-had-vault-like-conning-towers-bu-1737002503)을 다룬 글을 읽고 정했다. 셋째 방의 천장 방탄판, 끝의 탄받이, 과녁을 나르는 레일은 [사격장](https://en.wikipedia.org/wiki/Shooting_range)을 설명한 글을 읽고 지었다. 벽을 위에서 아래로 훑는 천장의 틈은 [블레이드 러너 2049의 조명](https://theasc.com/articles/uncanny-valley-blade-runner-2049)을, 과녁 뒤의 눈금은 마이브리지의 연속 사진에 나오는 눈금 벽을 검색 요약으로 보고 떠올렸다. 세 방은 탄약이 가는 차례로 이어진다. 첫 방은 벽 뒤로 탄을 나르고, 둘째 방은 포탑과 탄통을 넣어 두고, 셋째 방에는 쏘고 난 탄피가 쌓인다.

통제 회랑은 감시 시설의 통제실과 금고의 문을 보고 지었다. 통제실은 화면이 잘 보이도록 [방을 어둡게 두고 등을 화면 쪽으로 겨누지 않는다](https://www.barco.com/en/news/news-insights/2020-07-07-5-tips-to-select-control-room-video-wall). 그래서 첫 방의 천장 등은 화면이 모두 꺼진 오른쪽 끝에 하나만 살아 있다. 둥근 문은 두께와 잠금쇠의 자리를 [90톤짜리 강철 원통이 140톤짜리 틀 속에서 돌아 통로를 여닫는 뉴욕의 금고](https://www.minneapolisfed.org/article/1991/the-worlds-goldkeeper)에서 가져왔다. 벽을 비워 두고 큰 덩어리에 센 빛을 던지는 방식은 [Control](https://gamedeveloper.com/design/how-remedy-harnessed-the-ethereal-beauty-of-brutalism-to-shape-i-control-i-)을 따랐다.

화물 리프트는 광산의 수직 갱과 공장의 천장 크레인을 보고 지었다. 층마다 갱으로 난 입구가 있고, 콘크리트 벽을 6 m 안팎씩 이어 부어 가로 이음매가 층층이 남고, 강철 가로대가 승강기의 길을 잡는 것은 [수직 갱](https://en.wikipedia.org/wiki/Mineshaft)에서 가져왔다. 운전실이 다리 보에 붙어 함께 움직이고, 양 끝의 바퀴 상자가 레일 보 위를 구르고, 갈고리 덩이가 여러 가닥의 줄에 걸리는 것은 [천장 크레인의 부분 이름](https://www.konecranes.com/discover/overhead-crane-terminology)에서 확인했다.

불이 꺼진 층은 옛 발전소의 관제실을 보고 지었다. [폴리 발전소의 관제실](https://www.28dayslater.co.uk/threads/fawley-control-room.136038)은 작은 판을 끼워 맞춘 계통 상황판이 벽을 채우고, [켈렌푈드 발전소](https://assets.atlasobscura.com/articles/a-temple-to-the-electrical-dawn-budapest-s-art-deco-power-station)는 멈춘 계기가 벽을 덮는다.
어둠을 다루는 법은 게임 둘에서 가져왔다. [Mark of the Ninja](https://gamedeveloper.com/design/-i-mark-of-the-ninja-i-s-five-stealth-design-rules)는 어둠 속에서 윤곽만 남기므로 밟는 모서리와 상자의 테두리를 방에서 가장 밝게 두었고, [INSIDE](https://gamedeveloper.com/programming/video-how-playdead-rendered-the-unique-visuals-of-i-inside-i-)는 크고 단순한 덩어리 몇 개로 화면을 짜므로 방마다 큰 물건을 하나씩(압력 용기, 상황판, 회랑) 두었다.

### 아직 없는 부품

방을 짓는 데 꼭 필요하지 않아 만들지 않은 것이다. 굴착기, 철구를 매단 크레인, 개찰구와 에스컬레이터, 셔터를 내린 매점, 매단 안내판과 노선도, 덮개를 씌운 차, 먼지막이 천, 자전거와 오토바이, 위성 접시, 강가의 난간이 있다. 필요해지면 `tools/bake/parts/`의 맞는 파일에 더하고, 있는 함수의 이름과 인자는 바꾸지 않는다.

## 인물 그리는 법

요원, 적, 보스는 배경과 다른 붓으로 그린다. 인물 하나가 메시 한 장이고, 자세는 셰이더가 뼈 24개를 움직여 만든다. 그래서 장비가 아무리 많아도 그리기 호출은 인물마다 하나다. 같은 종류는 메시를 한 번만 만들어 돌려쓴다.

| 파일 | 하는 일 |
|---|---|
| `scripts/CharacterArt.gd` | 창구. `build_patrol(부모)`처럼 부르면 부모 밑에 `Visual`이라는 그림이 붙는다. 게임 코드는 이 파일만 부른다. |
| `scripts/gfx/ActorPainter.gd` | 인물용 붓. 도형을 칠하면 둥근 면, 그늘, 테두리가 함께 만들어진다. |
| `scripts/gfx/ActorRig.gd` | 모든 인물의 바탕. 주인의 속도와 상태를 읽고 피격, 정예, 황금, 쓰러짐을 맡는다. |
| `scripts/gfx/HumanRig.gd` | 사람형의 걸음, 조준, 반동, 총구 불꽃. 걸음은 시간이 아니라 움직인 거리로 진행하므로 발이 미끄러지지 않는다. |
| `scripts/gfx/actors/*.gd` | 인물마다 한 파일. 그림(`_paint`)과 자세(`_pose`)를 적는다. |
| `assets/shaders/actor.gdshader` | 뼈 움직임, 가장자리 빛, 피격 번쩍임, 정예 테두리, 황금, 지직거림. |
| `scripts/EnemyIcon.gd` | 지도에 나오는 적 그림. 싸울 때와 같은 몸을 잘라 보여 준다. |

### 새 인물을 더하는 순서

1. `scripts/gfx/actors/`에 파일을 만들고 사람은 `HumanRig`를, 기계는 `ActorRig`를 이어받는다. 사람은 `CallerRig.gd`, 기계는 `JammerRig.gd`가 읽기 쉬운 본보기다.
2. `_init`에서 머리 꼭대기(`head_top`, 정예 표시가 그 위에 뜬다)와 몸 가운데(`middle`)를 정하고, 사람이면 팔다리 길이도 정한다. 단위는 게임 픽셀이고 오른쪽을 보는 모습으로 그린다. 원점은 땅에 서는 인물은 두 발 가운데, 나는 인물은 몸 가운데다.
3. `_paint(p)`에서 뒤에 있는 것부터 그린다. `p.bone`을 정하면 다음 도형부터 그 뼈에 붙고, 좌표도 그 뼈가 기준이 된다.
4. `_pose(dt)`에서 뼈를 놓는다. 사람은 `st`에 골반, 두 발, 총, 고개를 정하고 `solve()`를 부르면 무릎과 팔꿈치가 따라 접힌다. 기계는 `put(뼈, 자리, 각도)`로 직접 놓는다. 숨길 때는 `hide_bone`, 늦게 따라오는 옷자락은 `spring`, 부드러운 변화는 `ease_to`를 쓴다.
5. `CharacterArt`에 `build_이름`을 더한다. 적이면 열쇠 이름을 그 적의 `EnemyBehavior.id`와 똑같이 적는다. 이름이 같아야 조준과 충전 같은 상태를 읽는다.
6. `AgentRig`의 `_to_warm`과 `_warm_next`에 넣는다. 무대가 열린 직후 한 프레임에 한 종류씩 미리 그려 두어서, 싸우는 도중에 화면이 멈칫하지 않는다.
7. 적이면 `EnemyIcon.FRAMES`에 온몸이 담기는 네모와, 작은 아이콘으로 쓸 때 잘라 낼 네모를 적는다.

### 붓

- 재질은 셋이다. `cloth()`는 둥근 천, `plate()`는 각진 판, `lit()`은 스스로 빛나는 면이다. 다음 도형부터 적용된다.
- 모양을 만드는 함수(`smooth` 곡선, `rounded` 모서리만 둥근 판, `box`, `capsule`)의 결과를 `shape(모양, 색)`에 넘긴다. 팔다리는 `limb`, 원은 `disc`, 이음매와 끈은 `stroke`, 눈과 표시등은 `lamp`, 번지는 빛은 `glow`다.
- 겹친 판이 한 덩어리로 뭉쳐 보이면 `sep`을 0.4쯤 줘서 사이에 어두운 선을 넣는다. 뒤쪽 팔다리는 `tone`을 0.74쯤으로 낮춘다.
- 켜졌다 꺼지는 등은 `chan`을 1에서 4 사이로 두고, `_pose`에서 `glow`의 네 값으로 밝기를 정한다.
- 이 크기에서는 무늬보다 실루엣이 먼저 읽힌다. 왜 그 모양인지 한 줄로 설명할 수 있는 것만 붙인다(호출병은 제 등보다 큰 무전기, 방패병은 몸을 가리는 판).

### 주인과의 약속

- 그림은 주인을 읽기만 한다. 속도, 체력, 정예 여부는 `f()`와 `b()`로, 종류별 행동의 상태는 `mf()`와 `mb()`로 읽는다. 이름이 없으면 오류 없이 평소 자세가 되므로, 적의 상태 변수 이름을 바꾸면 이 폴더도 함께 고친다.
- 쏜 순간은 `EnemyBehavior.shots`가 늘었는지로 안다(`just_fired`). 새 적도 쏠 때마다 이 수를 올린다.
- 주인이 그림에 하는 일은 둘뿐이다. `scale.x`의 부호로 좌우를 뒤집고, `modulate`에 1보다 큰 값을 넣어 번쩍이게 한다. 적마다 곱해 두던 1.3배와 1.4배는 그림이 스스로 지운다. 숨을 때 작아져야 하는 요원만 `keep_scale`을 켠다.
- 주인이 `killed`를 알리면 그림만 떨어져 나와 1.5초 동안 쓰러져 있다가 사라진다. 자폭병처럼 남을 몸이 없으면 `_leaves_body()`가 `false`를 돌려준다.
- 정예의 보라 테두리와 갈매기 두 줄, 황금 개체의 빛무리, 거짓 모습의 지직거림은 바탕이 모든 인물에 똑같이 그린다. `Enemy.gd`가 붙이는 예전 덧그림은 네모난 몸에 맞춘 것이라 `_take_over_overlays`가 숨긴다.
- 판정과 전역 난수는 건드리지 않는다. 자리를 순간 이동시켰으면 `reset_physics_interpolation()`을 부른다.

### 걸음

사람은 다리로만 걷지 않는다. 발이 닿을 때마다 온몸의 무게가 그 발로 떨어졌다가 떠오르고, 어깨와 팔은 다리와 엇갈려 돌고, 머리와 등짐은 조금 늦게 따라온다. 2026-12-23 까지는 다리가 앞뒤로 56픽셀을 쓸고 가는 동안 윗몸의 기울기가 3도, 총을 쥔 두 손이 2픽셀밖에 움직이지 않았다. 그래서 "상체는 빳빳하게 서 있고 다리만 움직여 타조 같다"는 말을 들었다. 지금은 `HumanRig`가 걸음의 박자(`phase`)를 온몸에 싣는다. 사람형의 `_pose`는 이 차례로 부른다.

1. `gone(속도, dt)`로 화면에서 실제로 간 거리를 받고, `stir`에 앞쪽 빠르기를 넘겨 걸음의 박자와 출발, 멈춤, 돌아서기를 알아챈다.
2. 서 있는 자세를 적고, `stride_into`로 두 발을, `sway_into(자세, 걸음, 정도)`로 골반과 가슴과 어깨를 움직인다. 팔은 리그가 적는다. `hand_at(어깨 각도, 팔꿈치 각도)`가 손목의 자리를 준다.
3. 상태마다 다른 자세를 섞은 다음 `brace`(출발, 멈춤, 돌아서기), `trail`(늦게 따라오는 고개와 어깨), `plant`(땅에 붙는 발), `solve`, `haul`(늦게 따라오는 등짐)의 차례로 부른다.

걸음의 성격은 `Gait`의 수로 갈린다. 오르내림은 가운데에서 위아래로 움직이는 픽셀이고 각도는 라디안이다. 1픽셀이 3.4cm쯤이다.

| 걸음 | 오르내림 | 기울기 | 가슴의 회전 | 골반의 회전 | 한 바퀴에 가는 거리 | 성격 |
|---|---|---|---|---|---|---|
| 요원의 달리기 | 2.0 | 0.045 | 0.42 | 1.3 | 112 | 총을 한 손에 들고 두 팔을 엇갈려 젓는다. 몸은 23도 숙인다 |
| 정찰병의 순찰과 돌진 | 1.4, 2.6 | 0.040, 0.080 | 0.42, 0.45 | 1.1, 1.6 | 50, 112 | 평소에는 총을 내려 들고 어깨를 흔든다. 요원을 알면 두 손으로 쥔다 |
| 방패병의 전진과 밀치기 | 1.9, 2.4 | 0.055, 0.070 | 0.24, 0.28 | 1.4, 1.6 | 44, 104 | 뒷발로 방패째 밀고, 발이 닿으면 온몸이 내려앉으며 방패가 덜컥인다 |
| 저격수의 자리 옮기기 | 0.8 | 0.050 | 0.36 | 1.4 | 42 | 몸을 낮춰 머리 높이를 그대로 두고 어깨만 번갈아 내민다 |
| 자폭병의 순찰과 추격 | 1.5, 2.0 | 0.055, 0.080 | 0.36, 0.50 | 1.2, 1.4 | 34, 74 | 등짐이 한 박자 늦게 크게 출렁인다 |
| 유탄병 | 1.5 | 0.045 | 0.40 | 1.8 | 40 | 딛는 발 쪽으로 어깨가 처지며 뒤뚱거린다 |
| 호출병의 도주 | 1.9 | 0.060 | 0.42 | 1.4 | 64 | 종종걸음이고, 무전기와 안테나가 늦게 휘청인다 |

- 가장 낮은 때는 걷기와 달리기가 다르다. 걷기는 두 발이 함께 닿을 때(0.05) 낮고 한 발로 설 때(0.30) 높다. 달리기는 한 발로 딛는 한가운데(0.125)에서 낮고 두 발이 뜬 때(0.375) 높다. 바꾸어 적으면 땅을 미는 느낌이 사라진다.
- 달릴 때 발은 몸 앞이 아니라 거의 몸 밑을 딛는다. 2026-12-25 까지는 발이 골반의 13픽셀 앞에서 닿았고, 몸을 23도나 숙여도 "몸은 뒤로 하고 다리만 앞으로 달리는 것 같다"는 말을 들었다. 몸이 뒤로 빠져 보이는 까닭은 허리가 아니라 발의 자리였다. 그래서 골반을 딛는 폭의 가운데보다 앞에 두었다(`HumanRig.FORE`, `fore()`). 발은 골반 조금 앞에서 닿아 훨씬 뒤에서 떨어지고, 뗀 다리는 엉덩이 쪽으로 접혔다가 무릎부터 앞으로 나간다. 자세를 보고 이상하면 기울기부터 만지지 말고, 발이 닿는 프레임에서 발과 골반의 가로 거리를 먼저 잰다.
- 달리다 뛰면 앞무릎을 들고 뒷다리를 뒤에 길게 남긴다. 두 다리가 모두 몸 앞에 오면 의자에 앉은 채 떠 있는 것처럼 보인다.
- 팔은 같은 쪽 다리와 엇갈린다. 총을 든 팔은 달리기에서 0.32, 걷기에서 0.54 에 가장 앞에 있다. 발을 디딜 때마다 아래팔도 조금 내려앉아야(`thud`) 무게가 보인다.
- 두 손으로 총을 쥔 사람은 팔을 젓지 못하는 대신 가슴과 총이 한 덩어리로 돈다. 실제로도 소총을 두 손으로 들고 달리면 몸통이 더 크게 돈다.
- 쏠 때는 걸음도 윗몸도 달라진다. 아래 "쏘는 자세"를 따른다.
- 가슴이 도는 것은 평면에서 돌려서는 나오지 않는다. 몸통을 -28도에서 28도까지 다섯 장으로 굽고(`actors.py`의 `turns(28, 5)`), 셰이더가 `turn`에 가까운 장을 고른다. 요원은 배낭과 가슴의 빛도, 저격수는 망토 자락도 함께 돈다. 부품 파일에는 몸통의 각도를 `#define TURN (0.55 - bend)`처럼 적는다. 이렇게 늘어난 용량은 인물마다 17KB 에서 39KB 이다. 자세를 계산하는 시간은 인물 하나에 0.013ms 쯤 늘었고(개발 PC 에서 일곱 인물의 평균이 0.051ms 에서 0.064ms), 그리기 호출과 겹쳐 칠한 면적은 그대로다.
- 두 자세를 섞거나 빠르기가 바뀌는 동안에는 딛은 발이 바닥을 미끄러진다. `plant`가 딛은 발을 땅에 붙이고, 어긋난 거리는 그 발을 들었을 때 없앤다. 서서 3.6픽셀 넘게 어긋나면 한 발씩 들어 옮긴다.
- 적이 턱을 넘거나 발판에서 떨어질 때는 `soar`가 뜨고 내려앉는 때를 알아채고 `hover`가 몸을 움직인다. 솟을 때는 딛던 다리로 밀어 몸을 앞으로 던지고, 떨어질 때는 윗몸이 펴지며 팔과 등짐이 떠오르고, 내려앉으면 무릎이 접혔다가 선다. 요원은 두 번 뛰고 활강하므로 `AgentRig`가 따로 만든다.
- 크기는 실제보다 절반쯤 키웠다. 실제 달리기에서 허리는 모두 6cm 에서 12cm 를 오르내리고, 가슴은 앞뒤로 20도쯤, 골반은 10도쯤 엇갈려 돌고, 몸은 15도에서 25도 숙인다. 52픽셀짜리 몸에 그대로 옮기면 2~3픽셀이라 눈에 띄지 않는다.

고친 다음에는 걸음 표를 찍어 다리를 가리고 본다(`GAIT_LEGS=0`). 윗몸만 보고 걸음의 어느 순간인지 알 수 있어야 한다. 고른 걸음만 보지 말고 출발, 멈춤, 돌아서기를 시간 순서로 늘어놓은 줄과, 방에서 매 프레임 찍은 영상을 함께 본다. 두 도구는 딛은 발이 밀린 거리도 재어 준다. 1픽셀을 넘으면 안 된다.

```
python tools/hidden_desktop.py --timeout 60 --env GAIT_OUT=<폴더> --env GAIT_JOB=agent,agent_turn,patrol -- --path . --audio-driver Dummy --windowed --resolution 640x360 --fixed-fps 60 --disable-vsync res://tools/gait_sheet.tscn
python tools/hidden_desktop.py --timeout 200 --env FILM_OUT=<폴더> --env FILM_JOB=agent -- --path . --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync res://tools/motion_film.tscn
```

### 쏘는 자세

2026-12-24 까지 요원은 개머리판이 없는 48cm 짜리 총을 배 앞에 들고 몸을 세운 채로 쏘았다. 그래서 "소총이 아니라 권총을 든 것 같고 실제 총 쏘는 자세와 많이 다르다"는 말을 들었다. 실제로는 쏠 일이 없을 때 총구를 내려 들고 제 속도로 움직이다가, 쏠 때만 속도를 줄이고 몸을 낮춰 짧게 걷는다. 쏘는 동안 걸음을 0.7배로 늦추는 게임의 규칙(`Player._FIRE_SLOW_MULT`)이 이미 이와 같으므로 자세를 여기에 맞췄다.

총의 길이는 리그의 픽셀이고 괄호는 사람 키로 친 길이다. 마지막 칸은 쏘는 순간 발에서 잰 높이(게임 픽셀)다.

| 인물 | 총의 길이 | 쏘지 않을 때 | 쏠 때 | 보이는 총구와 탄의 판정 |
|---|---|---|---|---|
| 요원 | 24.6(83cm) | 한 손에 들고 달린다. 서면 두 손으로 쥐고 총구를 내린다 | 무릎을 조금 굽히고 두 발을 앞뒤로 벌린다. 걸으면 한 바퀴에 가는 거리가 112에서 70으로 줄어든다 | 36, 31 |
| 정찰병 | 23(77cm) | 순찰할 때는 내려 든다. 요원을 알아채면 개머리를 어깨에 댄 채 총구를 30도 내리고 고개를 들고 쫓는다 | 멈춰 서서 한쪽 무릎을 땅에 대고 그 발뒤꿈치에 앉는다 | 23.5, 18 |
| 저격수 | 41(139cm) | 낮게 앉아 살핀다 | 몸을 총 쪽으로 더 기울이고 눈을 조준경 뒤에 댄다 | 총이 판정의 축 위에 놓인다 |

- 총을 어깨에 붙이는 일은 `HumanRig.shoulder_gun`이 맡는다. 개머리를 어깨의 오목한 자리(`POCKET`)에 대고, 받치는 손을 총열 덮개로 보내고, 고개를 숙여 눈을 조준경 바로 뒤에 둔다. 몸이 먼저고 총이 따라가므로 몸을 낮추면 총구도 내려간다. 저격수는 총의 자리가 먼저 정해져 있어서 `grip_from_hip`으로 골반의 자리를 거꾸로 구한다.
- 총의 모양을 바꾸면 개머리 끝(`butt`), 눈이 오는 자리(`sight`), 받치는 손(`grip_b`), 총구, 바닥에 닿는 귀퉁이(`gun_ends`)를 함께 고친다.
- 첫 발은 누른 순간 나간다. 그래서 총은 쏜 그 프레임에 이미 어깨에 와 있고, 자세가 갑자기 바뀌는 것은 총구 불꽃이 가린다. 몸은 그 뒤 0.1초쯤 사이에 내려앉는다. 마지막 발을 쏘고 0.5초(`HOLD`)가 지나면 총을 내리고 달리던 자세로 돌아간다.
- 쏘는 동안에는 윗몸이 흔들리지 않는 것이 맞다. 걸음의 충격은 무릎이 받고, 발은 낮게 들어 뒤꿈치에서 발끝으로 굴린다(`stride_between`). 반동은 총과 어깨가 함께 받는다. 총만 밀리면 개머리가 어깨를 뚫고 들어간다.
- 알아챈 적이 처음부터 총을 겨누고 있으면 쏘기 직전에 달라지는 것이 없어 예고가 약해진다. 정찰병은 쫓는 동안 총구를 내리고 있다가 쏘기 직전에 들어 올린다.
- 판정은 그림에 맞춰 옮기지 않는다. 탄의 그림만 보이는 총구(`muzzle_at`)에서 나와, 요원은 75px, 정찰병은 90px 을 나아가는 동안 판정의 선으로 모인다(`Fx.merge`). 총구가 판정에 가까울수록 덜 꺾여 보이므로 몸을 낮추는 것이 먼저다. 그렇다고 지나치게 낮추면 서서 쏘는 사람이 무릎을 꿇은 것처럼 보인다. 요원의 골반은 바닥에서 21px 밑으로 내리지 않는다.
- 적을 겨눠 쏠 때(어두운 방에서 VEIL 이 겨눠 줄 때)는 총알이 어깨의 축(`Player.aim_pivot`)에서 표적까지의 곧은 줄 위로 난다. 수평으로 든 총의 총구에서 기울여 쏘면 보이는 총구와 12픽셀까지 어긋나 총알이 휘어 나가는 것처럼 보인다. 겨눌 적이 있는 동안에는 달리거나 떠 있어도 총을 어깨에 올려 그 적을 따라가게 한다. 쏘는 순간에만 총을 들면 총이 아니라 총알이 겨누는 것으로 읽힌다. 고친 뒤에는 총열과 불꽃과 총알이 한 줄에 놓이는지 쏜 프레임을 크게 찍어 본다.
- 벽에 바짝 붙어 쏘면 총이 벽을 뚫고 나간다. `AgentRig._room_ahead`가 앞의 빈 거리를 재어 총을 어깨 위로 물리고 몸을 뒤로 뺀다.
- 실제와 다른 점도 있다. 걸음은 사람보다 빠르고, 옆에서 읽히도록 두 발을 앞뒤로 더 벌렸고, 보이는 총구는 판정보다 5px 쯤 위에 있다.

개머리와 뺨과 받치는 팔꿈치, 조금 굽힌 무릎, 개머리를 어깨에 댄 채 총구만 내리는 준비 자세는 미 육군 교범 FM 3-22.9 의 4장과 7장에서 확인했다. 쏘는 동안에만 몸을 낮추고 짧게 걷는 것은 SSUSA 의 "How to deliver accurate hits on the move"와 Shooting Illustrated 의 "Shooting on the move"에서 확인했다. 뒤의 두 글은 권총을 다룬다. 그 교범을 갈음한 TC 3-22.9 는 열지 못했다.

자세를 고친 다음에는 위의 두 도구에 이 일들을 준다. 촬영은 쏜 순간마다 보이는 총구의 높이도 적어 준다. 벽 앞의 장면은 앞을 막는 것이 있는 방을 골라 준다.

```
GAIT_JOB=aim_stand,aim_walk,aim_start,aim_end,aim_jump,aim_glide,patrol_alert,patrol_fire,sniper_aim
FILM_JOB=aim,patrol,sniper
FILM_JOB=wall FILM_ROOM=route_holdout:0
```

### 숙인 몸의 머리와 골반

몸을 숙이면 머리와 골반도 함께 기운다. 가슴만 기울이고 머리를 똑바로 세우면 목이 꺾여 보이고, 골반을 세워 두면 허리가 꺾여 보인다. `HumanRig.Stance`에서 머리의 실제 각도는 `lean * 0.25 + head`이고 골반의 각도는 `lean * pel`이다.

- 머리는 윗몸 기울기의 절반쯤 따라간다. 앞을 보는 얼굴이 남으면서 등과 목이 한 줄이 되는 값이다. `nod`로 머리를 등줄기의 연장선 쪽으로 옮긴다.
- 골반은 서 있을 때 0.35, 달리기와 활강에서 0.60, 대시에서 0.85 를 따라간다. 깊이 숙일수록 크게 준다.
- 자세를 고치면 `tools/GaitSheet.gd`로 여덟 프레임을 크게 찍어 뒷발에서 골반, 등, 머리까지 한 줄로 이어지는지 본다. 한 부분만 보고 고치지 않는다.

### 대시

2026-12-25 까지 대시는 몸 뒤에 하늘색 줄기 여섯을 나란히 긋고, 강화한 대시는 몸의 하늘색 실루엣을 세 장 남겼다. 고른 간격의 또렷한 줄기는 만화의 속도선이고, 한 가지 색으로 채운 실루엣은 오려 붙인 종이라서 3D 로 구운 몸 옆에서 혼자 옛날 그림으로 보였다. 지금은 셔터를 길게 열고 찍은 사진을 흉내 낸다. 차례는 박차고, 번지고, 미끄러져 멎는 셋이다.

1. 박차기. `Player._try_dash`가 `Fx.dash_kick`을 불러 바닥의 먼지를 뒤로 낮고 길게 밀어낸다. 떠 있으면 발밑의 공기만 옅게 밀린다.
2. 번짐. `AgentRig`가 `BodySmear`를 켠다. 몸을 작은 화면(96x64)에 한 번 더 그리고, 셰이더(`smear.gdshader`)가 점마다 지나온 길을 따라 서른두 번 읽어 평균을 낸다. 몸을 몇 장 겹쳐 세우는 방법은 아홉 장을 5픽셀 간격으로 놓아도 마디가 보여 지네처럼 된다. 바이저와 가슴 장치와 분사구는 밝아서 두 배 길게 남는다. 번지는 방향은 빠르기에서 나오므로 솟으며 대시하면 비스듬한 비행운이 된다.
3. 지나간 자리. `Fx.dash_trail`이 경계 없는 옅은 김(`K_WIND`)과 발치의 먼지를 남긴다. 강화한 대시는 발목 분사구의 불길이 길을 따라 이글거리다 식고 바닥을 푸르게 비춘다.
4. 자세. 뒷다리를 곧게 뻗고 앞무릎을 접어 낮게 던진 몸이다. 발목은 `_ankle_of`가 발바닥의 각도만큼 옮기므로, 다리를 곧게 펴려면 발바닥이 아니라 발목의 자리가 골반에서 다리 길이만큼 떨어지게 적는다. 가슴만 눕히고 골반을 세워 두면 허리가 부러진 것처럼 보이므로 골반이 윗몸의 기울기를 85퍼센트까지 따라간다(`pel 0.85`).

대시의 무적 동안에는 몸이 깜박이지 않는다. 깜박임은 맞은 뒤의 무적에만 쓴다. 총알을 흘려보냈을 때의 잔상(`leave_ghost`)은 그 자리에 얼었다가 바람에 풀리듯 번지며 사라진다. 카드의 미리보기(`SkillScene`)도 같은 이펙트를 쓰므로 한쪽만 고치지 않는다. 땅에서, 떠서, 왼쪽으로, 선 채로 하는 대시를 한 번에 찍어 본다.

```
FILM_JOB=dash FILM_ZOOM=3                 # 강화한 대시는 FILM_BOOST=3, 총알을 흘려보낸 대시는 FILM_DODGE=1
```

### 출구로 걸어 들어가는 몸

2026-12-25 까지 출구에 닿은 요원은 옆모습 그대로 0.13초 사이에 문 안쪽으로 92px 를 물러났다. 발은 옆으로 달리는데 몸은 뒤로 초속 700px 로 미끄러져서 "빨려들어가는 느낌"이라는 말을 들었다. 등을 보이는 그림이 없어서 생긴 일이므로 빠르기를 늦추는 것으로는 풀리지 않는다. 지금은 문 앞에서 등을 돌리고, 서둘러 걷는 빠르기(초속 3.5m)로 걸어 들어가, 난간의 끝을 돌아 층계를 밟고 오른다.

| 파일 | 하는 일 |
|---|---|
| `scripts/stage/ExitWalk.gd` | 판이 끝난 요원의 몸을 넘겨받는다. 떠 있으면 문 앞에 내려앉히고, 길 위에 몸을 놓고, 문설주에 가리는 만큼 오려 내고, 화면을 어둡게 할 때를 알린다. |
| `scripts/stage/ExitSteps.gd` | 닿은 순간의 자리와 빠르기와 두 발에서 시작해, 디딜 자리와 때를 미리 모두 정한다. |
| `scripts/gfx/actors/AgentAway.gd` | 세 방향의 뼈대를 세고 방의 원근(`Depth`)으로 화면에 옮겨, 등에서 본 부품을 붙인다. |

- 달려왔으면 뛰어 들어간다(초속 212px, 층계 하나에 0.125초). 서 있거나 걷다가 닿았으면 걸어 들어간다(초속 108px, 0.2초). 처음에는 언제나 걷게 했더니 쫓기듯 뛰던 사람이 계단 앞에서 갑자기 느긋해 보인다는 말을 들었다(2027-01-01). `ExitSteps` 의 `CRUISE`, `PACE`, `CLIMB` 에 두 값이 나란히 적혀 있고, 닿은 순간의 빠르기가 그 사이를 정한다.
- 발자국을 먼저 놓고 몸이 그 위를 지나가게 한다. 몸을 먼저 움직이고 발이 따라가게 하면 걸음의 수와 간 거리가 어긋나 다시 미끄러진다. 발자국은 세 방향의 자리로 적혀 있어서, 몸이 뒤로 가며 작아져도 디딘 발은 바닥의 그 점에 남는다. `motion_film`이 "디딘 자리에서 떨어진 발"을 재어 주며 0 이어야 한다.
- 계단과 난간의 치수는 구운 문(`tools/bake/Devices.gd`의 `exit_door`)에서 재었다. 문을 고치면 `ExitSteps`의 `HALF`, `TREAD`, `RAIL`도 함께 고친다. 난간은 방의 그림에 구워져 있어 몸보다 앞에 그릴 수 없다. 그래서 몸이 난간 뒤로 들어서면 셰이더가 막대 넷이 지나는 자리를 비워 구운 난간이 비치게 한다(`fence`).
- 출구의 판정은 문보다 크다(60x200). 발판 위에 선 문은 그 밑에서 뛰어오르다가도 닿는다(`rooftops:0`, `watchtower:0`, `escape_destroy:0`). 그때는 문 앞에 올라설 만큼 솟게 한 다음 걸어 들어간다. `escape_destroy:0`은 두꺼운 발판이 문 안까지 이어져 문과 계단의 밑동 12px 를 덮으므로, 문 앞의 바닥을 재어 안쪽 바닥과 층계의 높이를 거기에 맞춘다(`ExitWalk._floor`).
- 등에서 본 그림은 새로 빚지 않았다. `agent_back_parts`가 화면의 점을 인물의 점으로 돌려놓고 `agent_parts`의 모양 함수를 그대로 부른다. 화면 안쪽으로 30, 60, 90도 돌아선 몸을 한 벌씩 굽고, 걷는 쪽과 눈의 자리로 보이는 각도를 세어 가까운 벌을 고른다. 요원의 옷이나 장비를 고치면 `agent_back`도 다시 굽는다.
- 등 뒤에서 본 다리는 앞뒤로 흔들리는 것이 깊이로 숨어 길이만 달라진다. 그래서 무릎을 이어 굽지 않고 허벅지, 정강이, 발, 위팔, 아래팔을 앞으로 들린 각도마다 따로 굽고, `BakedPainter.pick`으로 그 각도에 가까운 장을 고른다. 허벅지 덮개와 발목 분사구처럼 마디에 붙은 부품은 그 마디와 같은 각도들로 굽는다. 각도가 다르면 덮개가 다리에서 돌아가 붙는다.
- 화면을 어둡게 하는 일은 닿고 0.45초 뒤에 넘겨주고, 첫 층계를 밟을 무렵 어두워지기 시작한다. 뛰어내려 닿았으면 발이 땅에 닿고 0.35초 뒤다. 발소리는 어두워지는 동안에도 작아지며 이어진다. 방에서 나던 다른 소리도 화면과 함께 작아진다(`SfxPlayer.leave_room`). 다음 방이 열리면 `_process` 가 크기를 되돌린다. 판이 끝난 뒤에 나는 소리라서 게임이 함께 쓰는 주사위를 굴리지 않도록 제 이름을 붙였다(`SfxPlayer.BY_PICTURE`의 `exit_step`).
- 계단이 없는 옛 그림(`EOY_TEX=0`)이거나 웹에서 등을 돌린 그림이 아직 오지 않았으면, 옆모습으로 문 앞을 비스듬히 가로질러 문설주 뒤로 사라진다. 옆모습을 깊이 물리면 다시 미끄러져 보이므로 24px 까지만 물러난다.
- 파일은 0.16MB 이다. 1초 남짓 쓰는 그림이라 게임 픽셀 하나에 점 두 개 반으로 굽고, 빛무리를 두르지 않으므로 둘레를 좁게 남기고, 걸려 보아서 나오지 않는 각도는 굽지 않았다.

고친 다음에는 왼쪽에서 달려올 때, 오른쪽에서 돌아올 때, 뛰어내릴 때, 문 앞에 서 있을 때, 문 앞에서 뛸 때, 대시로 닿을 때, 발판 밑에서 뛰어오를 때를 함께 찍는다. 문이 화면의 오른쪽 끝에 있는 방과 가운데에 있는 방은 계단이 보이는 모습이 다르므로 둘 다 본다. 장비를 다 갖춘 몸과 폰 화면도 한 번씩 본다.

```
FILM_JOB=exit,exit_back,exit_drop,exit_near,exit_hop,exit_dash FILM_ROOM=route_subway:0
FILM_JOB=exit FILM_ROOM=route_rooftops:0,tutorial
FILM_JOB=exit_under FILM_ROOM=route_rooftops:0,route_watchtower:0,route_escape_destroy:0
FILM_SKILLS=hp:3,explosive:3,shield:2,glide:2,dash_boost:3,fire_boost:3,multishot:2      # 장비를 다 갖춘 몸
SHOT_TOUCH=1                                                                             # 폰 화면
```

발자국에 몸을 맞추는 방법은 페르시아의 왕자에서 배웠다. 공개된 SDLPoP 의 `src/seqtbl.c`를 보면 문으로 들어가 계단을 오르는 데 그림 열두 장을 따로 쓰고, 장마다 옮기는 거리가 달라서 발을 디딜 때만 몸이 나아간다. 모습이 사라진 뒤에도 발소리가 네 번 더 난다.

### 이펙트를 몸에 붙일 때

몸은 인물 그림이 맡고, 빛과 파열은 `scripts/gfx/Fx.gd`가 맡는다. 같은 것을 양쪽에서 그리지 않는다.
총구 불꽃처럼 몸에 붙어 다녀야 하는 빛은 `FxSprite`를 그림의 자식으로 두고 `seat(노드, 자리, 각도)`로 놓는다. 사람은 `show_flash`를 부르면 된다. 땅에 선 적의 원점은 발밑이므로, 맞은 불꽃이나 표식은 거기서 24쯤 위인 몸 가운데에 둔다.

### 확인

- 요원은 몸의 절반 넘게 밝기 130 이상, 적은 몸의 30퍼센트 넘게 120 이상이어야 어두운 방에서도 읽힌다. 가로 640으로 줄인 그림(폰 크기)에서도 종류가 구별되는지 본다.
- 자세 하나를 크게, 또 실제 크기로 보려면 `tools/ActorSheet.tscn`을 쓴다(`tools/README.md`). `ART_TIME=1`을 함께 주면 인물마다 그리는 데 걸린 시간과 꼭짓점 수가 나온다.
- 움직임은 멈춘 그림으로 판단하지 않는다. `film_*`은 시간 순서로 이어 붙인 띠이고, `fight_*`은 봇이 실제로 싸우는 장면이다. 봇이 움직이는 동안 그리기를 꺼 두고(`RenderingServer.render_loop_enabled`) 찍을 프레임에만 켜므로 한 방에 몇 초면 끝난다.

```
python tools/hidden_desktop.py --timeout 60 --env ACTOR_OUT=<그림.png> --env ACTOR_JOB=caller -- --path . --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync res://tools/ActorSheet.tscn
python tools/map_shots.py run <폴더> --scene ui --only lineup_ground,lineup_elite,film_enemies,film_death,fight_alley,enemy_icons --shards 2
python tools/hidden_desktop.py --timeout 200 --env SCEN_OUT=<폴더> -- --headless --path . --audio-driver Dummy --fixed-fps 60 tools/enemy_scenarios.tscn   # 적의 행동이 그대로인지
```

### 3D 로 구운 인물

요원, 정찰병, 조준병, 경비 로봇과 대형 로봇, 줄을 타고 내려오는 떼, 방패병, 저격수, 자폭병, 유탄병, 호출병은 3D 로 만들어 구운 부품으로 나온다. 환경 변수 `EOY_TEX=0` 을 주고 띄우면 예전 그림이고, 그때의 화면은 바꾸기 전과 점 하나까지 같다. 스위치는 `scripts/gfx/TexLook.gd` 하나다. 뼈와 자세와 주인과의 약속은 위에 적은 그대로다. 겉모습만 바뀌며, 인물 하나가 그리기 호출 하나인 것도 같다.

정예, 황금 개체, 위장한 적, 지도의 작은 그림은 같은 리그를 쓰므로 따로 고칠 것이 없다. 제목과 엔딩의 삽화에 서 있는 요원은 `TitleArt.agent` 가 그리는 뒷모습이라 이 스위치와 관계가 없다. 잔류 탈출 길가의 배웅하는 병사(`DrawnWatcher`)는 같은 정찰병의 판을 `decoy_husk` 셰이더로 보라 한 색으로 물들인 것이다. 틀을 두르지 않고 제 윤곽만 둔다. 라이벌은 사람의 몸이 없고 눈 초상화와 안테나와 코어로만 나온다.

경비 로봇과 대형 로봇은 그림 한 장(`robo`)을 나누어 쓴다. 대형은 머리의 덮개, 어깨판, 가슴판, 정강이판을 덧대고 크게 그린 것이다. 뼈대와 자세는 정찰병(`GuardRig`)의 것이다.
몸의 크기는 `ActorRig.bulk` 이고 그림뿐 아니라 충돌 상자(`GuardRig.box_of`), 그림자, 계단을 딛는 발, 머리 위의 표시가 모두 이 값을 따른다. 로봇처럼 보이게 하는 것은 뻣뻣한 움직임이다.
숨을 쉬지 않고, 상체가 덜 흔들리고, 고개를 조금씩 끊어 돌린다. 쓰러질 때는 렌즈가 깜박이다 꺼지고 불꽃과 연기가 난다. 대형 로봇은 덩치로 이미 세 보이므로 보라색 테두리를 가늘게 두르고 번지는 빛을 줄였다(`ActorRig.stark`).
테두리가 넓게 번지면 그 앞을 지나는 총알이 묻혀 보이지 않는다.

| 파일 | 하는 일 |
|---|---|
| `tools/bake/actors.py` | 부품을 굽고 인물마다 그림 두 장을 만들어 파일 하나로 묶는다. 부품 표(찍을 네모, 굽힌 각도)가 여기 있다. 부품 몇 개만 더할 때는 `--add 부품들` 로 그것만 굽고 있는 그림판의 밑에 붙인다. 바탕색을 다시 압축하므로 원래 그림도 평균 1~2(255 가운데)만큼 달라진다. 여러 번 되풀이하지 않는다. |
| `tools/bake/*_parts.gdshaderinc` | 부품의 모양과 재질을 거리 함수로 적는다. 손과 장화, 천과 쇠의 재질은 `human_parts`에 있어 사람형이 함께 쓴다. |
| `assets/baked/actors/<인물>.room` | 구운 그림. 바탕색과 윤곽이 한 장, 굴곡과 광택과 구석 그늘이 한 장이다. 빛은 없다. |
| `scripts/gfx/RoomPages.gd` | 방에 나올 인물의 그림을 미리 풀어 둔다. 종류와 그림의 이름이 다르면 `SHEET` 에, 배치 자료에 없는 적이 나오는 방은 `ALSO` 에 적는다. |
| `scripts/gfx/BakedPainter.gd` | 부품을 뼈에 붙이는 붓. `ActorPainter`를 이어받아 번지는 빛과 계급장은 예전 방식으로 함께 그린다. |
| `assets/shaders/actor_baked.gdshader` | 방의 빛, 팔다리가 서로 드리우는 그늘, 폭발과 총구의 빛, 번쩍임과 정예와 황금을 맡는다. |
| `tools/bake/room_light.py`, `scripts/gfx/RoomLight.gd` | 방 그림에서 빛의 방향과 색을 80픽셀마다 재어 두고, 인물이 서 있는 자리의 값을 읽는다. |

새 인물을 굽는 순서는 이렇다.

1. `tools/bake/`에 부품 파일을 만든다. 부품마다 `#ifdef 이름` 아래에 `shape`(거리와 재질 번호)와 `paint`(색과 광택)를 적고, 치수는 그 인물의 리그와 같게 한다. 천옷과 배낭은 `caller_parts`, 둥근 보호복은 `grenadier_parts`, 단단한 판은 `shield_parts`가 본보기다. 깊이는 앞뒤로 22픽셀까지만 찍힌다.
2. `actors.py`에 부품 표를 하나 만들고 `ACTORS`에 한 줄을 더한다. 무릎, 발목, 팔꿈치, 손목처럼 접히는 부품은 굽힌 각도마다 한 장씩 굽는다. 셰이더가 가장 가까운 장을 고르고 남은 각도만 비틀기 때문에 관절이 종이 인형처럼 꺾이지 않는다. 두 다리는 같은 그림을 쓴다. 먼 쪽은 셰이더가 깊이를 보고 어둡게 한다. 사람의 몸통은 굽힌 각도 대신 가슴이 돈 각도마다 한 장씩 굽는다(위의 "걸음").
3. `python tools/bake/actors.py 이름 --draft`로 거칠게 구워 보며 고치고, 다 되면 `--draft` 없이 굽는다(20초 남짓). 파일로 묶고 이름표를 다시 적는 것까지 한 번에 한다. `--view 그림.png`는 구운 부품을 크게 늘어놓은 표다. 빈 칸이 없는지 여기서 본다.
4. 리그에 `_sheet`(인물 이름), `_paint_baked`(뒤에 있는 것부터 부품 붙이기), `_dress_baked`(그늘을 드리우는 팔다리와 몸에 달린 등)를 더한다. `CallerRig.gd`가 짧은 본보기다.
5. 브랜치를 합친 뒤에는 `python tools/bake/roomfile.py list` 로 이름표(`RoomList.gd`)를 다시 적는다. 두 브랜치가 저마다 인물을 구웠으면 이 파일은 늘 부딪힌다.

배경이 크게 바뀌면 `python tools/bake/room_light.py`를 다시 돌린다(1분 남짓). 돌리지 않으면 인물이 예전 방의 빛을 받는다. 라우트의 방 61개와 튜토리얼의 훈련장을 함께 잰다. 훈련장의 이름은 `route_training:0`이고, 튜토리얼이 서 있는 동안 `RoomLight.guest`에 그 이름을 적어 둔다.

만들면서 알게 된 것을 적어 둔다.

- 밝기가 바뀌는 불은 굽지 않는다. 구운 빛은 세기가 그림에 적혀 있어 `chan` 을 따르지 못한다. 유탄의 띠나 무전기의 창처럼 예고로 쓰는 불은 구운 부품 위에 `lit` 도형과 `glow` 로 얹는다. 둘레의 몸까지 물들이려면 `worn_p` 와 `worn_c` 에 등의 자리와 색을 매 프레임 넣는다.
- 손에 쥔 물건은 남는 뼈(X0에서 X3) 하나를 물건의 자리에 두고, 감아 쥔 손가락을 그 뼈에 붙인다. 손뼈에 붙이면 던지는 자세에서 손가락이 물건과 떨어진다. 감아 쥔 손가락, 물건, 엄지의 차례로 그린다.
- 버클과 손잡이처럼 작은 쇠붙이는 `metal` 대신 `hard`에 광택 0.44에서 0.48로 칠한다. `metal`로 칠하면 방이 비쳐 크롬처럼 얼룩진다.
- 주름은 좁은 마루로 만든다(`caller_parts`의 `crease`와 `crumple`). 넓은 물결로 만들면 천이 고무처럼 보인다.
- 난이도와 스킨에 따라 바뀌는 요원의 옷은 새로 굽지 않고 셰이더가 물들인다(`AgentRig.CLOTHES`, `actor_baked.gdshader`의 `dye_*`). `dye_gold`는 조끼와 보호대를 황금색 적과 같은 금으로 바꾸고, `dye_rim`은 천의 밝기와 상관없이 윤곽의 빛을 더한다.
  검은 천은 빛을 거의 되비치지 않아 어두운 방에서 윤곽이 배경에 묻힌다. 그래서 `dye_rim`을 함께 준다. 색을 바꾸면 밝기가 다른 방 여러 곳에서 윤곽이 배경과 얼마나 다른지 잰다. 방 아홉 곳에서 잰 값으로 흰 옷과 금색 스킨은 3%, 지금의 검은 옷은 8%가 묻힌다. 고치기 전의 검은 옷은 17%였다(2027-01-02).
- 옷 색은 인물 표가 아니라 방에서 정한다. 표의 빛은 희고 밝은데 방의 빛은 따뜻하고 어두워서, 방에 세우면 색상이 5도쯤 노란 쪽으로 밀리고 채도가 옅어진다.

크게 본 표가 마음에 들어도 2560x1440 화면에서 오린 그림과 폭발 옆에 선 그림을 함께 본다. 밝기 기준은 예전 그림과 같다. 다만 인물 표가 아니라 게임 안의 실제 크기에서 재고, 가운데 값만 보지 말고 가장 어두운 4분의 1과 다리를 따로 잰다. 구운 인물은 그늘이 깊어 가운데 값이 예전과 같아도 다리가 배경에 묻히기 쉽다. 채도 0.55 넘는 점이 몸에서 차지하는 몫도 예전 그림과 견준다. 종류는 이 색으로 갈린다. 정전된 방처럼 화면이 통째로 어두운 곳에서도, 다른 종류와 섞어 세워서도 한 번 찍어 본다.

몸이 어두우면 옷 색이나 노출을 올리지 말고 `RoomLight.gd`의 채움빛(`BASE_FILL`)부터 올린다. 팔다리에 가려 주된 빛이 닿지 않는 곳까지 스며드는 약한 빛이다. 주된 빛과 같은 쪽에서 비스듬히 들어야 한다. 맞은편이나 정면에서 비추면 밝기는 올라도 주름의 그늘이 지워져 옷이 납작해진다. 붉은 옷처럼 색이 진한 천과 어두운 방에는 셰이더와 `follow`가 채움빛을 알아서 더 준다. 다리만 묻히는 인물은 바지의 바탕색을 밝힌다.

파일은 인물 하나에 0.17MB에서 0.26MB이고, 장비가 많은 요원은 0.44MB이다. 일곱을 더해 1.66MB이다. 출구로 걸어 들어갈 때만 쓰는 등을 돌린 요원(`agent_back`)이 따로 0.16MB이다. 처음에는 하나에 0.68MB였다. 적은 게임 픽셀 하나에 점 세 개로 굽고(요원은 넷), 바탕색은 손실 압축으로, 굴곡과 광택은 값을 굵게 끊은 무손실 압축으로 담고, 두 다리가 한 그림을 쓰게 해서 줄였다. 장화와 장갑을 인물끼리 함께 쓰는 방법도 재어 보았다. 19%밖에 줄지 않는데 하나를 고칠 때마다 모든 인물의 그림이 바뀌어 하지 않았다.

### 3D 로 구운 기계

훈련용 표적, 드론, 방해 장치, 방에 달린 포탑과 탐조등과 레일 스캐너와 감지선, SENTINEL, 라이벌의 안테나와 소켓과 포탄 포탑, 방어 핵, 뒤쫓아 무너지는 잔해도 같은 스위치를 켜면 구운 부품으로 나온다. 그림의 뜻과 셰이더와 파일로 묶는 방식은 인물과 같으므로 다른 점만 적는다.

| 파일 | 하는 일 |
|---|---|
| `tools/bake/machines.py` | 기계마다 촘촘함과 부품 표를 적어 둔 곳이다. 인물의 도구에 이 표를 끼워 굽고 자리표를 `scripts/gfx/BakedMachines.gd` 에 적는다. 쓰는 법은 `actors.py` 와 같다. |
| `tools/bake/machines/<기계>.gdshaderinc` | 부품의 모양과 색을 적는다. 칠한 강판, 주물, 고무, 유리, 볼트, 용접 자국은 `tools/bake/machine_parts.gdshaderinc` 에 있어 함께 쓴다. |
| `scripts/gfx/MachinePainter.gd` | 부품을 뼈에 붙이는 붓. `put` 에 자리와 각도를 따로 줄 수 있다. |
| `scripts/gfx/MachineRig.gd` | 적과 보스처럼 자세가 있는 기계의 바탕이다. `DroneRig.gd`가 짧은 본보기다. |
| `scripts/gfx/BakedProp.gd` | 포탑이나 탐조등처럼 리그가 없는 물건에 쓴다. 부품을 한 번 붙여 메시 한 장으로 만들고, 움직이는 마디만 `pose`로 옮긴다. `BulletTrap.gd`가 본보기다. |

- 앞에서 바라보고 윗면만 조금 드러낸다(`above`). 옆면이 보이게 그리면 화면이 옆으로 흐를 때 어긋나 보인다. 빙 도는 부품과 네 방향으로 달리는 부품에는 윗면도 넣지 않는다.
- 몸집이 요원의 두 배를 넘는 기계는 반으로 줄여 굽는다. 부품 파일 맨 위에 `const float UNIT = 2.0;` 을 적고, `shape`와 `paint` 대신 `form`과 `coat`를 쓰고, 맨 끝에 `machine_half.gdshaderinc`를 끼운다. 치수는 그대로 게임 픽셀로 적는다.
- 밝기가 바뀌는 등은 붓의 `chan`을 1에서 4 사이로 두고 붙인다. 부품에서 스스로 빛나는 자리가 그 채널을 따라 꺼지고 달아오른다. 채널의 세기는 리그에서는 `glow`, `BakedProp`에서는 셰이더의 `chan`으로 준다. 예고로 쓰는 불을 부품 위에 따로 얹지 않아도 되는 것이 인물과 다르다.
- 켜진 등은 게임이 3.4배로 밝힌 다음 밝은 쪽을 누른다. 보이길 바라는 색을 그대로 칠하면 희거나 노랗게 날아간다. `python tools/bake/machines.py --lamp 1,0.4,0.2`가 그 색으로 보이게 할 바탕색을 알려 준다.
- 큰 물건이 인물의 빛을 그대로 받으면 방에서 오려 붙인 것처럼 떠 보인다. `BakedProp.dim`으로 빛을 줄인다. 요원이 앞에 서는 방어 핵과 잔해는 0.44와 0.50까지 낮췄다.
- 제 몸에서 방전과 불꽃이 나는 기계는 셰이더의 `calm`을 0.15에서 0.5로 둔다. 1이면 가까운 폭발에 눈이 부신 것으로 쳐서 몸이 어둠에 잠긴다.
- 광택이 0.6을 넘는 쇠는 어두운 방에서 시커멓다. 넓은 판은 칠한 강판으로 하고 맨 쇠는 볼트와 축에만 쓴다.
- 무엇에 붙어 있는지 보여 준다. 벽이 없는 방 가장자리의 포탑과 등에는 다리나 까치발을 단다. 방마다 바닥과 벽까지의 거리를 재어 고른다(`BulletTrap.gd`).
- 새 기계는 방마다 미리 받을 목록에 넣는다. 방 자료의 열쇠로 놓는 것은 `RoomPages.GEAR`에, 코드가 놓는 것은 `ALSO`에 적는다. `python tools/qa.py --only boot,bosses`가 빠진 것을 찾아낸다.

파일은 열을 더해 1.96MB이다. 드론이 0.03MB로 가장 작고 SENTINEL이 0.36MB, 예전의 라이벌 눈알이 0.41MB이다. 눈알은 이제 쓰지 않는다. 대화 창의 얼굴과 최종 보스의 큰 두건은 0.15MB짜리 `assets/title/shroud.room` 하나를 나눠 쓰고, 보스의 나머지는 `bare` 와 `gear` 가 맡는다. 기계는 굴곡을 굵게 끊지 않고 그대로 담는다. 넓은 철판은 아주 천천히 휘어 있어서, 끊으면 빛이 갈리는 자리에 네모난 얼룩이 생긴다. 겉이 거친 잔해만 인물처럼 끊는다(`ROUGH`).

### 막 3의 보스

SENTINEL의 몸은 두 팔에 망치를 단 무쇠 덩어리다. 사용자가 예전의 둥근 기계를 보고 "허접하게 생겨서 위압감이 전혀 느껴지지 않는다"고 해서 2026년 12월 25일에 다시 그렸다.
모양은 `tools/bake/Hulk.gd` 한 곳에서 짓는다. 이야기 그림(`story.py` 의 `sentinel`)과 게임 속 조각(`Devices.gd` 의 `hulk_*` 열셋, 판은 `devices/sentinel`)이 같은 코드를 쓴다.

움직임은 `scripts/gfx/actors/HulkRig.gd` 가 맡는다. 주인(`BossSentinel`)의 상태를 읽어 자세 이름 하나를 고르고(`_stance`), `POSE` 의 각도로 `PACE` 의 빠르기만큼 옮겨 간다.
떠 있을 때는 두 팔을 늘어뜨리고, 돌진하기 전에는 뒤로 당겼다가 망치를 가슴 앞에 접고 들이받는다. 내리찍기 전에는 두 팔을 머리 위로 들고, 바닥에 닿으면 망치와 치마가 함께 땅에 박힌다. `_reach` 가 바닥까지의 거리를 재어 망치가 땅속으로 들어가지 않게 팔꿈치를 접는다.
단계가 바뀌면 `armor(n)` 이 어깨판, 옆판, 투구의 챙, 앞가슴을 차례로 떼어 내고 떨어진 판은 바닥에 구른다. 눈과 화로의 색은 붉은색에서 주황으로 달아오른다.

VEIL의 윤곽은 조각마다 두르지 않고 겹친 몸 전체의 바깥에만 두른다. `device_baked.gdshader` 의 종류 6(`BakedDevice.Kind.LINE`)이 조각들의 뒤에 부풀린 모양을 먼저 깔아서 만든다.
어두운 방에서도 덩어리가 읽히도록 뒤 위에서 드는 빛(`back_light`)을 늘 건다. 제 몸에서 불꽃이 나는 보스라 폭발의 빛을 받는 값(`glare`)은 0.18까지 낮췄다.

자세를 고치면 `ACTOR_JOB=hulk` 와 `hulk_more` 로 `tools/ActorSheet.tscn` 을 돌려 열두 자세를 한 장에 보고, `film_sentinel` 과 `fight_sentinel` 로 방 속의 모습을 본다.

### 버려진 옛 VEIL

대화와 브리핑과 지도에서 옛 VEIL 이 말할 때의 얼굴이다. 뜻은 [`veil_direction.md`](veil_direction.md) 6절에 있고, 여기에는 만드는 법만 적는다.

2027년 1월 1일까지는 이 얼굴을 따로 구웠다(`hood.py`). 보스를 새로 지은 다음에도 얼굴은 예전 것이어서 둘이 다른 인물로 보였고, 얼굴 구멍에 두른 굵은 단이 눈꺼풀처럼 보여 머리가 통째로 눈알로 읽혔다.
지금은 최종 보스의 큰 두건과 같은 메시와 그림과 셰이더(`big_hood.gdshader`)를 쓴다. 형태는 `scripts/gfx/Shroud.gd` 에 있다. 첫 화면부터 읽히는 얼굴이 보스전의 스크립트까지 끌고 오지 않도록 형태만 떼어 둔 파일이다.
얼굴은 `scripts/ui/OldVeilFace.gd` 가 그린다. 보스와 다르게 그리는 것은 셋이다.

- 천장에 매단 케이블을 그리지 않고 정수리를 둥글게 오므린다(셰이더의 `shut`). 처음에는 케이블까지 그대로 옮겼는데, 보스를 아직 못 본 사람은 그것이 무엇인지 알 수 없어서 흉하게만 보였다.
- 꺼진 눈을 타는 눈의 절반 밝기로 둔다. 둘이 나란히 보여야 눈알이 아니라 얼굴로 읽힌다. 보스의 꺼진 눈도 같은 이유로 0.26까지 밝혔다(`BigHood.DEAD`).
- 모습을 드러내기 전("?")에는 두 눈을 끄고 천을 어두운 보라로 누른 다음, 뒤에서 오는 빛(`ring`)으로 윤곽만 그린다.

이름 옆에 붙는 작은 얼굴은 `ui.py` 의 `prior` 가 같은 메시에서 옆선을 읽어 따로 그린다. 두건의 모양을 바꾸면 `python tools/bake/ui.py --only prior` 도 다시 돌린다.
그림은 방의 그림이 아직 오지 않았을 때도 있어야 해서 게임의 처음 파일에 들어간다(`assets/title/shroud.room`). 메시를 만드는 일은 타이틀이 떠 있는 동안 한 걸음씩 한다(`StageLoader` 가 `Shroud.ahead` 를 부른다).

머리는 납작한 그림이 아니라 겉면의 삼각형이고, 셰이더의 꼭짓점이 천과 속의 어둠과 두 눈을 한꺼번에 돌린다. 각도마다 그림을 갈아 끼우지 않으므로 넘어가는 순간이 없다. 어느 쪽을 보는지는 고개가 알려 주고, 눈은 고개보다 한 걸음 먼저 조금 움직일 뿐이다.

겉면의 빛은 화면이 아니라 겉면을 펼친 판 위에서 굽는다. `SkinTracer.gd` 가 판의 화소마다 그 자리의 겉면에서 보는 쪽으로 광선을 쏜다. 고개를 왼쪽으로 40도, 정면, 오른쪽으로 40도 돌린 셋을 굽고 게임이 지금의 각에 맞추어 섞는다. 그래서 고개를 돌려도 빛은 방에 그대로 있고, 그늘이 천을 따라 옮겨 간다.

두건은 그리는 차례가 정해져 있다. 먼 쪽 천의 속, 속의 어둠, 두 눈, 얼굴을 두른 천, 겉을 한 겹 받치는 밑천, 겉의 천이다(`Shroud.gd` 의 `Pile`). 밑천이 없으면 겹친 주름 사이로 뒤의 방이 비친다.

2D 화면에는 삼각형의 톱니를 지워 주는 기능이 없다. 그래서 꼭짓점마다 양옆에 붙은 두 면이 보는 쪽을 함께 담고, 하나는 앞을 하나는 뒤를 보는 꼭짓점을 윤곽으로 삼아 한 화소에 걸쳐 스러뜨린다. 정수리를 오므릴 때도 그 두 면의 방향을 함께 옮겨야(`crowned`) 윤곽이 매끈하다. 화면에 그리는 셰이더가 받는 칸은 `CUSTOM0` 과 `CUSTOM1` 둘뿐이라, 방향은 하나를 수 하나에 접어 넣는다(`Pile._fold` 와 셰이더의 `unfold`).

고친 뒤에는 `python tools/map_shots.py run <폴더> --scene ui --shards 1 --only turn_faces,film_faces,talk_rival` 로 두 VEIL 의 얼굴을 나란히 돌려 본다. 고개를 볼 때는 한 장씩 보지 말고 이어서 넘겨 본다. 정지한 그림에서는 두건과 눈이 따로 도는 것이 드러나지 않는다.

### 최종 보스의 두건과 정비 팔과 배선 고리

최종 보스전(14-1)의 보스는 그림 넷이 함께 그린다. 큰 두건은 `BigHood`, 그것이 흘러내린 뒤에 남는 작은 두건은 `BareHood`, 천장의 두 팔은 `CraneArm`, 머리 뒤의 고리는 `RingArt`다(모두 `scripts/gfx/actors/`). 넷은 `scripts/final/`의 규칙이 정한 자리와 깊이와 하는 일을 읽기만 하고 판정에는 손대지 않는다. 구운 묶음이 아직 오지 않았으면 규칙 쪽이 네모와 동그라미로 그린다. 생김새의 뜻은 [`final_boss.md`](final_boss.md)에 있고, 여기에는 만드는 법만 적는다.

#### 두건 둘

두건의 겉은 한 장이 아니라 여러 폭이다. `tools/bake/shroud.py`가 폭마다 겉면을 따로 펼쳐 굽고, `big_hood.gdshader`의 꼭짓점이 폭을 저마다 매달린 자리에서 돌리고 밀어낸다. 둘째 장에서 솔기가 터져 벌어지는 것도 셋째 장의 앞에서 흘러내리는 것도 이 셈이므로 찢어진 모습을 따로 굽지 않는다. 다른 폭에 덮여 있던 자리에는 빛이 닿은 적이 없어서, 폭 하나만 놓고 구운 빛(`solo`)을 벌어진 만큼 섞는다. 이것이 없으면 벌어진 틈의 천이 새카맣다.

작은 두건은 모양을 새로 짓지 않고 화면 귀퉁이의 VEIL(`ui/VeilFace.gd`)이 쓰는 겉면 함수를 그대로 부른다. 같은 설계로 만든 앞의 것이라는 이야기가 모양에서 보여야 하기 때문이다. 큰 두건의 두 눈도 그 얼굴의 비례와 간격을 따른다.

```
python tools/bake/shroud.py form                     # 형태만 짓는다
python tools/bake/shroud.py skin --res 1 --spp 1     # 겉면을 굽는다. 자리를 잡을 때는 --res 0.5 --spp 0.3 으로 거칠게 굽는다
python tools/bake/shroud.py pack                     # assets/title/shroud.room 으로 묶는다. 작은 두건은 assets/baked/actors/bare.room 이다
python tools/bake/shroud.py --suit bare form         # 작은 두건은 세 명령의 앞에 모두 --suit bare 를 붙인다
```

얼굴 자리는 가장 여러 번 고친 곳이다. 열린 자리는 머리 너비의 6할, 높이의 절반보다 넓게 둔다. 좁으면 속의 어둠이 홍채로 읽혀 머리 전체가 커다란 눈알 하나가 된다. 둘레에 고른 빛의 띠도 두르지 않는다. 가운데보다 가장자리가 고르게 밝으면 파인 자리가 아니라 볼록한 유리공으로 보인다. 그래서 눈빛은 도드라진 주름과 솔기에만 끊어져 걸리게 한다. 셰이더가 구운 빛을 그것을 흐린 것과 견주어 둘레보다 밝은 화소만 고른다(`crest`). 속의 어둠은 두건이 가장 벌어진 때를 기준으로 넉넉하게 짓고 가장자리를 흐린다.

무대 뒤에 떠 있을 때는 천과 케이블의 색에 `BigHood.BEHIND`를 곱해 앞에 있을 때의 6할쯤으로 어둡게 한다. 눈의 빛에는 곱하지 않는다. 총알이 앞을 지나가는 때와 몸에 맞는 때가 밝기로 갈려야 하기 때문이다. 앞으로 떨어지면 깊이를 따라 제 밝기로 돌아온다.

작은 두건의 그림에는 다른 그림이 맞닿는다. 매달린 케이블은 정수리의 소켓에 꽂히고, 가짜 클리어 화면의 두 줄은 두 눈으로 옮겨 간다. 판정이 쓰는 자리는 물리 걸음마다 바뀌고 두건은 화면을 그릴 때마다 돌므로, 맞닿는 그림은 판정의 자리가 아니라 지금 그려진 자리(`BareHood.tip`)를 묻는다.

#### 정비 팔

본받은 실물은 원자력 시설의 차폐실에서 쓰는 천장 매니퓰레이터다. 제작사의 글([PaR Systems](https://www.par.com/?p=7874))과 특허 둘([US5762467A](https://patents.google.com/patent/US5762467A/en), [US4527934A](https://patents.google.com/patent/US4527934A/en))을 읽고, 레일을 타는 바퀴 달린 대차, 서로 속으로 들어가는 네모난 기둥, 기둥의 겉에 마디마다 물린 전선관, 큰 축통으로 이은 관절, 두꺼운 집게를 가져왔다.

규칙이 정하는 것은 집게와 대차의 자리다(`FinalHand`). 집게가 갈 곳이 정해지면 대차가 레일을 먼저 미끄러지고, 집게는 팔이 닿는 거리까지 뒤처졌다가 그 밑에서 끌려간다. 둘 다 빠르기와, 빠르기가 붙고 줄어드는 정도에 한계가 있다. 이 뒤처짐과 멈출 때 한 번 출렁이는 용수철이 팔을 무거운 기계로 보이게 한다. 멀리서 오는 팔은 제자리에 닿은 다음에 예고를 시작하므로, 옮겨 오는 길이 길어도 요원이 피할 시간은 줄지 않는다.

그림은 그 두 자리 사이를 잇기만 한다(`CraneArm._place`). 기둥은 손목이 닿을 만큼 늘었다 줄고, 어깨는 언제나 기둥의 끝에 있고, 팔꿈치는 두 마디의 길이로 셈한다. 닿지 않는 자리를 받았을 때 어깨를 기둥에서 떼어 메우면 팔이 허공에 뜬다. 그럴 일이 없게 대차를 끌어오는 것은 `FinalHand` 의 몫이고, `tools/FinalPlay.gd` 가 매 틱 이음매를 재어 2px 를 넘으면 실패를 적는다. 마디는 언제나 앞면이 보이게 돌린다. 옆면이 드러나면 배관도 관절도 보이지 않아 널빤지로 보인다. 레일이 하나라 왼팔의 대차는 앞쪽 날개에, 오른팔의 대차는 뒤쪽 날개에 매달았다. 그래서 두 팔이 서로 지나칠 수 있다. 오른팔은 언제나 왼팔보다 뒤에 그리고, 깊이에 따라 밝기를 절반까지 낮추어(`SHADE`) 어느 쪽이 앞인지 색으로도 보이게 한다. 두 팔의 층과 밝기가 같으면 지나치는 순간 서로 뚫고 지나가는 것으로 보인다. 요원의 줄로 나오는 것은 집게뿐이다. 팔뚝은 발판의 뒤에서 넘어오므로 발판보다 뒤의 층에 둔다.

마디는 앞면 그림 한 장의 윤곽을 앞뒤로 늘여 두께를 준 메시다. 매 프레임 셰이더에 돌아간 정도와 깊이(`pose`)만 넘기므로 메시를 다시 짓지 않는다. 위팔과 아래팔과 갈고리의 옆면은 위 끝에서 아래 끝까지 펼쳐 한 장씩 따로 찍는다(`Crane.gd` 의 `skin`). 가로가 마디를 따라가고 위가 앞 모서리인 그림이고, 게임이 이것을 윤곽을 따라 양쪽에 두른다(`CraneArm._around`). 몸을 감은 케이블과 띠쇠와 빛이 새는 틈은 앞면과 옆면에서 같은 자리를 지나야 돌아가 보이므로, 앞면의 숫자를 고치면 펼친 그림의 숫자도 함께 고친다. 처음에는 무늬 한 토막을 옆면에 되풀이해 둘렀는데, 밝고 어두운 줄만 보여서 팔이 누우면 골판지 상자 같았다. 이음쇠와 엄지처럼 얇은 것만 지금도 민무늬 띠(`arm_wall_dark`)를 두른다.

윤곽은 그림이 아니라 `Crane.gd` 가 놓은 상자와 통의 숫자로 셈한다. 조각의 모양을 바꾸었으면 `tools/bake/crane.py` 의 같은 숫자를 고치고 `python tools/bake/crane.py` 로 `CraneShapes.gd` 를 다시 적는다. 셈한 윤곽이 구운 그림 밖으로 2% 넘게 나가면 도구가 실패를 적는다. 그림의 알파에서 윤곽을 땄을 때는 감긴 케이블의 볼록한 데까지 뒤로 늘어나서 널빤지를 층층이 쌓은 것처럼 보였다.

팔의 가장자리는 화면이 작을수록 계단이 보인다. 웹에 나가는 호환 렌더러에는 2D 메시의 가장자리를 다듬는 기능이 없고, 조각 둘레의 빈 1px 로 흐린 가장자리는 비스듬히 누운 면에서 그만큼 좁아지기 때문이다. 1280x720 에서 가장 거칠고, 1920x1080 에서는 계단 하나가 그 3분의 2 크기로 줄어든다.

옛 VEIL 이 빼앗아 쓰는 남의 몸이라는 것은 검은 케이블과 이음매에서 새는 빛으로만 말한다. 빛은 흰빛으로 찍고 게임이 `live`로 물들인다. 팔이 부러지면 그 빛만 꺼지고 낡은 기계가 남는다. 둘째 장의 끝에 레일에서 떨어질 때는 기둥의 꼭대기와 어깨와 팔꿈치와 손목을 길이가 정해진 막대로 이어, 집게가 먼저 닿고 팔이 접히며 쌓이게 한다(`_collapse`).

#### 배선 고리

고리는 한 장이고, 소켓의 등과 바닥에 부딪혀 갈라진 토막 둘을 따로 찍는다. 나머지 토막 둘은 게임이 좌우로 뒤집어 쓴다. 소켓의 각은 규칙(`FinalRing.TURN`)과 그림(`tools/bake/Ring.gd`의 `TURNS`) 두 곳에 적혀 있으므로 함께 고친다. 고리를 감은 케이블 밑에서 새는 빛은 빛나는 줄로 그리지 않는다. 가는 줄은 조각을 줄여 그릴 때 점선으로 깨진다. `ball_light`를 케이블 밑에 숨겨 곁의 쇠가 물들게 한다.

#### 자세를 하나씩 보는 법

`python tools/final_pose.py <일감.json> <폴더> --sheet <묶음.jpg>`는 싸움의 지휘를 멈추고 일감에 적힌 자세만 세워 찍는다. 싸움에서 드물게 나오는 자세도 바로 볼 수 있다. 일감의 모양은 `tools/FinalPose.gd`의 첫머리에 있다. 폰의 화면은 일감에 `"touch": true`를 적고 `--size 1600x740`을 주어 본다.

일감의 한 줄에 `"meter": true`를 더하면 그 자리에서 그리는 값을 적어 준다. 보스를 켠 줄과 끈 줄을 견준 값은, 1280x720 에서 큰 두건이 그리기 호출 3번에 삼각형 2만 7천 개, 두 팔이 호출 29번에 삼각형 1천 9백 개, 고리가 호출 2번이다. 자세를 셈하는 데는 개발용 컴퓨터에서 한 장면에 모두 0.1ms 쯤 든다.

장의 첫머리에는 규칙 쪽의 차례가 아직 돌고 있다. 셋째 장에서 자세를 곧바로 부르면 그 차례가 자세를 덮어쓰므로, 420 걸음을 기다린 다음에 부른다. 한 장면에서 다음 장면으로 넘어가는 순간은 멈춘 그림으로는 드러나지 않으니 넘어가는 앞뒤를 한 걸음씩 이어서 찍는다.

## 체력 하트

하트는 굽지 않고 `scripts/ui/HeartRow.gd`가 그린다. 빈 칸, 잠긴 칸, 회복 조각(`HealShardPips.gd`), 스킬 그림의 하트까지 모두 `HeartRow.outline`의 각진 윤곽 하나를 쓴다.
전설 요원의 강철 하트는 마음에 들지만 나머지는 예쁘다는 느낌이 들지 않는다는 말을 듣고, 나머지도 강철 하트의 모양에 맞췄다(2027-01-02).
면마다 밝기를 달리해 깎은 물건처럼 보이게 한다. 보통은 속에서 빛이 나는 유리이고, 견습 요원은 초록 유리, 전설 요원은 강철이다. 마지막 한 칸이 남으면 붉어진다.

## 게임을 받는 동안 보이는 화면

웹에서는 게임을 다 받을 때까지 화면 가운데를 가로지르는 복도를 요원이 달린다. 요원이 서 있는 자리가 받은 만큼이고, 요원이 기둥을 지날 때마다 그 칸의 등이 켜진다.
전에는 벽의 눈이 마우스를 따라 움직였는데 사용자가 별로라고 했고(2026-12-31), 얼마나 받았는지가 눈에 보이기를 바랐다.
그다음에는 제목이 적힌 벽 밑에 복도를 깔았는데, 그 자리가 뜻밖이라는 말을 듣고 제목을 빼고 복도만 크게 남겼다(2027-01-01).
숫자는 요원의 발밑에서 함께 움직이게 했다가, "진행도 숫자는 요원을 따라갈 게 아니라 밑에 고정해두든지"라는 말을 듣고 복도 밑의 가운데에 세웠다(2027-01-01). 읽어야 하는 글자는 움직이지 않는다.

- 코드는 `assets/web/load.js` 하나다. 엔진이 켜지는 몇 초 동안 자바스크립트가 멈추므로, 움직이는 것은 모두 CSS 의 `transform` 으로만 움직인다.
- 켜진 복도와 꺼진 복도는 같은 그림의 위아래 줄이고 같은 빠르기로 흐른다(`load-hall` 하나). 빠르기가 다르면 두 줄이 어긋난다. `BAY` 는 요원의 발을 맞추는 데만 쓴다.
- 복도(`hall.webp`)는 요원에 붙어서 뒤로 흐른다. 달리는 빠르기의 6할로 지나간다(`WALL`). 번진 그림이라 발이 바닥에서 미끄러지는 것은 보이지 않는다.
  받는 속도가 빨라도 요원은 달리는 빠르기보다 빨리 나가지 않는다. 그때는 화면의 바닥이 멈춰 있고 요원만 달려 나간다.
- 복도는 `tools/bake/LoadScene.gd` 를 `python tools/bake/load.py hall` 로 굽는다. 640px 마다 되풀이되고, 위쪽 줄은 등이 켜진 복도, 아래쪽 줄은 꺼진 복도다.
  옆으로 이어 붙일 그림이라 한 점에서 본 원근을 쓰지 않는다(`"level": True`). 콘크리트에 칸 너비를 적을 때는 높이도 적는다. 높이가 0이면 벽이 새카맣게 나온다.
- 흐르는 복도는 또렷하게 담지 않고, 카메라로 흘려 찍은 사진처럼 가로로 번지게 담는다(`load.py`의 `SHUTTER`와 `smear()`). 또렷한 그림을 1920px 화면에서 흘렸더니 한 장마다 17px 씩 건너뛰어 등과 기둥이 깜빡이는 것처럼 보였다.
  "애니메이션이 너무 프레임이 떨어져서 눈 아파"라는 말을 듣고 번지게 하고 흐르는 빠르기도 늦췄다(2027-01-02).
- 받은 것이 88%를 넘으면 복도를 거두고 가로로 흐르는 빛(`rush.webp`)만 남긴다. 그때부터는 엔진이 켜지느라 1초에 두 장에서 마흔다섯 장만 그려지고, 길게는 0.5초 넘게 멈춘다(창 없는 크롬, 1920x1080, 네 번 잰 값).
  가로로만 이어진 빛은 몇 장을 건너뛰어도 티가 나지 않는다.
- 받다가 멈춘 것도 보여 준다. 새로 들어온 것이 5초 동안 없으면 요원과 복도가 함께 서고 "네트워크 연결이 원활하지 않습니다"가 숫자 밑에 뜬다. 15초가 지나거나 받다가 끊기면 "다시 시도" 단추가 나온다.
  다시 들어오기 시작하면 글과 단추가 사라지고 요원이 이어서 달린다. 전에는 멈춰도 요원이 제자리에서 계속 달려서 진행되는 것처럼 보였다. 받는 것과 상관없는 엔진의 오류(WebGL2 가 없는 브라우저)는 엔진이 적은 글을 그대로 보인다.
  이 화면은 게임이 오기 전에 뜨므로 글은 번역 파일이 아니라 `load.js` 에 아홉 언어로 적혀 있다.
- 서 있는 요원(`assets/web/stand.webp`)은 `python tools/bake/load.py stand` 로 뽑는다. 달리는 그림과 칸의 크기와 발의 자리가 같다. 게임 속에서 쓰는 띠(`assets/ui/run.webp`)에는 열일곱째 칸으로 함께 붙는다.
- 방의 그림을 기다리는 화면(`RunMark`)도 새로 들어온 것이 5초 동안 없으면 요원이 서고 같은 안내가 나온다. 받지 못한 파일은 2초마다 다시 받아 보고(`RoomPages` 의 `bring`), 15초가 지나면 예전 그림으로 방을 연다.
- 달리는 요원(`assets/web/run.webp`)은 `python tools/bake/load.py run` 이 게임 속 요원에게서 열여섯 칸을 뽑는다. 방의 그림을 기다리는 화면(`WaitCover`)의 오른쪽 아래에서 달리는 요원(`RunMark`)은 작게 나오므로 덜 촘촘한 것(`assets/ui/run.webp`)을 쓴다. 둘 다 그 명령 하나로 함께 나온다.
- 확인할 때는 가짜로 받는 쪽을 만들어 0%, 중간, 100%, 받다가 멈췄을 때, 끊겼을 때, 엔진이 켜지느라 화면이 멈춘 동안을 모두 본다. 화면이 멈춘 동안의 모습은 스크린샷으로는 찍히지 않고, 창 없는 브라우저의 화면 중계(`Page.startScreencast`)로만 보인다.

## 3D 로 구운 장치

문, 관문, 레버, 셔터, 엄폐물, 움직이는 발판, 컨베이어, 단말, 줍는 것도 3D 로 지어 구운 그림으로 나온다. 스위치를 끄면(`EOY_TEX=0`) 예전 그림이 점 하나까지 그대로 나온다. 판정과 움직임은 어느 쪽이든 같다.

장치는 두 갈래로 굽는다. 문틀, 레일, 셔터의 집, 배관, 단말의 몸처럼 움직이지도 바뀌지도 않는 것은 방을 구울 때 방과 함께 굽는다. 그래야 방의 진짜 빛과 그림자를 받고 벽에 붙은 자리가 어긋나지 않는다. 문짝, 셔터의 날, 엄폐물, 손잡이, 등, 줍는 것처럼 움직이거나 부서지거나 켜지는 것은 빛을 뺀 조각으로 구워 두고, 게임이 그 자리의 방 빛을 셈해 비춘다.

아직 굽지 않은 방에서는 첫째 갈래의 장치도 조각으로 그린다. 그래서 방을 하나씩 굽는 동안에도 어느 방에서나 모든 장치가 새 그림으로 나온다.

| 파일 | 하는 일 |
|---|---|
| `tools/bake/Devices.gd` | 장치마다 함수 하나가 `Kit`와 `Parts`로 모양을 짓는다. 방에 놓는 함수(`place`, `mount`, `stains`)와 따로 찍을 조각의 목록(`sheet`)도 여기 있다. |
| `tools/bake/Carve.gd` | 게임에서 입체로 놓이는 장치를 짓는 바탕이다. `Link.gd`(배전함, 신호기, 포탑, 케이블)와 `Barrier.gd`(셔터, 말려 올라가는 문, 낮은 들보)가 물려받고, `Devices.gd`가 둘을 불러 찍는다. |
| `tools/bake/devices.py` | 조각을 찍어 그림 세 장으로 바꾸고 판으로 모은다. 조각의 자리표도 적는다. |
| `assets/baked/devices/<판>.room` | 판 하나에 바탕색, 굴곡과 광택, 빛이 드는 정도가 한 장씩 들어 있다. |
| `scripts/gfx/BakedDevice.gd` | 조각을 메시 한 장에 모으는 붓이다. 방의 빛을 칸으로 나누어 셰이더에 넘기고, 어느 방에 어느 판이 드는지(`needs`) 셈한다. |
| `scripts/gfx/BakedDevices.gd` | 조각의 자리표. `devices.py`가 적으므로 손으로 고치지 않는다. |
| `scripts/gfx/DeviceBaked.gd` | 장치마다 조각을 어떻게 이어 붙이는지 적는다. `DeviceArt.gd`의 같은 이름 함수가 스위치를 보고 이쪽으로 넘긴다. |
| `assets/shaders/device_baked.gdshader` | 방의 빛, 반짝임, 폭발과 총구의 빛, 색을 입히는 칠, 발치의 그늘을 맡는다. |

### 방을 구울 때 장치를 놓는 법

방을 짓는 스크립트에서 `near` 자리에 바닥을 깔고 이어서 세 함수를 부른다. 자리는 모두 게임이 읽는 배치 자료에서 가져오므로 좌표를 옮겨 적지 않는다. 방 전체를 짓는 차례는 `baked_rooms.md`에 있다.

```gdscript
const Devices: GDScript = preload("res://tools/bake/Devices.gd")
const ROOM: String = "back_alley_0"

func build(kit: RefCounted) -> void:
	k.zone = "near"
	var dev: RefCounted = Devices.new(k)
	dev.group = G.DOOR                                  # 나가는 문과 대피 칸에 달린 등이 속할 빛 묶음
	dev.base = p.ground(map, BACK, EDGE)                # 바닥. 가시의 도랑과 컨베이어의 구덩이도 함께 난다
	dev.mount(map, ROOM, BACK)                          # 장치가 붙거나 파고들 벽을 세운다
	placed = dev.place(map, ROOM)                       # 붙박이 장치를 모두 제자리에 놓는다
	dev.stains(map, BACK, EDGE)                         # 물과 돌이 닿는 자리에 자국을 남긴다

func rig() -> Dictionary:
	return {"devices": placed + ["spikes"]}             # 나머지는 baked_rooms.md 의 뼈대를 따른다
```

`rig()`의 `devices`에 이름이 있는 장치는 게임이 다시 그리지 않는다. 빠뜨리면 같은 장치가 두 번 겹쳐 그려지고, 놓지 않은 장치의 이름을 적으면 그 장치가 보이지 않는다. `place`가 돌려준 배열을 그대로 넘기면 틀릴 일이 없다.

`mounts(map, 방 이름)`는 장치마다 필요한 벽의 네모와 앞면의 z 와 뚫을 구멍을 적어 준다. `mount`는 그 벽을 콘크리트로 세우는 기본값이다. 방에 어울리는 벽을 따로 지었으면 그 이름을 `skip`에 적어 뺀다. 철거 구역의 마당처럼 하늘이 트인 방에서는 `debris`와 `roof`를 빼고 돌을 나르는 컨베이어와 캐노피를 그 자리에 짓는다.

방을 짓는 동안 지킬 것은 이렇다.

1. 나가는 문과 대피 칸은 안쪽 벽과 천장까지 스스로 지으므로 벽에는 구멍만 낸다. 벽의 앞면은 z -14 에서 -18 사이에 둔다.
2. 관문과 셔터와 레버는 제 다리로 바닥에 선다. 그 뒤의 벽은 z -60 보다 멀리 둔다. 더 가까우면 기둥이 벽에 묻힌다. 레버에서 관문으로 가는 전선관은 앵글에 얹혀 두 장치 사이를 건너가므로 벽이 멀어도 된다.
3. 컨베이어가 있는 방의 바닥은 반드시 `p.ground`로 깐다. 배치 자료의 `conveyors`를 읽어 벨트마다 구덩이를 낸다. 바닥을 통짜로 지으면 벨트가 바닥 속에 묻히고, `dev.base`를 적지 않으면 구덩이의 옆벽이 빠진다.
4. 자국은 `takes`를 참으로 준 벽과 바닥에만 앉는다. 젖은 바닥이나 물때가 보이지 않으면 이것부터 본다.
5. 게임 면보다 뒤에 있는 것은 화면에서 조금 위로 올라가 보인다. y 600 에서 z -20 이면 5px 남짓이다. 게임이 그리는 문짝이나 등과 맞닿는 자리는 크게 확대해 이음매를 본다.
6. 선로 신호등을 매단 관과 응축수 관은 화면 밖까지 올라가고 z 0 의 그림에 담긴다. 천장이 있는 방에서는 천장의 앞면을 z 2 보다 앞에 둔다. 그래야 관이 천장 속으로 들어가 보인다.
7. 문과 단말과 콘크리트 덩이는 앞면이 사람 쪽을 본다. 뒷벽 가까이에 단 등만으로는 앞면이 검게 남으므로, 읽혀야 하는 장치 앞에는 앞에서 비추는 약한 빛을 하나 둔다.

### 색의 뜻

장치의 색은 장식이 아니라 신호이므로 새 그림에서도 뜻을 바꾸지 않는다. 노랑은 움직이는 것과 그 끝(이동 발판, 레일의 끝, 관문과 셔터의 빗금, 컨베이어의 화살표)과 손으로 당기는 레버와 지켜야 하는 구역의 선에 쓴다. 검정과 엇갈린 빗금은 움직이는 문과 바닥에만 두르고, 구역의 선은 빗금 없이 칠한다. 주황은 비켜야 할 자리와 뜨거운 것에만 쓴다. 바랜 흰 칠은 밟고 설 수 있는 끝에만 두르고, 부서지는 엄폐물의 윗단에서는 그 칠에 금이 가 있다. 붉은색은 다치거나 막히는 것, 초록은 경험치와 열린 것, 흰색은 회복하는 것, 하늘색은 안전한 곳과 VEIL 과 손댈 수 있는 단말에 쓴다.

밟을 수 없는 것의 윗면은 어둡게 한다. 벽에 붙은 상자의 윗면이 조금만 밝아도 발판으로 읽힌다. 덮개(`_black`)를 얹거나 `grease`로 검게 한다.

### 숨는 칸

`dev.niche(x, 바닥, 반 너비, {wall, floor, sign, light, power, lamp})`는 벽을 파낸 작은 방이다. 열린 자리는 너비 180, 높이 142이고 뒷벽은 z -126에 있다. 높이는 사람(56)의 두 배 반이다. 이보다 훨씬 높으면 방이 아니라 벽에 붙은 철판으로 보인다. 눈이 칸의 천장보다 높아 천장은 보이지 않으므로, 깊이는 바닥의 줄눈과 양쪽 옆벽과 작아진 뒷벽과 ㄷ자로 두른 손잡이 봉이 알려 준다. 깊이가 100보다 얕으면 바닥이 띠처럼 얇아져 들어설 자리로 읽히지 않는다.

자리는 `Devices.gd`의 상수로 적는다. `NICHE`는 열린 네모, `NICHE_FRONT`(-9)와 `NICHE_REAR`(-30)는 문틀의 앞면과 뒷면, `NICHE_BACK`(-126)은 뒷벽, `NICHE_FEET`(-102)는 숨은 요원의 발이다. 칸 속에 선 것은 문틀의 앞 네모와 뒤 네모를 화면에 비춘 두 자리가 겹친 곳으로만 보인다. 이 수를 바꾸면 요원을 칸 속으로 옮기는 `Player.gd`와 `calm.py`의 `NICHE`도 함께 고친다.

- 벽의 재질은 방마다 `wall`로 준다. 지하철은 벽돌이고 감시 회랑은 콘크리트다.
- `sign`에는 `words.json`의 열쇠 둘을 준다. 큰 글자와 작은 글자를 켜진 판 하나에 적는다. 주지 않으면 문틀 위에 등만 단다. 표지에 사람을 그리지 않는다. 화장실 표시로 읽힌다.
- 등은 문틀 바로 뒤(z -26)에 달고 빛은 z -46에서 낸다. 게임은 z -18보다 뒤에 있는 면을 가라앉히므로 등을 더 깊이 달면 꺼진 것처럼 잿빛으로 보인다.
- 칸 속은 둘레의 벽보다 조금 밝게 둔다. `power`로 맞추고 게임으로 찍은 그림에서 잰다.
- 장치 묶음의 `niche`는 벽 없이 칸만 찍은 것이다(`alone`). 아직 굽지 않은 방이 쓴다. 옆벽이 보이지 않고 요원이 물러서는 깊이만 같다.
- 벽에는 `mounts`가 알려 주는 구멍을 내고, 그 뒤로 z -132까지 비워 둔다. 옆 굴의 빛을 막는 보이지 않는 벽과 터널의 뼈대도 살핀다.

### 선로를 달리는 열차

열차는 방을 구울 때 함께 굽고, 게임이 이름으로 꺼내 선로 위를 달리게 한다. 폐쇄 지하철의 선로(`cut_0`)와, 예전의 선로(`subway_1`)를 빌려 쓰는 보스 시험판의 첫째 방이 쓴다. 예전의 열차는 옆면 한 장이었다. 방은 입체인데 열차만 종이판이고 치인 요원이 그 판 앞에 멀쩡히 서 있어서, 사용자는 판정까지 종이판 같다고 했다(2026-12-25).

| 파일 | 하는 일 |
|---|---|
| `tools/bake/parts/Train.gd` | 앞머리(`head`)와 짐차(`wagon`)와 꼬리의 낮은 발판(`step`)을 짓는다. 량마다 옆구리와 지붕과 앞얼굴과 뒷면이 제 깊이를 가진다. |
| `tools/bake/Devices.gd` 의 `recess` | 나가는 문과 대피 칸을 그 벽째 뒤로 물린다. 0 이면 보통 방과 같다. |
| `scripts/gfx/TrainArt.gd` | 량을 이어 달리게 한다. 눈에 가까운 량을 나중에 그리고, 전조등을 켜고, 매단 발판을 떠민다. 판정에는 손대지 않는다. |
| `scripts/gfx/Flung.gd` | 치인 몸이 보일 자리와 깊이와 각도를 정한다. 요원과 적이 함께 쓴다. |
| `scripts/gfx/BakedRoom.gd` | 량의 그림(`loose`), 선로의 값(`track`), 열차 밑의 그늘(`under`), 젖혀진 발판(`hang`), 벽이 물러난 깊이(`recess`)를 내준다. |

#### 자리를 잡는 법

부딪힌다는 것은 두 몸이 한자리에 있다는 뜻이므로 그림에서도 그래야 한다. 옆에서 보는 3D 게임들은 위험한 것이 주인공의 줄을 앞뒤로 덮게 하고, 안전한 자리는 그 줄에서 눈에 띄게 벗어난 데에 둔다. 지하철 선로도 그 원리로 지었다.

1. 레일은 요원의 발밑에 깐다. 선로의 가운데(`TRACK_Z` 6)와 요원의 줄(깊이 0)이 거의 같아서, 차체가 요원의 줄을 앞으로 48, 뒤로 36 덮는다. 침목은 바닥에 묻고 윗면을 바닥과 맞춘다. 침목이 튀어나오면 그 사이에서 발이 뜬다.
2. 벽과 문과 대피 칸은 차체의 옆구리보다 뒤로 물린다. `subway_1` 은 43 을 물려 벽의 앞면이 z -58 에 있다. 방 파일이 `dev.recess` 와 `rig()` 의 `recess` 에 같은 값을 적으면, 문으로 걸어 들어가는 걸음과 칸 속에 숨은 몸의 틈까지 게임이 그 값을 읽어 맞춘다. 숨은 요원이 서는 깊이는 물리지 않은 방과 같다.
3. 차체가 지나는 상자(바닥에서 지붕까지, z -36 에서 48) 속에는 아무것도 붙박지 않는다. 신호등은 지붕보다 높은 데에 매달고 문은 물러난 벽에 낸다. 배치 자료가 그 높이에 작은 발판을 둔 방에서는 발판을 봉에 매단다. 벽에서 내민 팔(`HOOK` 271)이 지붕보다 19 위에 있어 열차에 걸리지 않고, 판과 봉은 앞얼굴에 밀려 지붕 위로 젖혀졌다가 열차가 지나가면 흔들리며 돌아온다. 판정은 그동안에도 제자리에 있다.
4. 지붕의 높이는 치이는 높이(`TrainHazard.TRAIN_H`)와 같게 짓는다. 요원의 원점이 발이므로, 그보다 높이 뛴 발은 그림에서도 지붕 위에 있다.

#### 방에 열차를 들이는 법

량은 방의 어디에서도 보이지 않는 먼 자리(`STAGE`)에 짓는다. `spots()` 에는 그 량이 화면의 왼쪽 끝에서 오른쪽 끝까지 지나가는 자리를 적는다. 그래야 눈이 옮겨 가는 동안 드러나는 면을 도구가 모두 굽는다.

```gdscript
const Train: GDScript = preload("res://tools/bake/parts/Train.gd")
const STAGE: float = 9000.0
const ROOF: float = 84.0                                                              # 낮은 자재 열차. 지하철의 열차는 130 이다
const CARS: Array = [["low_head", 0.0, 180.0], ["low_bars", 400.0, 160.0], ["low_crates", 700.0, 160.0]]      # 그림 이름, STAGE 에서 잰 가운데, 길이

func rig() -> Dictionary:
	return {"devices": placed, "ground": GROUND, "recess": SET, "track": Train.rails_of(TRACK_Z, ROOF, CARS), "loose": CARS.map(func(e: Array) -> String: return str(e[0]))}

func _train() -> void:
	var tr: RefCounted = Train.new(k)
	tr.y = GROUND
	tr.z = TRACK_Z
	tr.high = ROOF
	k.zone = "train"
	k.kind = Kit.MOVER
	k.sprite = "low_head"
	tr.head(STAGE - 90.0, STAGE + 90.0)
	k.sprite = "low_bars"
	tr.wagon(STAGE + 320.0, STAGE + 480.0, {"load": "bars"})                           # 짐은 box(화물 상자), bars(묶은 강재), crates(나무 궤짝) 가운데 고른다
	k.sprite = ""
	k.kind = Kit.SOLID
```

나머지 뼈대(`spots`, 량을 비추는 등, 그늘과 되비친 빛을 주는 보이지 않는 벽)는 `subway_1.gd` 의 `_train` 과 `spots` 를 따른다. 량을 비추는 등은 방의 등과 다른 묶음(`G.TRAIN`)에 넣어 방의 벽에 닿지 않게 한다.
`tr.high` 를 바꾸면 앞머리의 창과 전조등과 통풍구가 그 높이에 맞게 줄어든다. 84 짜리는 거친 판으로 구워 방에서 달리는 것까지 보았다. 100 보다 짧은 앞머리는 옆면의 문과 통풍구가 겹치므로 `head` 를 고쳐야 한다.

게임에서는 이름의 배열과, 원점에서 앞얼굴까지의 거리를 주어 부른다. 노드를 열차의 자리로 옮기면 나머지는 스스로 한다. 왼쪽으로 달릴 때는 노드를 좌우로 뒤집는다. 그 그림이 없는 방에서는 null 을 돌려준다.

```gdscript
var art: TrainArt = TrainArt.make(["low_head", "low_bars", "low_crates", "low_bars"], 90.0)      # 같은 량을 몇 번이고 이어도 된다
```

맨 뒤에 발판처럼 량이 아닌 것을 달 때는 `art.hook("train_step", 46.0)` 으로 그림의 이름과 길이를 준다. 량들과 앞뒤를 가려 함께 그려지지만, 그늘과 판정이 재는 열차의 길이에는 들지 않는다.
열차 앞에 단단한 것이 있으면 `art.clear` 에 앞얼굴에서 거기까지의 거리를 적는다. 전조등의 빛이 그 자리에서 끊긴다. 적지 않으면 승강장 앞에 멈춘 열차의 빛이 승강장 속까지 번진다.

#### 치인 몸

피해와 밀려나는 거리와 무적 시간과 조작이 돌아오는 때는 판정의 것이고, `Flung` 은 몸이 보이는 자리만 옮긴다. 몸은 앞얼굴에 0.08초 실려 가며 벽 쪽으로 미끄러지고, 차체 뒤로 놓여나 한 바퀴 구르고, 벽 밑에 한쪽 무릎을 꿇었다가 일어선다. 열차가 다 지나간 뒤에야 제 줄로 걸어 나온다. 조작이 돌아온 뒤에 누르는 것이 있으면 0.13초 만에 일어선다.

치이는 쪽에서 `Flung.new(그림, 열차의 자리, 몸의 자리, 열차의 빠르기, 몸이 밀려나는 빠르기)` 를 지어 요원의 `flung` 이나 적의 `visual.flung` 에 넣으면 된다. 쓰러진 적은 벽 밑에 누워 남고, 살아남은 적은 요원처럼 일어선다. 열차를 피한 적은 대피 칸 속으로 물러선다(`ActorRig._draw_back`).
몸을 앞얼굴의 앞에 그릴지 뒤에 그릴지는 눈이 어느 쪽에 있느냐로 정한다(`Flung.ahead`). 앞얼굴이 보이면 몸이 그 앞에 있고, 등지고 있으면 몸의 뒤쪽을 차체의 옆면이 가린다. 거꾸로 하면 몸이 차체의 옆구리에 붙인 스티커처럼 보인다. 보스 시험판에서 앞얼굴에 떠밀려 가는 보스를 차체보다 뒤에 그리는 것도 같은 까닭이다.

#### 빛과 그늘

전조등은 열차가 화면에 들어오기 전부터 화면 끝의 벽과 레일을 비춘다(`TrainArt.glow`). 세기는 다가오는 거리에 따라 한 번 올랐다가 내려갈 뿐이고 깜박이지 않는다. 열차 밑의 그늘은 바닥의 셰이더가 차체의 너비만큼 깐다(`BakedRoom.under`).

#### 확인

`tools/MotionFilm.gd` 의 `train` 으로 시작하는 일감 일곱이 치이는 요원, 치여 쓰러지는 요원, 치이는 적, 숨은 요원, 승강장 위의 요원, 뛰어오른 요원, 대피하는 적을 화면째로 찍는다. 화면 가운데에서만 보면 차체의 두께가 드러나지 않으므로 `FILM_DIR` 과 `FILM_AT` 을 바꾸어 왼쪽과 오른쪽 끝도 찍는다. 시험판의 보스는 `python tools/drill_play.py pics <폴더> knowing --room 0 --film hit-40,hit+70,2` 로, 시험판의 긴 열차에 치이는 요원은 `python tools/drill_play.py pics <폴더> struck --film train+0,train+110,1` 로 본다.

### 장치를 더하거나 고치는 순서

1. `Devices.gd`에 함수를 만든다. 인자는 배치 자료의 값과 같게 하고, 무엇이 무엇에 붙어 있고 무슨 힘으로 움직이는지 보이게 짓는다. 방과 함께 굽는 붙박이에는 `Kit`의 도형과 재질과 얼룩만 쓴다. `Devices.gd`에서 더한 도형(`D`), 재질(`X`), 얼룩(`J`)은 따로 찍는 조각에서만 나온다. 방에 함께 구울 것은 아래의 "깊이를 나누는 법"대로 묶는다.
2. 조각으로 찍을 것은 `sheet()`에 한 줄을 더한다. 원점, 네모, 1px 당 점 수, 담을 판을 적는다. 색을 입힐 것은 `coat`, 스스로 빛나는 것은 `peak`를 적는다.
3. `python tools/bake/devices.py --only 이름 --draft`로 거칠게 찍고, `--view 그림.png --only 이름 --zoom 5`로 본다. 다 되면 `--draft` 없이 찍는다. 판으로 모으고 이름표를 다시 적는 것까지 한 번에 한다. 새 작업 폴더에는 다른 조각의 날그림이 없으므로 `--only` 대신 `--page 판 이름`으로 그 판의 조각을 모두 찍는다. 다른 판과 그 이름표는 그대로 남는다.
4. `DeviceBaked.gd`에 조각을 잇는 함수를, `DeviceArt.gd`의 같은 함수 첫머리에 그쪽으로 넘기는 줄을 더한다. 부르는 쪽이 자식의 수를 세므로 방에 함께 구워 그릴 것이 없을 때도 빈 노드 하나를 돌려준다(`_blank`).
5. 방에 함께 구울 붙박이면 `place`에 더하고, 벽이 필요하면 `mounts`에도 더한다. 새 판을 만들었으면 `BakedDevice.needs`에 그 판이 드는 방의 조건을 적는다.

#### 깊이를 나누는 법

함께 구운 것은 카메라가 움직일 때 제 깊이만큼 밀리고, 게임이 그리는 것은 z 0 에 있어서 밀리지 않는다. 길을 막는 것과 움직이는 발판은 아래의 `ahead`로 조금 앞에 놓는다. 화면 끝에서는 z -20 이 10px, z -34 가 16px 어긋난다. 그래서 장치를 다음과 같이 묶는다. 조각을 찍을 때는 이 묶음이 아무 일도 하지 않으므로 함수 하나를 두 곳에 그대로 쓴다.

- 게임이 등, 글자, 물, 김, 번개, 문짝을 얹는 틀은 `k.card(0.0)`과 `k.uncard()` 사이에 짓는다. 셔터의 기둥, 전선관, 분출구, 방전 장치, 선로 신호등이 그렇다. 진짜 깊이와 그림자는 그대로 남고 밀리는 폭만 0 이 된다.
- 앞뒤로 깊은 기둥과 함과 벽은 `k.mass(낮은 귀, 높은 귀, {"sides": "lr"})`로 열고 `k.close()`로 닫는다. 그래야 카메라가 옮겨 갈 때 옆면이 열리고 닫힌다. 게임이 그리는 문짝과 맞닿는다면 문짝 뒤로 10px 넘게 들어가는 날개를 단다. 관문의 기둥이 본보기다.
- 바닥에 납작하게 깔린 문턱과 덮개판은 `_floor()`와 `k.close()` 사이에 짓는다. 두께는 0.6px 안팎으로 얇게 한다. 두꺼우면 그 앞면이 바닥의 윗면 그림에 검은 줄로 남아 앞에 있는 것을 덮는다.
- 벽에서 뻗은 팔이나 함에 장치를 다는 경우에는 팔의 앞 끝을 z -6 보다 앞까지 낸다. 뒤에서 끝내면 화면 끝에서 장치와 떨어져 보인다.

새 붙박이는 방 하나를 거칠게 구워 카메라를 왼쪽, 가운데, 오른쪽에 놓고 본다. 가운데에서만 보면 어긋난 것이 드러나지 않는다. 굽는 데 20초, 찍는 데 6초쯤 걸린다.

```
python tools/bake/bake.py shoot <방> --res 0.5 --spp 0.3
python tools/bake/bake.py pack <방>
python tools/map_shots.py run <폴더> --only "route_pump_station:0@2610:440+3130:440+3650:440" --shards 1 --no-hud --no-actors
```

#### 조각을 잇는 법

조각을 이어 붙이는 방법은 다섯 가지다. `part`는 하나를 그대로 놓고, `strip`과 `column`은 양 끝을 두고 가운데를 가로와 세로로 되풀이해 길이를 맞추고, `panel`은 네 모서리를 두고 가운데를 늘리고, `fill`은 넓은 면을 되풀이해 채운다. 번지는 빛은 `halo`로, 발치의 그늘은 `shade`로 그 위에 더한다. 메시 한 장에는 한 판의 조각만 담을 수 있으므로, 함께 놓일 조각은 같은 판에 둔다.

조각마다 `{"ahead": 깊이}`를 주면 셰이더가 그 조각을 그만큼 앞에 있는 것처럼 옮겨 그린다. 바닥의 앞면에 붙는 것(컨베이어의 화살표와 덮개)은 양수로 적어 구운 바닥과 똑같이 밀리게 한다.
길을 막거나 몸을 싣는 것(엄폐물, 문짝, 셔터의 날, 움직이는 발판, 바닥의 단추)은 음수로 적는다. 그러면 위아래로만 옮겨져서 판정의 좌우와 어긋나지 않는다.
빛은 옮기기 전의 자리에서 받는다. 값은 `DeviceBaked.gd` 맨 위의 `ASTRIDE_…`와 `BRINK`에 모아 두었다.
입체로 놓은 면(`plane`, `block`)에는 `ahead`를 적지 않는다. 그 면은 제 깊이를 이미 가지고 있다.

휘어진 줄에는 `ribbon`이 조각을 줄을 따라 되풀이해 입힌다. 아래의 케이블이 본보기다.

#### 입체로 놓는 법

옆에서 보는 문은 앞면 하나로 부족하다. 카메라가 문의 왼쪽에 있으면 문의 왼쪽 면이, 오른쪽에 있으면 오른쪽 면이 비스듬히 보여야 한다. 총에 맞아 뜯긴 함이나 열차에 뚫려 날아가는 철판도 돌면서 여러 면을 보인다. 이런 것은 상자의 면을 한 장씩 구워 두고 게임에서 상자로 세운다.

- `block`에 면마다의 조각과 상자의 자리와 크기를 주면 상자 하나가 선다. 눈을 등진 면은 셰이더가 접어서 감춘다. 들보의 버팀판처럼 한 면뿐인 것은 `plane`으로 놓는다.
- 눈의 자리는 방의 그림과 같다. 깊이 0 에 있는 점은 카메라가 움직여도 밀리지 않는다. 그래서 깊이 0 에 선 기둥은 그 자리의 천장 높이에서 끝내고, 더 뒤에 선 기둥은 그 깊이의 천장 높이에서 끝낸다. 하역장처럼 천장이 화면 밖에 있으면 기둥도 화면 밖까지 올린다.
- 면으로 쓸 조각은 `Carve.gd`의 `face`로 목록에 적는다. 면의 이름을 주면 몸 전체를 그쪽으로 돌려 놓고 찍으므로 이웃한 면의 모서리와 볼트가 서로 맞는다. 얼룩은 보는 쪽을 향한 면에만 칠해지니, 칠은 그 면을 찍을 때만 부른다.
- 앞뒤가 같은 문짝은 양 옆면이 그림 한 장을 함께 쓴다. 큰 옆면은 1px 에 점 두 개로 구워도 충분하다.
- 뒤로 물러난 자리의 빛무리와 그늘에는 `deep`으로 깊이를 준다. 주지 않으면 카메라가 움직일 때 물건에서 벗어난다.
- 벽이나 천장에 박힌 것은 박힌 자리를 보여 준다. 기둥의 끝이 천장 면에 닿아 있어도 받침판과 볼트와 그늘이 없으면 허공에서 잘린 것으로 보인다. 들보의 기둥은 굴의 천장이 기운 만큼 기울인 받침판(`girder_head`)으로 끝난다.
- 앞뒤로 긴 면에는 `cut`을 주어 나눈다. 나누지 않으면 그림의 가로줄이 면의 대각선에서 꺾인다.
- 움직이는 동안에는 눈의 자리를 함께 넘겨 등진 면을 빼고 짓는다. 멈추면 모든 면을 한 번 놓고 더 짓지 않는다. 함 하나를 다시 짓는 데 개발용 컴퓨터에서 0.2ms 쯤 든다.
- 서 있다가 바닥에 눕는 것은 누운 모습의 밝기로 칠을 정한다. 눕고 나면 겉면이 위의 빛을 곧바로 받아, 문짝과 같은 칠로 구우면 발판처럼 밝아진다.

### 케이블과 배전함

`scripts/cut/`의 장치는 판 `link`와 `barrier`를 쓴다. 방의 배치 자료에 `"devices": ["link"]`처럼 적으면 그 방에서 판을 읽는다. 최종 보스의 무대에서도 같은 배전함과 케이블을 쓸 수 있게 이름을 지었다.

| 장치 | 그리는 코드 | 조각 |
|---|---|---|
| 배전함 | `CutBox` | `case_*`, `lid_*`, `strap`, `strap_side`, `gland` |
| 신호기와 기둥 | `CutPole` | `pole`, `pole_end`, `head` |
| 매달린 포탑 | `CutGun` | `gun_base`, `gun_body`, `gun_tube` |
| 케이블 | `CutCable` | `cable`, `cable_tip`, 벽과 바닥에 물리는 `cable_band`와 `cable_saddle`, 묶는 `cable_zip`, 기둥에서 내미는 팔 `cable_stay`와 `stay_foot`, 함에 꽂히는 `cable_socket` |
| 적이 타고 내려오는 줄 | `CutWire`, `EnemyWire` | 구운 조각을 쓰지 않는다. `RopeArt.gd`가 꼬인 무늬와 갈고리를 처음 쓸 때 만든다 |
| VEIL의 배전함 | `CutRelay` | 배전함과 기둥의 조각에 `arm`을 더한다 |
| 커넥터 | 최종 보스전의 케이블 | 꽂힌 것은 `plug`, 뽑혀서 흔들리는 끝은 `plug_bare` |
| 셔터 | `CutShutter` | `shut_*`, 날아가는 판은 `plank_*` |
| 말려 올라가는 문 | `CutGate` | `roll_*` |
| 낮은 들보 | `CutBeam` | `girder_*` |

빛의 색은 굽지 않는다. 배전함의 창과 포탑의 눈과 신호기의 등과 케이블의 유리심을 모두 흰빛으로 찍고, 누가 쥐고 있는지에 따라 코드가 보라나 하늘색을 입힌다. 코드가 등을 끄기도 하는 판은 `BakedDevice.DIM`에 이름을 적는다. 굽는 도구가 유리의 바탕을 어둡게 담고, 셰이더가 켜진 빛에 그만큼을 되돌려 곱한다. 폭발의 빛을 받는 정도는 `BakedDevice.GLARE`에 적는다. 줄이지 않으면 함이 뜯기는 순간 기둥까지 통째로 하얘진다.

케이블은 마디가 진 검은 고무이고, 길게 난 홈에 유리관 하나와 가는 신호선 하나가 들어 있다. 속을 흐르는 빛은 같은 줄에 한 번 더 입힌 종류 8(`Kind.FLOW`)이다. 구운 그림에는 꺼진 유리관만 있고, 켜진 관은 셰이더가 가운데에서 떨어진 거리로 직접 그린다(`strands`, 꼬인 심 셋). 구운 그림의 문턱값으로 빛을 자르던 때에는 크게 볼 때 가장자리가 계단처럼 깨졌다. 물결의 자리도 셰이더가 계산한다. 늘 은은하게 켜져 있고 느린 물결 하나만 지나가며, 장치가 일하면 전체가 서서히 밝아진다. 밝은 빛알이 달리게 하면 한 점이 번쩍인다(known_issues). 그래서 빛이 흐르는 동안에도 케이블의 메시는 다시 짓지 않는다. 천장의 받침이 방의 그림에 없는 방에서는 `rods`에 매단 자리의 x 를 적는다. 간격은 고르지 않게 둔다.

사용자는 게임을 2.6배쯤 크게 본다. 케이블과 배전함을 고치면 배율 1과 2.6 두 가지로 찍어서 본다. 방마다 케이블이 다르게 꺾이므로 한두 방만 보고 끝내지 않는다. 배전함이 있는 82곳을 닫힌 모습, 열린 모습(`--cut`), 부서진 모습(`--torn`)으로 모두 찍어도 한 번에 1분쯤 걸린다. 아래는 그렇게 찍어 보고 정한 약속이다.

- 배전함은 늘 무엇엔가 붙어 있다. 신호등이 없는 함은 `CutBox.stand`가 땅에 세운 기둥에 단다. 방의 자료에 `"post": true`나 `"stand"`를 적는다. 기둥은 케이블과 함의 뒤에 그린다(`CutPole.BACK`).
- 케이블은 커넥터로 함에 꽂힌다. 위에 자리가 없으면 `"side"`로 옆면에 꽂는다. 한 함에 여럿이 들어오면 `spread`가 꽂는 자리를 나누고, 둘째 케이블은 기둥의 빈 쪽으로 돌린다(`lane`).
- 굽은 데의 반지름은 15 밑으로 내려가지 않는다(`CURL`). 고정쇠와 묶는 끈은 곧은 데에만 놓는다. 굽은 데에 놓으면 케이블 옆에 떠 있는 것으로 보인다.
- 함이 부서지면 꽂혀 있던 케이블이 모두 빠진다(`CutStage.unplug`). 하나라도 남기면 커넥터가 허공에 떠 있게 된다. 빠진 끝은 마지막 고정쇠에서 둥글게 넘어가 늘어진다.
- 떨어진 함과 뚜껑의 바닥은 떨어지는 동안 자리마다 다시 잰다(`CutBox._under`). 처음 한 번만 재면 발판을 벗어난 조각이 허공에 눕는다.

셔터와 문의 문짝은 깊이 44 에서 -56 까지 뻗어 있다. 방에 문틀을 지을 때는 앞 끝을 가리지 않게 하고, 상인방의 밑면을 `CutShutter.TOP`과 `CutGate.TOP`에 맞춘다. 문짝은 그 높이에서 잘려 상인방 속으로 들어간 것으로 보인다.

### 처음 보는 사람에게 읽히는 장치

아래의 모양은 처음 보는 사람 넷이 봇 영상에서 잘못 읽은 것을 고친 결과이다(2026-12-26). 고칠 때는 무엇으로 잘못 읽혔는지부터 본다. 까닭은 `known_issues.md` 의 같은 날 절에 있다.

| 장치 | 그리는 코드 | 약속 |
|---|---|---|
| 저격수의 사거리 | `enemy/SniperRangeRing.gd` | 총구에서 요원 쪽으로 좁게 뻗은 부채꼴의 끝이 선이다. 반지름은 진짜 사거리이고, 겨눌 때 보는 것과 같은 지형에 막힌다. 요원이 끝에 가까울 때만 뜬다. |
| 포탑 | `BulletTrap.gd`, `tools/bake/machines/gear.gdshaderinc` | 총열이 몸보다 길다. 평소의 총구는 식은 쇠이고 쏘기 전에만 달아오른다. 달아오르는 색은 굽지 않고 `lamp_tint` 로 입힌다. |
| 전선을 달리는 빛 | `gfx/SignalRun.gd` | 감지선에서 포탑까지, 레버에서 해치와 바닥 가시까지 잇는다. 당기기 전의 등은 전선보다 조금만 밝다. |
| 숨은 가시 | `DisguisedSpike.gd`, `tools/bake/Spikes.gd` | 구멍 난 철판이 늘 바닥에 보인다. 끝이 먼저 나오고 드러나는 순간 다 솟는다. 철판과 가시는 판 `common` 에 있다. |
| 레버 | `LeverInteractable.gd`, `stage/StageSecrets.gd` | 숨은 레버도 관문의 레버와 같은 노랑이고 당기면 초록이 된다. 하늘색은 쓰지 않는다. |
| 지키는 구역의 선 | `DeviceBaked.zone_paint`, `tools/bake/Zone.gd` | 바닥에 눕힌 빗금 없는 노란 칠이다. 컨베이어가 걸친 데서는 고무판의 뒤로 돌아간다. |
| 훑는 빛 | `SweepBeam.gd` | 벽과 벽기둥과 바닥에 맺히는 얇은 막이고 대피 칸 앞에서 끊긴다. 훑는 쪽의 화살표는 정보 칸보다 아래에 뜬다. |
| 끓는 물 | `CondensateDrip.gd`, `fx_shapes.gdshaderinc` 의 `K_DROP` 씨앗 2와 3 | 속이 비쳐 어둡고 가장자리와 거품이 밝다. 관의 끝과 튄 자리에서 흰 김이 오른다. 떨어질 자리만 주황이다. |
| 부서지는 엄폐물 | `Devices.gd` 의 `_brow` | 윗단의 하얀 띠에 꺾인 금이 가 있고 한 조각은 처음부터 없다. 맞을수록 금이 굵어지고 조각이 더 빠진다. |
| 요원의 폭발물 | `Player.gd` 의 `_draw_aim`, `Grenade.gd` | 궤도와 고리와 떨어질 점이 요원의 탄과 같은 노랑이다. 적의 것은 붉은 주황이다. |
| 비켜서는 경비 | `ActorRig._let` | 드라이브를 두고 나오는 길의 경비는 요원이 가까이 오면 총을 내리고 뒤쪽 벽으로 물러선다. 새로 그린 것 없이 몸을 `ASIDE` 만큼 안쪽으로 옮긴다. |

### 확인

```
python tools/bake/devices.py --rooms                     # 방마다 무엇을 함께 굽고 무엇을 게임이 그리는지, 예전 그림이 남았는지(8초)
                                                         # 붙박이에 조각 전용 도형이 섞였으면 실패로 끝난다
python tools/hidden_desktop.py --timeout 90 --env SHEET_OUT=<폴더> -- --path . --audio-driver Dummy --windowed --resolution 1280x720 tools/device_sheet.tscn
python tools/hidden_desktop.py --timeout 180 --env SHOT_OUT=<폴더> -- --path . --audio-driver Dummy --windowed --resolution 1280x720 --fixed-fps 60 --disable-vsync tools/device_states.tscn
python tools/map_shots.py run <폴더> --only "route_warehouse:1@2000" --shards 1 --no-hud --no-actors
```

- 크게 본 그림이 좋아도 1280x720 실제 크기에서 다시 본다. 부서지는 것, 움직이는 것, 다치는 것이 한눈에 갈리는지가 먼저다.
- 화면을 흑백으로 바꾸어 밟는 끝이 155 에서 170, 벽이 22 에서 45, 발판의 몸이 45 에서 75 사이인지 본다. 등의 심은 220 을 넘어도 되지만 화면의 0.3%를 넘지 않게 한다.
- 스위치를 끈 화면이 예전과 점 하나까지 같은지, `map_shots.py trace`로 봇의 궤적이 켠 것과 끈 것에서 같은지 본다. 그림 노드의 수가 달라져 경비의 자리가 바뀐 일이 있었다.
- 조각의 판은 열셋이고 모두 5.2 MB 다. 어느 방에나 나올 수 있는 것은 `common`(265 KB)과 `still`(231 KB)에 두고, 엄폐물 `cover`(1054 KB), 컨베이어와 콘크리트 덩이와 구역의 선 `plant`(182 KB), 잠긴 문과 단말과 봉쇄 구역 `sealed`(197 KB), 물과 김과 전기의 틀과 선로 신호등 `hazard`(84 KB), 큰 적 `sentinel`(1162 KB), 배전함과 케이블 `link`(272 KB), 셔터와 문과 들보 `barrier`(579 KB), 천장의 정비 팔 `crane`(489 KB), 배선 고리 `ring`(280 KB), 떨어지는 콘크리트 덩이와 보스의 폭탄과 미사일 `fall`(381 KB)은 그것이 있는 방에서만 읽는다. 방을 모두 구우면 `still`과 `hazard`의 붙박이는 필요 없어진다.
