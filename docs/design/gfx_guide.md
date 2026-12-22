# 새 배경 그리는 법

방마다 다른 그림을 메시로 그린다. 무엇을 그릴지(색, 빛, 대표 물건)는 `docs/design/art_direction.md`가 정하고, 이 문서는 어떻게 그리는지와 지켜야 할 약속을 적는다.

## 구조

| 파일 | 하는 일 |
|---|---|
| `scripts/gfx/RoomArt.gd` | 방을 계열 파일에 배정한다. 그리면 Stage가 예전 배경, 바닥, 발판, 벽 그림을 건너뛴다. |
| `scripts/gfx/RoomCtx.gd` | 방 정보. `c.layer(시차, 공기색, 안개)`로 붓을 만들고 `c.span(시차)`로 화면에 보일 수 있는 범위를 얻는다. `c.rng`는 방마다 고정된 난수다. |
| `scripts/gfx/MeshPainter.gd` | 붓. 사각형, 그라디언트, 다각형, 선, 전선, 빛, 글씨를 메시 한 장에 모은다. |
| `scripts/gfx/BackdropProps.gd` | 소품. 배관, 덕트, 트러스, 벽, 문, 창, 등, 상자, 선반, 서버, 탱크, 표지판 등. 두 계열 이상이 쓸 것만 넣는다. |
| `scripts/gfx/MachineProps.gd` | 큰 설비와 탈것. 환풍기, 펌프, 변압기, 배전반, 조작대, 화면 벽, 뒤쪽 통로, 계단, 크레인, 투광등, 카메라, 철탑, 접시 안테나, 차 등. |
| `scripts/gfx/TerrainSkin.gd` | 바닥, 발판, 끝벽. 밟는 윗면의 밝은 선은 여기서만 그린다. |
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

## 층 순서

| 이름 | z | 내용 |
|---|---|---|
| ArtSky 또는 ArtFar | -20 | 먼 층. 시차 1.0에서 0.3까지 한 메시에 먼 것부터 그린다. |
| ArtWall | -13 또는 -12 | 가까운 벽과 벽에 붙은 물건. 시차 0. |
| ArtProps | -11 | 벽 앞 물건, 등. 시차 0. |
| ArtGround | 0 | 바닥, 발판, 끝벽. 시차 0. |
| ArtFront | 12 | 화면 맨 아래에 걸치는 어두운 앞쪽 실루엣. 시차 -0.15에서 -0.3. 바닥선(gy)보다 100 이상 아래에만 둔다. |

가로 맵에서 카메라는 바닥이 y = gy, 화면 아래 끝이 gy + 200이다. 뛰면 위로 200쯤 올라가므로 y = -260까지 비지 않게 그린다. 세로 맵은 월드 전체 높이를 채운다.

## 약속

1. 밟을 수 있는 것에만 `TerrainSkin.lip`의 밝은 윗선이 있다. 배경 물건의 윗면을 그 밝기로 그리지 않는다.
2. 발판 판정은 `pos`가 중심, 높이 24, 윗면이 `pos.y - 12`다. 발판은 통과할 수 있으므로 받침은 뒤가 비쳐 보이거나(비계, 까치발) 어둡게 그린다. 바닥과 발판을 빠뜨리면 밟는 자리가 안 보인다. 레이아웃의 `platforms`를 전부 그린다.
3. 레이아웃의 다른 장치(셔터, 컨베이어, 증기구, 대피 칸, 부서지는 엄폐물 등)는 Stage가 그린다. 배경이 그 자리에 비슷한 물건을 그려 헷갈리게 하지 않는다. 장치 좌표를 읽어 주변을 맞춰 그리는 것은 좋다.
4. 전역 난수(`randf`, `randi`, `shuffle`)를 쓰지 않는다. `c.rng`만 쓴다. 봇 플레이 재현이 깨진다.
5. 같은 간격의 세로줄을 만들지 않는다. 기둥, 판 이음매, 창살 묶음은 폭과 간격을 섞는다.
6. 등(빛)은 물건이 있는 자리에서 나온다. 빛줄기만 떠 있지 않게 한다. 노드와 트윈을 만들지 않는다. 방 그림은 메시로만 저장되어 다시 시도할 때 그대로 붙으므로, 직접 만든 노드는 두 번째부터 사라진다.
7. 신호색(시안 표식, 라이벌 보라, 위험 빨강과 주황, 탄 노랑, 대시 하늘색, 경험치 초록)을 배경의 큰 면적에 쓰지 않는다.
8. 글씨는 `p.text(자리, 글, 크기, 색, 정렬, 자간, 굵기, 벗겨짐)`으로 쓴다. 벽에 칠한 글씨는 벗겨짐을 0.35~0.75로, 간판과 표지는 0으로 둔다. 글씨를 쓸 때마다 메시가 한 번 끊기므로 한 층에 열 개까지만 쓰고, 이어서 쓰는 글씨는 붙여서 부른다. 화면 속 글씨는 예전 배경에 있던 문구를 그대로 옮긴다. 가운데 점은 줄을 나눠 없앤다. 새 한국어 문장을 지어내지 않는다. 숫자와 기호(구역 번호)는 괜찮다.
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
