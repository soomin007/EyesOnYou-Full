# 배경과 인물 그리는 법

방마다 다른 그림을 메시로 그린다. 무엇을 그릴지(색, 빛, 대표 물건)는 `docs/design/art_direction.md`가 정하고, 이 문서는 어떻게 그리는지와 지켜야 할 약속을 적는다. 요원과 적과 보스는 맨 아래 "인물 그리는 법"에 따로 적었다.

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
7. 신호색(시안 표식, 라이벌 보라, 위험 빨강과 주황, 탄 노랑, 대시 하늘색, 경험치 초록)을 배경의 큰 면적에 쓰지 않는다.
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

## 3D 로 지어 구운 방 (견본)

화물 승강기 첫 방(`route_freight_lift:0`)은 메시로 그리지 않고 3D 로 지어 빛까지 계산한 그림을 쓴다. 환경 변수 `EOY_TEX=1` 일 때만 나오고, 없으면 예전 그림 그대로다. 판정과 배치 자료는 같은 것을 읽는다.

| 파일 | 하는 일 |
|---|---|
| `tools/bake/rooms/<방>.gd` | 방 하나를 코드로 짓는다. `layers()`가 층을 나누고 `rig()`가 움직이는 것의 자리를 적는다. |
| `tools/bake/Parts.gd`, `Kit.gd` | 부품(기둥, 보, 난간, 관, 등, 컨테이너)과 도형, 얼룩, 등을 모으는 상자. |
| `tools/bake/gl/*.comp`, `Tracer.gd` | 광선을 쏘아 빛을 모으는 계산 셰이더. `matter.comp`가 재질, `shape.comp`가 도형이다. |
| `tools/bake/bake.py` | 굽기(`shoot`), 층을 포개 보기(`view`), 게임에 넣을 판으로 싸기(`pack`). |
| `tools/bake/rooms/<방>.look.json` | 노출, 색, 눈부심, 바닥 가라앉히기 같은 현상 값. 다시 굽지 않고 바꿀 수 있다. |
| `assets/baked/<방>/` | 싸 놓은 판과 `plan.json`(조각의 자리). |
| `scripts/gfx/BakedRoom.gd`, `assets/shaders/baked.gdshader` | 층을 시차에 맞춰 놓고, 움직이는 것을 붙이고, 폭발 빛과 발밑 그림자를 얹는다. |

```
python tools/bake/bake.py shoot freight_lift_0 --res 0.5 --spp 0.35                  # 미리 보기, 20초쯤(셰이더를 고친 뒤 첫 번은 1분쯤)
python tools/bake/bake.py view  freight_lift_0 <그림.jpg> --cam "640,440;1270,386" --zoom 0.625
python tools/bake/bake.py shoot freight_lift_0 --only wall --spp 1.2                 # 본 해상도는 층을 나눠 굽는다
python tools/bake/bake.py pack  freight_lift_0                                       # 판을 만든 뒤 --import 를 한 번 돌린다
```

블렌더를 쓰지 않고 광선 추적기를 직접 만든 까닭은 세 가지다. 층마다 화소에서 광선을 쏘므로 앞의 물건에 가린 자리까지 온전한 그림이 나오고, 2600px 짜리 긴 방도 이음매 없이 이어지고, 등이 넓을 때의 부드러운 그림자와 튕긴 빛이 실시간 근사보다 정확하다.

비용은 이 방에서 재면 파일 2.1 MB, 그래픽 메모리 93 MB, 그리기 165번, 겹침 6.7배다(옛 그림은 158번에 5.0배). GPU 시간은 같은 빌드에서도 0.4ms 와 1.8ms 가 섞여 나오므로 다섯 번 재어 가운뎃값을 본다. 720p 에서 옛 그림은 0.53~0.58ms, 새 그림은 0.54~0.70ms 였다.

지킬 것:

1. 요원의 키(56px)와 바닥 윗면의 띠(59px)가 거의 겹친다. 바닥이 밝으면 다리가 묻히므로 `look.json`의 `shade`와 `knee`로 앞쪽을 가라앉힌다.
2. 밟는 끝은 칠의 색으로 알린다. 움직이는 발판은 앞 모서리 전체가 안전 노랑이고 양 끝에 노랑과 검정 빗금판이 있다. 움직이지 않는 바닥과 발판은 앞 모서리에 바랜 흰 칠을 두른다.
   노랑은 움직이는 것과 그 레일의 끝에만 쓴다. 두 칠에는 빛을 되쏘는 몫(`b.z`)을 섞어 등이 닿지 않는 데서도 읽히게 한다.
3. 밟을 수 없는 것에는 평평한 윗면을 보이지 않는다. 레일은 형강이 아니라 가는 봉 두 줄로 짓고, 봉과 난간은 빛을 먹는 검은색(`DULL`, `railing`의 `dull`)으로 둔다.
   형강을 검게만 칠한 것은 그래도 발판으로 읽혔다. 무릎 높이의 굵은 다리도 세우지 않는다. 등 바로 밑에 있는 보나 상자의 윗면은 `grease`로 검게 한다.
4. 벽 가까이에 달린 등의 빛줄기는 `beam`이 아니라 벽을 따라 움직이는 `beam_b`에 넣는다. 그러지 않으면 카메라가 움직일 때 빛 웅덩이와 어긋난다.
5. 도르래처럼 도는 것의 원점은 월드 자리가 아니라 그림에 보이는 자리(`_seen`)로 준다. 원근 때문에 몇 px 어긋나면 돌 때 흔들린다.
6. 칠과 콘크리트의 무늬는 2px 보다 잘게 넣지 않는다. 화소 하나짜리 무늬는 큰 화면에서 소금을 뿌린 것처럼 보인다.
7. 인물 뒤의 먼 풍경은 `look.json`의 `mist`로 아래로 갈수록 흐리고 어둡게 한다. 위에서 내려오는 빛줄기를 밝게 두고 아래를 가라앉혀야
   인물과 탄과 불꽃이 함께 산다. 이 방의 인물 띠(화면 y 110~520) 밝기 가운뎃값은 36~52로, 메시로 그린 방의 기준(26~40)보다 밝다.
