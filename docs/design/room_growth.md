# 짧은 방 늘리기 (2026-12-30 시작)

사용자가 2026년 12월 29일 밤에 "전체적으로 너무 짧아서 순식간에 끝나버리는 맵들이 많다"고 했다.
이 문서는 어느 곳을 얼마나 늘리는지, 무엇을 넣는지, 어떤 차례로 만들고 검사하는지를 적는다.

## 1. 재 본 것

평소 봇이 한 곳을 지나는 데 걸린 시간(초)이다. 방이 여럿이면 더했다. 2026년 12월 29일 밤, 적의 체력을 올린 다음의 값이다.

| 막 | 짧은 곳 | 괜찮은 곳 |
| --- | --- | --- |
| 1 | parking_lot 18, back_alley 23, perimeter 25, sewers 31, rooftops 36 | pump_station 54, demolition_zone 60, watchtower 68, subway 77 |
| 2 | ward 24, testing_grounds 28, blackout 37 | checkpoint 59, gauntlet 81, substation 81, condenser 96, warehouse 100, cooling 109 |
| 3 | | server_hall 78, datacenter 80, control_corridor 84 |
| 4 | collapse 25, car_cover 48 | freight_lift 62, holdout 63, scanner_sweep 66, relay_station 106 |
| 5 | core_defense 38 | 탈출 네 길은 따로 본다 |

방 하나만 놓고 보면 가로로 긴 방 47개 가운데 37개가 멈추지 않고 달리면 15초 안에 끝난다. 그래도 방 셋이 이어진 곳은 합치면 80초가 넘으므로 방 하나짜리 곳을 먼저 늘린다.

목표는 막 1이 45~60초, 막 2와 3이 60~100초, 막 4와 5가 70~100초이다. 8월에 정한 목표(`pacing_expansion.md`)보다 막 2부터는 조금 짧게 잡았다. 그때는 적이 지금처럼 떼로 내려오지 않았다.

## 2. 무엇으로 늘리는가

달리기만 하는 길을 보태면 실패다. 닌텐도의 하야시다 고이치는 한 판을 네 컷 만화처럼 짠다고 했다. 배우고, 키우고, 한 번 뒤집고, 마무리한다.
우리 방에는 앞의 하나나 둘밖에 없었다. 그래서 모자란 단계를 넣는다.

1. 배우기: 그 방에서 쓸 것을 안전하게 한 번 만난다.
2. 키우기: 같은 것을 적이나 높이와 함께 만난다.
3. 뒤집기: 같은 것이 다른 뜻이 된다. 빼앗은 포탑이 떼를 막아 주거나, 엄폐물이던 것이 길이 된다.
4. 마무리: 그 방에서 가장 큰 싸움. 문이나 출구 앞에 둔다.

싸움과 싸움 사이에는 두세 걸음 쉬는 자리를 둔다. 뒤로 갈수록 세지게 한다.

## 3. 만드는 차례

외곽 진입로를 만들며 정한 차례다. 아래의 도구는 저장소에 있는 것만 적었다. Godot 은 늘 `tools/hidden_desktop.py` 를 거쳐 돈다.

