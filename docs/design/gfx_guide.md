# 새 배경 그리는 법

방마다 다른 그림을 메시로 그린다. 무엇을 그릴지(색, 빛, 대표 물건)는 `docs/design/art_direction.md`가 정하고, 이 문서는 어떻게 그리는지와 지켜야 할 약속을 적는다.

## 구조

| 파일 | 하는 일 |
|---|---|
| `scripts/gfx/RoomArt.gd` | 방을 계열 파일에 배정한다. 그리면 Stage가 예전 배경, 바닥, 발판, 벽 그림을 건너뛴다. |
| `scripts/gfx/RoomCtx.gd` | 방 정보. `c.layer(시차, 공기색, 안개)`로 붓을 만들고 `c.span(시차)`로 화면에 보일 수 있는 범위를 얻는다. `c.rng`는 방마다 고정된 난수다. |
| `scripts/gfx/MeshPainter.gd` | 붓. 사각형, 그라디언트, 다각형, 선, 전선, 빛, 글씨를 메시 한 장에 모은다. |
| `scripts/gfx/BackdropProps.gd` | 소품. 배관, 덕트, 트러스, 벽, 문, 창, 등, 상자, 선반, 서버, 탱크, 표지판 등. 두 계열 이상이 쓸 것만 넣는다. |
| `scripts/gfx/TerrainSkin.gd` | 바닥, 발판, 끝벽. 밟는 윗면의 밝은 선은 여기서만 그린다. |
| `scripts/gfx/SkyKit.gd` | 바깥 맵의 하늘, 구름, 먼 도시, SILO-7 단지. |
| `scripts/gfx/StageProps.gd` | 플레이에 쓰는 물건(출구 문). 출구 문은 자동으로 그려지니 방 그림에서 또 그리지 않는다. |
| `scripts/gfx/rooms/*.gd` | 계열별 방 그림. `build(c)`가 방을 알아보면 그리고 `true`를 돌려준다. |

본보기는 `rooms/Outskirts.gd`의 `back_alley`(가로), `rooftops`(세로), `rooms/Servers.gd`의 `main_hall`(실내)이다. 새 방을 그리기 전에 이 셋을 먼저 읽는다.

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
6. 등(빛)은 물건이 있는 자리에서 나온다. 빛줄기만 떠 있지 않게 한다. 깜빡임은 `begin_light(MeshPainter.PULSE 또는 LED 또는 FAULTY, 위상)`만 쓴다. 노드와 트윈을 만들지 않는다.
7. 신호색(시안 표식, 라이벌 보라, 위험 빨강과 주황, 탄 노랑, 대시 하늘색, 경험치 초록)을 배경의 큰 면적에 쓰지 않는다.
8. 화면 속 글씨는 예전 배경에 있던 문구를 그대로 옮긴다. 가운데 점은 줄을 나눠 없앤다. 새 한국어 문장을 지어내지 않는다. 숫자와 기호(구역 번호)는 괜찮다.
9. 인물이 움직이는 띠(바닥에서 위로 150, 발판 위 100)는 가장 차분하게 둔다. 작은 무늬를 몰아넣지 않는다.
10. 단품으로 띄엄띄엄 놓인 상자는 부술 수 있는 물건으로, 높이가 제각각인 서버는 밤 빌딩으로 읽힌다(이미 지적된 것). 상자는 무리 지어 어둡게, 서버는 같은 높이로 붙여 세운다.

## 예산과 확인

- 만드는 시간 60 ms(데스크톱, `ART_TIME=1`), 삼각형 8만 개, 겹쳐 칠한 면적 7배 이하. 작은 불빛이 많으면 `glow` 대신 `glint`를 쓴다. 화면 전체를 덮는 반투명 층은 세 장까지만.
- 창이 뜨는 실행은 반드시 `tools/hidden_desktop.py`나 `tools/map_shots.py`로만 한다. 직접 띄우면 사용자 화면 위에 창이 뜬다.

```
python tools/hidden_desktop.py --timeout 100 -- --headless --path . --import
python tools/map_shots.py run <폴더> --only route_back_alley,route_server_hall:1 --shards 2 --no-hud
python tools/map_shots.py run <폴더> --only route_server_hall:1 --shards 1 --act 4        # 라이벌 색조
python tools/map_shots.py perf <파일.json> --only route_back_alley --shards 1
```