8. 등이 깜빡이면 고인 빛도 함께 꺼져야 한다. 그 등만 뺀 그림을 작게 따로 구워(`off`) 꺼진 순간에만 덮는다.
9. 막 4와 막 5에는 Stage 의 `CanvasModulate`가 보랏빛을 얹는다. 회색이 탁해져서 이 방은 `white`의 초록을 7% 올려 구웠다. 다른 막의 방에는 그 값을 그대로 쓰지 않는다.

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
| `assets/shaders/interference.gdshader` | 라이벌의 눈 위에 얹는 화면 간섭. |
| `scripts/EnemyIcon.gd` | 지도와 도감에 나오는 적 그림. 싸울 때와 같은 몸을 잘라 보여 준다. |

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

### 3D 로 구운 인물 (견본)

요원과 정찰병은 환경 변수 `EOY_TEX=1` 을 주고 띄우면 3D 로 만들어 구운 부품으로 나온다. 주지 않으면 예전 그림이고 화면이 점 하나까지 같다. 스위치는 `scripts/gfx/TexLook.gd` 하나다. 뼈와 자세와 주인과의 약속은 위에 적은 그대로다. 겉모습만 바뀌며, 인물 하나가 그리기 호출 하나인 것도 같다.

| 파일 | 하는 일 |
|---|---|
| `tools/bake/actors.py` | 부품을 굽고 인물마다 그림 두 장으로 모은다. 부품 표(찍을 네모, 굽힌 각도)가 여기 있다. |
| `tools/bake/*_parts.gdshaderinc` | 부품의 모양과 재질을 거리 함수로 적는다. 손과 장화, 천과 쇠의 재질은 `human_parts`에 있어 사람형이 함께 쓴다. |
| `assets/baked/actors/` | 구운 그림. 바탕색, 굴곡, 광택, 구석 그늘만 있고 빛은 없다. |
| `scripts/gfx/BakedPainter.gd` | 부품을 뼈에 붙이는 붓. `ActorPainter`를 이어받아 번지는 빛과 계급장은 예전 방식으로 함께 그린다. |
| `assets/shaders/actor_baked.gdshader` | 방의 빛, 팔다리가 서로 드리우는 그늘, 폭발과 총구의 빛, 번쩍임과 정예와 황금을 맡는다. |
| `tools/bake/room_light.py`, `scripts/gfx/RoomLight.gd` | 방 그림에서 빛의 방향과 색을 80픽셀마다 재어 두고, 인물이 서 있는 자리의 값을 읽는다. |

새 인물을 굽는 순서는 이렇다.

1. `tools/bake/`에 부품 파일을 만든다. 부품마다 `#ifdef 이름` 아래에 `shape`(거리와 재질 번호)와 `paint`(색과 광택)를 적고, 치수는 그 인물의 리그와 같게 한다. `guard_parts.gdshaderinc`가 본보기다.
2. `actors.py`에 부품 표를 하나 만들고 `ACTORS`에 한 줄을 더한다. 무릎, 발목, 팔꿈치, 손목처럼 접히는 부품은 굽힌 각도마다 한 장씩 굽는다. 셰이더가 가장 가까운 장을 고르고 남은 각도만 비틀기 때문에 관절이 종이 인형처럼 꺾이지 않는다.
3. `python tools/bake/actors.py 이름 --draft`로 거칠게 구워 보며 고치고, 다 되면 `--draft` 없이 굽는다(20초 남짓). `--view 그림.png`는 구운 부품을 크게 늘어놓은 표다. 새 그림이 생겼으면 `--import`를 한 번 돌린다.
4. 리그에 `_sheet`(인물 이름), `_paint_baked`(뒤에 있는 것부터 부품 붙이기), `_dress_baked`(그늘을 드리우는 팔다리와 몸에 달린 등)를 더한다. `GuardRig.gd`에서는 셋을 합쳐 40줄쯤이다.

배경이 크게 바뀌면 `python tools/bake/room_light.py`를 다시 돌린다(1분 남짓). 돌리지 않으면 인물이 예전 방의 빛을 받는다.

크게 본 표가 마음에 들어도 2560x1440 화면에서 오린 그림과 폭발 옆에 선 그림을 함께 본다. 밝기 기준은 예전 그림과 같다. 다만 인물 표가 아니라 게임 안의 실제 크기에서 재고, 가운데 값만 보지 말고 가장 어두운 4분의 1과 다리를 따로 잰다. 구운 인물은 그늘이 깊어 가운데 값이 예전과 같아도 다리가 배경에 묻히기 쉽다. 정전된 방처럼 화면이 통째로 어두운 곳에서도 한 번 찍어 본다.

몸이 어두우면 옷 색이나 노출을 올리지 말고 `RoomLight.gd`의 채움빛(`BASE_FILL`)부터 올린다. 팔다리에 가려 주된 빛이 닿지 않는 곳까지 스며드는 약한 빛이다. 주된 빛과 같은 쪽에서 비스듬히 들어야 한다. 맞은편이나 정면에서 비추면 밝기는 올라도 주름의 그늘이 지워져 옷이 납작해진다. 붉은 옷처럼 색이 진한 천과 어두운 방에는 셰이더와 `follow`가 채움빛을 알아서 더 준다.