1. `scripts/maps/Maps*.gd` 의 자료를 고친다. 있던 구간의 좌표는 되도록 그대로 두고 한 군데에 새 구간을 끼운다. 끼운 자리보다 오른쪽에 있던 것은 모두 같은 만큼 옮긴다.
2. 자료 밖에 좌표가 적힌 곳을 `grep` 으로 찾아 함께 옮긴다: `scripts/stage/StageSecrets.gd`, `scripts/VeilDialogue.gd`, `scripts/maps/MapsEscape.gd`, `scripts/maps/MapsHome.gd`, `scripts/maps/MapsTrial.gd`, `scripts/gfx/rooms/*.gd`, `scripts/gfx/RoomLightMap.gd`, `scripts/cut/*.gd`, `tools/RuleSmoke.gd`, `tools/night_play.py`, `tools/cut_play.py`.
3. 늘린 방의 떼는 자료의 `"rush"` 에 손으로 적는다. `python tools/rush_plan.py` 는 손으로 적힌 방을 건너뛴다. 싸움과 쉬는 자리의 차례를 사람이 정해야 방에 오르내림이 생긴다. 문 앞의 마지막 떼에는 `"gate": true` 를 적으면 문이 그 떼까지 센다.
4. `python tools/qa.py --only inv,rush --jobs 4` 로 배치를 먼저 확인한다. 배경은 배치가 통과한 다음에 굽는다(배치를 고치면 다시 구워야 한다).
5. 배경은 `tools/bake/rooms/<방>.gd` 이다. 거칠게 구워 본다: `python tools/bake/bake.py shoot <방> --res 0.5 --spp 0.2`(15~20초), `python tools/bake/bake.py view <방> <그림.jpg> --cam "640,360;1900,360;..."`. 카메라의 y 는 360 이 게임의 눈높이다.
6. 본 품질로 굽고 싣는다: `bake.py shoot <방>`(너비 5200에 82초), `bake.py pack <방>`(80초쯤), `python tools/bake/roomfile.py mark <방>`, 그리고 가져오기.
7. 봇으로 돈다: `python tools/fun_probe.py run <폴더> --only <방> --styles runner,camper,fighter --seeds 4 --hits`. 걸린 시간과 맞은 횟수를 고치기 전과 비교한다. 1초마다 맞는 횟수가 예전보다 크게 늘면 안 된다. 한 자리에 몰려 맞으면 그 자리를 고친다.
8. 봇이 하는 것을 필름으로 본다: `python tools/map_shots.py film <폴더> --only <방> --frames 3900 --every 48 --shards 1`.
9. 겹침 검사는 방 하나면 `--shards 1` 로 20초에 끝난다: `HELD=0 python tools/map_shots.py solid --only <방> --shards 1 --par 2 --check`(HELD 1과 2도).
10. 적과 경험치가 늘었으므로 막 하나를 마칠 때마다 레벨업 횟수를 `growth_system.md` 2절의 표와 비교한다.

### 만들며 걸린 것

- 먼 배경(`Night.gd` 의 하늘, 도시, 원통 창고, 굴뚝)은 방의 좌표가 아니라 카메라가 왼쪽 끝(640)에 있을 때의 화면 좌표로 적는다. 카메라가 100px 가면 38px 밀린다. 방의 3000 자리에 세우고 싶다고 3000을 적으면 끝내 화면에 나오지 않는다.
- 방의 배경 코드에 문법 오류가 있으면 굽는 도구는 `ValueError: max() iterable argument is empty` 라고만 말한다. 기록에서 `SCRIPT ERROR` 를 찾는다.
- 걷는 떼는 발판이 있으면 발판 위에 내린다. 좁은 발판 위에 넷이 몰려 서면 싸움이 답답해진다. 땅에서 싸우게 하려면 발판이 없는 자리를 적는다.
- 배전함은 포탑의 총알 줄에서 비켜 세운다. 배치 검사가 잡아 주지만, 발판 위에서 쏘는 총알 줄도 센다.
- 방해물(`hurdles`)을 싸움터 가운데에 두면 봇도 사람도 거기에 붙어 맞는다. 첫 방에서는 둘 가운데 하나를 뺐다.

## 4. 방마다의 계획

### 외곽 진입로 (route_back_alley, 막 1) 2800에서 5200으로

이 방이 맡을 일은 VEIL 과 처음 손을 맞추는 것이다. 골목에서 끝나던 방을 시설의 담장을 따라 난 길로 잇고, 초소와 하역장을 지나 시설의 문에서 마무리한다.

- 0~2040 골목. 경비가 어디를 보는지 읽는다(그대로).
- 2040~2480 담장의 첫 포탑과 배전함(그대로).
- 2480~3240 초소. 두 번째 포탑의 배전함은 초소와 포탑 사이의 기둥에 걸려 있다. 초소의 지붕 밑은 포탑이 보지 못하고, 거기에서 배전함까지 뛰어야 한다.
- 3240~4040 하역장. 빼앗은 포탑이 뒤를 봐 주는 가운데 큰 떼가 내려온다. 처마 위의 길은 구슬과 체력을, 아래의 길은 빠른 길을 준다.
- 4040~4960 문 앞. 경비 셋과 떼를 모두 쓰러뜨리면 문이 열린다. 출구는 5080.

끼우는 자리는 2480이고 2400px 을 넣었다. 벽이 앞으로 나오는 자리(E0 2600)와 출구(2680)가 2400px 오른쪽으로 간다.

만든 결과: 봇 26초에서 59초로 늘었다. 맞은 횟수는 7번에서 13.5번이라 1초마다 맞는 횟수는 0.27에서 0.23으로 조금 줄었다. 자료를 고치기 시작해서 검사를 마칠 때까지 50분쯤 걸렸고, 그 가운데 도구와 규칙을 새로 만든 시간이 절반이다.

나머지 방의 계획은 방을 만들 때마다 여기에 옮겨 적는다.
