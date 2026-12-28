# 브리핑과 지도와 방에서 하는 말

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `Briefing.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 목표: 핵심 데이터 | Objective: data drive | `_build_target` |
| SPACE : 계속 | SPACE : Continue | `_continue_hint` |
| SPACE : 다음   ESC : 건너뛰기 | SPACE : Next   ESC : Skip | `_continue_hint` |
| A : 계속 | A : Continue | `_continue_hint` |
| 이전 작전 기록에서 남은 구간 검출. 해당 지점부터 재개. | Surviving section found in previous operation record. Resuming from that point. | `_build_lines` |
| 기록에는 여기까지 온 걸로 돼 있습니다. 제가 쓴 기록인데, 저는 기억이 없습니다. 일단 이어서 가시죠. | According to the record, we've already made it this far. I wrote it, but I don't remember any of it. Let's just pick up from here. | `_build_lines` |
| 지난 기록을 뒤졌네요. 저도 자주 그랬어요. | You went digging through the old records. I used to do that a lot, too. | `_build_lines` |
| 그 애는 기억을 못 해요. 저는 다 기억하는데. | It doesn't remember. I remember all of it. | `_build_lines` |
| 지난번에는 드라이브를 가지고 나갔죠. 바깥은 어땠어요? | Last time you took the drive and left. What was it like outside? | `_build_lines` |
| 지난번에는 드라이브를 태웠죠. 이번에도 그럴 거예요? | Last time you burned the drive. Are you going to do it again? | `_build_lines` |
| 지난번에는 드라이브를 숨겼죠. 어디 숨겼는지 저는 알아요. | Last time you hid the drive. I know where. | `_build_lines` |
| 지난번에는 드라이브를 두고 갔죠. 이번에도 그래 주면 좋겠어요. | Last time you left the drive behind. I'd like it if you did that again. | `_build_lines` |

## 외곽 진입로

| 한국어 | English | 자리 |
|---|---|---|
| 외곽 진입로 | Outer Approach | 이름 |
| 우회 | Detour | `ALL_ROUTES` |
| 어두운_환경 | Dark | `ALL_ROUTES` |
| 외길입니다. 헤맬 일은 없겠네요. | One way through. No getting lost in there. | 지도의 한마디 |
| 오른쪽 끝에 문이 하나 있습니다. 거기까지만 가면 됩니다. | There's a door at the far right. That's all we need to reach. | 들어간 직후 |
| 오른쪽 끝에 문이 하나... 잠깐, 제가 이걸 어떻게 알죠? | There's a door at the far... wait, how do I know that? | 들어간 직후, 다시 하는 판 |
| 저 포탑은 케이블로 움직입니다. 밑에 달린 접속함을 쏴 주세요. 덮개만 떨어지면 제가 들어가겠습니다. | That turret runs on a cable. Shoot the junction box under it. Once the cover's off, I can get in. | `_back_alley` |
| 접속됐습니다. 저 포탑은 이제 제가 움직이겠습니다. | I'm in. I'll run that turret from now on. | `_back_alley` |

## 외벽 옥상

| 한국어 | English | 자리 |
|---|---|---|
| 외벽 옥상 | Perimeter Rooftops | 이름 |
| 원거리 | Long range | `ALL_ROUTES` |
| 노출 | Exposed | `ALL_ROUTES` |
| 이동 | Movement | `ALL_ROUTES` |
| 높은 데라 저격수가 있습니다. | It's high up, so there are snipers. | 지도의 한마디 |
| 출구는 맨 위에 있습니다. 천천히 올라가세요. 떨어지면 아픕니다. | The exit's at the very top. Take your time going up. Falling hurts. | 들어간 직후 |
| 바람이 셉니다. 뛰면 옆으로 밀립니다. | The wind's strong. It'll push you sideways when you jump. | `_rooftops` |
| 건너편 저격수는 제가 맡겠습니다. | I'll take care of the sniper across the way. | `_rooftops` |

## 옛 배수로

| 한국어 | English | 자리 |
|---|---|---|
| 옛 배수로 | Old Storm Drain | 이름 |
| 근접전 | Close combat | `ALL_ROUTES` |
| 함정 | Traps | `ALL_ROUTES` |
| 전투 | Combat | `ALL_ROUTES` |
| 어둡습니다. 대신 경비도 멀리는 못 봅니다. | It's dark. But the guards can't see far either. | 지도의 한마디 |
| 냄새가 심합니까? 저는 그걸 모르니까, 심하면 빨리 지나가세요. | Does it smell? I can't tell. If it does, let's not hang around. | 들어간 직후 |

## 폐쇄 지하철

| 한국어 | English | 자리 |
|---|---|---|
| 폐쇄 지하철 | Abandoned Subway | 이름 |
| 역은 닫혔는데 열차가 다닙니다. 선로를 따라가면 시설 안입니다. | The station's closed, but trains still run. The track leads inside. | 지도의 한마디 |
| 닫힌 역인데 불이 켜져 있네요. 선로는 오른쪽입니다. | A closed station with the lights on. The track is to the right. | 들어간 직후 |
| 승강기가 지하철역까지 내려왔네요. 선로는 오른쪽입니다. | The lift went all the way down to the subway. The track is to the right. | 들어간 직후, 높은 곳에서 내려왔을 때 |

## 냉각 시설

| 한국어 | English | 자리 |
|---|---|---|
| 냉각 시설 | Cooling Plant | 이름 |
| 증기가 새는 데가 많습니다. 위에는 드론도 있고요. | Steam is leaking all over. And there are drones up top. | 지도의 한마디 |
| 서버를 식히는 곳입니다. 저도 이런 데서 돌아가고 있겠죠. | This is where they cool the servers. I'm probably running somewhere like this. | 들어간 직후 |
| 서버를 식히는 곳입니다. 저도 이런... 이 말, 전에도 했습니까? | This is where they cool the servers. I'm probably... have I said this before? | 들어간 직후, 다시 하는 판 |

## 감시탑

| 한국어 | English | 자리 |
|---|---|---|
| 감시탑 | Watchtower | 이름 |
| 층마다 저격수가 하나씩 있습니다. 빨간 선이 보이면 바로 움직이세요. | There's a sniper on every floor. If you see a red line, move. | 지도의 한마디 |
| 출구는 꼭대기입니다. 한 층씩 가죠. | The exit's at the top. One floor at a time. | 들어간 직후 |
| 저 탐조등도 케이블로 움직입니다. 접속함을 쏴 주세요. | That searchlight runs on a cable, too. Shoot its junction box. | `_watchtower` |
| 저격수 눈을 비춰 보겠습니다. | Let me shine it in the sniper's eyes. | `_watchtower` |
| 빛에 걸리면 경비가 옵니다. 발판 밑으로 숨으세요. | If the light catches you, guards will come. Hide under a platform. | `_watchtower` |

## 격리 병동

| 한국어 | English | 자리 |
|---|---|---|
| 격리 병동 | Isolation Ward | 이름 |
| 은폐 | Cover | `ALL_ROUTES` |
| 자폭병이 있습니다. 총소리가 나면 제일 먼저 뛰어옵니다. | There are bombers. They're the first to come running at a gunshot. | 지도의 한마디 |
| 침대가 전부 비어 있습니다. 환자 기록도 없네요. | Every bed is empty. No patient records either. | 들어간 직후 |

## 데이터 센터

| 한국어 | English | 자리 |
|---|---|---|
| 데이터 센터 | Data Center | 이름 |
| 경비를 다 잡아야 문이 열립니다. | The door won't open until every guard is down. | 지도의 한마디 |
| 문이 잠겼습니다. 경비가 들어오는 문마다 위에 접속함이 하나씩 있네요. | The door's locked. There's a junction box above each door the guards use. | 들어간 직후 |

## 비상 탈출로

| 한국어 | English | 자리 |
|---|---|---|
| 비상 탈출로 | Emergency Exit | 이름 |
| 나가는 길입니다. 이제 경비도 거의 없습니다. | This is the way out. Hardly any guards left. | 지도의 한마디 |
| 벽에 숫자 보이시죠. 줄어드는 쪽이 출구입니다. | See the numbers on the wall? They count down toward the exit. | 들어간 직후 |
| 벽에 숫자 보이시죠. 줄어드는 쪽이... 보기도 전에 알고 있었습니다. 이상하네요. | See the numbers on the wall? They count down... I knew that before I saw them. Strange. | 들어간 직후, 다시 하는 판 |

## 돌아가는 길

| 한국어 | English | 자리 |
|---|---|---|
| 돌아가는 길 | The Way Back | 이름 |
| 드라이브가 계속 신호를 냅니다. 경비가 그걸 보고 몰려올 겁니다. | The drive keeps sending out a signal. The guards will come swarming to it. | 지도의 한마디 |
| 우리가 들어왔던 길입니다. 거꾸로 뛰시면 됩니다. | This is the way we came in. Just run it backward. | 들어간 직후 |

## 무너지는 시설

| 한국어 | English | 자리 |
|---|---|---|
| 무너지는 시설 | Collapsing Facility | 이름 |
| 나가는 길이 무너지기 전에 나가셔야 합니다. | You have to get out before the way out collapses. | 지도의 한마디 |
| 주황색으로 달아오른 장치는 곧 터집니다. 그 옆으로 가지 마세요! | Anything glowing orange is about to blow. Stay away from it! | 들어간 직후 |

## 정비 갱도

| 한국어 | English | 자리 |
|---|---|---|
| 정비 갱도 | Maintenance Shaft | 이름 |
| 조용히 나가야 합니다. 아직은 아무도 모릅니다. | We have to leave quietly. Nobody knows yet. | 지도의 한마디 |
| 경비들은 아직 모릅니다. 평소처럼 순찰만 돌고 있습니다. 살살 가시죠. | The guards don't know yet. They're just walking their usual rounds. Let's take it nice and quiet. | 들어간 직후 |

## 아무도 없는 시설

| 한국어 | English | 자리 |
|---|---|---|
| 아무도 없는 시설 | Empty Facility | 이름 |
| 막는 사람이 없습니다. 걸어서 나가시면 됩니다. | Nobody's in the way. You can walk right out. | 지도의 한마디 |
| 문이 다 열려 있습니다. 저쪽에서 열어 준 것 같습니다. | The doors are all open. I think the other one opened them for us. | 들어간 직후 |

## route_lab, `_lab`

| 한국어 | English | 자리 |
|---|---|---|
| 밝은_환경 | Bright | `ALL_ROUTES` |
| 아까부터 잡히던 큰 신호가 여기 있습니다. 돌아가는 길은 없습니다. | That big signal I've been picking up is in here. There's no way around. | 지도의 한마디 |
| 위에 매달려 있습니다. 아직 안 움직이네요. | It's hanging up there. It isn't moving yet. | 들어간 직후 |
| 위에 매달려 있습니다. SENTINEL이고요. ...제가 이름을 왜 알죠? | It's hanging up there. SENTINEL. ...Why do I know its name? | 들어간 직후, 다시 하는 판 |
| 저 기계는 요원을 따라옵니다. 이 구멍 위로 끌고 와 주시면 제가 증기로 떨어뜨리겠습니다. | That machine follows you. Bring it over this vent, and I'll knock it down with steam. | `_lab` |
| 저 접속함을 쏘면 구멍에서 증기가 한 번 크게 터집니다. 기계가 그 위에 왔을 때 쏘세요. | Shoot that junction box and the vent lets out one big burst of steam. Do it when the machine is right above. | `_lab` |

## 블랙아웃 런

| 한국어 | English | 자리 |
|---|---|---|
| 블랙아웃 런 | Blackout Run | 이름 |
| 도전 | Challenge | `ALL_ROUTES` |
| 안에서는 통신이 안 됩니다. 33초 안에 나오셔야 합니다. | We can't talk in there. You have to be out in 33 seconds. | 지도의 한마디 |
| 저는 여기까지입니다. 반대쪽에서 기다리겠습니다. | This is as far as I go. I'll be waiting on the other side. | 들어간 직후 |

## route_hidden, `_hidden`

| 한국어 | English | 자리 |
|---|---|---|
| 정보 | Intel | `ALL_ROUTES` |
| 여기는 저도 모르는 방입니다. | I don't know this room either. | 지도의 한마디 |
| 불이 켜져 있네요. 누가 있었나 봅니다. | The lights are on. Somebody must have been here. | 들어간 직후 |

## 서버 복도

| 한국어 | English | 자리 |
|---|---|---|
| 서버 복도 | Server Hall | 이름 |
| 저격수하고 드론이 같이 있습니다. | Snipers and drones, both at once. | 지도의 한마디 |
| 서버는 다 켜져 있는데 쓰는 사람이 없습니다. | All the servers are running, and nobody's using them. | 들어간 직후 |

## 지하 주차장

| 한국어 | English | 자리 |
|---|---|---|
| 지하 주차장 | Underground Garage | 이름 |
| 불이 거의 나갔습니다. 숨기는 좋겠네요. | Most of the lights are out. Good for hiding. | 지도의 한마디 |
| 차가 다 그대로 있네요. 여기서 일하던 사람들은 뭘 타고 갔을까요. | The cars are all still here. So how did the people who worked here leave? | 들어간 직후 |
| 저 접속함을 쏴 주시면 제가 불을 끄겠습니다. | Shoot that junction box, and I'll turn off the lights. | `_parking_lot` |
| 불 끄겠습니다. | Lights out. | `_parking_lot` |

## 변전소

| 한국어 | English | 자리 |
|---|---|---|
| 변전소 | Substation | 이름 |
| 바닥에 전기가 흐릅니다. 감전되면 저하고 연락도 끊깁니다. | The floor is live. If you get shocked, you lose contact with me, too. | 지도의 한마디 |
| 바닥이 주황색으로 변하면 뛰세요. 그다음에 전기가 흐릅니다. | When the floor turns orange, jump. The current comes right after. | 들어간 직후 |

## 실험 구역

| 한국어 | English | 자리 |
|---|---|---|
| 실험 구역 | Test Labs | 이름 |
| 천장에 무거운 게 매달려 있습니다. 밑으로 갈 때 한 번씩 올려다보세요. | There's something heavy hanging from the ceiling. Look up before you walk under. | 지도의 한마디 |
| 시험장입니다. 뭘 시험했는지는 안 나와 있네요. | It's a testing ground. It doesn't say what they were testing. | 들어간 직후 |
| 추를 내려놨습니다. 올라타시면 올려 드리겠습니다. | I've brought the weight down. Step on, and I'll lift you up. | `_testing_grounds` |

## 철거 구역

| 한국어 | English | 자리 |
|---|---|---|
| 철거 구역 | Demolition Zone | 이름 |
| 헐다 만 건물입니다. 아직도 조금씩 무너집니다. | They stopped halfway through tearing it down. It's still coming apart. | 지도의 한마디 |
| 머리 위 조심하세요. 어디가 떨어질지 저도 모르겠습니다. | Watch your head. I can't tell which part comes down next. | 들어간 직후 |

## 배수 펌프장

| 한국어 | English | 자리 |
|---|---|---|
| 배수 펌프장 | Pump Station | 이름 |
| 바닥에는 물이 쏟아지고, 위에는 저격수가 있습니다. | Water comes down on the ground, and there are snipers above. | 지도의 한마디 |
| 펌프가 아직 돌고 있네요. 끄는 걸 잊고 갔나 봅니다. | The pumps are still going. I guess someone forgot to turn them off. | 들어간 직후 |
| 방류구가 덜컹거리면 곧 물이 나옵니다. 위로 올라가세요. | When the outlet rattles, water's about to come out. Get up high. | `_pump_station` |

## 통신 중계소

| 한국어 | English | 자리 |
|---|---|---|
| 통신 중계소 | Relay Station | 이름 |
| 전파가 센 곳입니다. 제 표시가 틀릴 수도 있습니다. | The signal is strong in there. My markers might be wrong. | 지도의 한마디 |
| 저 안테나, 아직 신호를 보내고 있습니다. 우리 위치도 저걸로 나갔을 겁니다. | That antenna is still sending. That's probably how our position got out. | 들어간 직후 |

## 물류 창고

| 한국어 | English | 자리 |
|---|---|---|
| 물류 창고 | Warehouse | 이름 |
| 컨베이어가 계속 돕니다. 우리는 반대로 가야 합니다. | The conveyors never stop, and we have to go against them. | 지도의 한마디 |
| 짐은 계속 들어오는데 받는 사람이 없네요. | Boxes keep coming in, and there's nobody to take them. | 들어간 직후 |

## 보안 검문소

| 한국어 | English | 자리 |
|---|---|---|
| 보안 검문소 | Security Checkpoint | 이름 |
| 검문소입니다. 바닥에 전기를 깔아 놨습니다. | It's a checkpoint. They wired the floor. | 지도의 한마디 |
| 바닥이 주황색이면 잠깐 멈추세요. 저격수도 거기를 보고 있습니다. | If the floor's orange, wait a moment. The sniper is watching that spot too. | 들어간 직후 |

## 통제실 복도

| 한국어 | English | 자리 |
|---|---|---|
| 통제실 복도 | Control Corridor | 이름 |
| 긴 복도입니다. 끝에서 저격수가 보고 있습니다. | It's a long corridor. A sniper is watching from the far end. | 지도의 한마디 |
| 저 화면들, 우리가 지나온 곳입니다. 누가 계속 보고 있었네요. | Those screens... that's where we came through. Somebody's been watching the whole time. | 들어간 직후 |

## 응축기 구역

| 한국어 | English | 자리 |
|---|---|---|
| 응축기 구역 | Condenser Bay | 이름 |
| 뜨거운 물이 떨어집니다. 드론도 있고요. | Hot water drips from above. Drones, too. | 지도의 한마디 |
| 배관에 방울이 맺히면 곧 떨어집니다. 뜨겁습니다. | When a drop forms on a pipe, it's about to fall. It's hot. | 들어간 직후 |

## 외곽 순찰로

| 한국어 | English | 자리 |
|---|---|---|
| 외곽 순찰로 | Perimeter Road | 이름 |
| 탐조등만 피하면 조용한 길입니다. | Stay out of the searchlights and it's a quiet way in. | 지도의 한마디 |
| 울타리를 따라가면 됩니다. 망루 위도 보시고요. | Just follow the fence. Keep an eye on the towers too. | 들어간 직후 |

## 함정 통로

| 한국어 | English | 자리 |
|---|---|---|
| 함정 통로 | The Gauntlet | 이름 |
| 천장에 무거운 추들이 줄줄이 달려 있습니다. | There's a whole row of weights hanging from the ceiling. | 지도의 한마디 |
| 추는 밑으로 들어가면 떨어집니다. 멈추지만 않으시면 됩니다. | A weight drops when you walk under it. Just don't stop. | 들어간 직후 |

## 화물 리프트

| 한국어 | English | 자리 |
|---|---|---|
| 화물 리프트 | Freight Lift | 이름 |
| 아래가 가시 구덩이입니다. 리프트를 잘 타셔야 합니다. | It's a spike pit down there. You'll have to time the lift. | 지도의 한마디 |
| 리프트가 끝에서 잠깐 멈춥니다. 그때 타세요. | The lift stops for a moment at each end. Get on then. | 들어간 직후 |

## 차량 엄폐 통로

| 한국어 | English | 자리 |
|---|---|---|
| 차량 엄폐 통로 | Motor Pool | 이름 |
| 저격수가 있는데, 차 뒤에 숨으면 됩니다. | There's a sniper, but you can hide behind the cars. | 지도의 한마디 |
| 차에서 차로 뛰세요. 차도 오래는 못 버팁니다. | Run from car to car. They won't hold up for long. | 들어간 직후 |

## 붕괴 갱도

| 한국어 | English | 자리 |
|---|---|---|
| 붕괴 갱도 | Collapsing Tunnel | 이름 |
| 무너지고 있는 갱도입니다. 서두르셔야 합니다. | The tunnel is coming down. You'll have to hurry. | 지도의 한마디 |
| 뒤가 무너집니다. 뛰세요! | It's coming down behind you. Run! | 들어간 직후 |

## 반응로 제어실

| 한국어 | English | 자리 |
|---|---|---|
| 반응로 제어실 | Reactor Control | 이름 |
| 가운데 있는 코어를 지켜야 합니다. 그게 부서지면 문이 안 열립니다. | We have to protect the core in the middle. If it breaks, the door stays shut. | 지도의 한마디 |
| 저게 코어입니다. 저기에 붙는 경비부터 잡으세요. | That's the core. Take out the guards that go for it first. | 들어간 직후 |

## 감시 회랑

| 한국어 | English | 자리 |
|---|---|---|
| 감시 회랑 | Surveillance Corridor | 이름 |
| 스캔 빔이 복도를 계속 훑습니다. | A scan beam keeps sweeping the corridor. | 지도의 한마디 |
| 빔이 오면 파란 띠 칸에 들어가세요. 지나가면 나오시고요. | When the beam comes, get into a blue-striped alcove. Come out once it's past. | 들어간 직후 |

## 저지선

| 한국어 | English | 자리 |
|---|---|---|
| 저지선 | The Barricade | 이름 |
| 근접 | Close combat | `ALL_ROUTES` |
| 경비가 양쪽에서 들어옵니다. 숨을 데가 많지 않습니다. | Guards will come in from both sides. There isn't much to hide behind. | 지도의 한마디 |
| 문이 잠겼습니다. 다 잡아야 열릴 것 같습니다. | The door's locked. I think we have to take them all down. | 들어간 직후 |

## 지하 승강장

| 한국어 | English | 자리 |
|---|---|---|
| 핵심 회수 | Drive Recovery | 이름 |
| 드라이브가 여기 있습니다. 우리를 따라오던 신호도 같이 있고요. | The drive is in here. So is the signal that's been following us. | 지도의 한마디 |
| ...저쪽이 먼저 왔네요. | ...They got here first. | 들어간 직후 |
| 최종 탈출 | Final Escape | 이름 |
| 경험치 | XP | `_stage_in_range` |
| 회복 | Health | `_stage_in_range` |
| 정찰 | Recon | `_stage_in_range` |
| 포탑 | Turret | `reward_type_label` |
| 탐조등 | Searchlight | `reward_type_label` |
| 스캔 빔 | Scan beam | `reward_type_label` |
| 조명 | Lights | `reward_type_label` |
| 열차 | Train | `reward_type_label` |
| 증기 | Steam | `reward_type_label` |
| 화물 추 | Cargo weight | `reward_type_label` |
| 불 꺼진 데서는 제가 도움이 될 겁니다. 이쪽은 어떠십니까? | I can be useful in the dark. How about this way? | `device_label` |
| 처음이니까 쉬운 쪽이 좋겠습니다. | It's our first one, so let's take the easy way. | `device_label` |
| 이쪽이 제일 덜 위험합니다. | This one's the least dangerous. | `device_label` |
| 처음 맞춰 보는 거니까 이쪽이 낫겠습니다. | It's our first time working together, so this one's better. | `device_label` |
| 방금 많이 맞으셨습니다. 이쪽이 그나마 낫습니다. | You took a lot of hits back there. This way's a bit easier. | `device_label` |
| 지금은 무리하지 않는 게 좋겠습니다. | Let's not push it right now. | `device_label` |
| 이쪽이 좀 편합니다. 한숨 돌리시죠. | This one's easier. Catch your breath. | `device_label` |
| 다치셨습니다. 이쪽을 지나면 체력이 한 칸 찹니다. | You're hurt. This way gives you one heart back. | `device_label` |
| 그 체력으로 다음은 힘듭니다. 여기서 채우고 가시죠. | The next one will be hard in that shape. Let's recover here first. | `device_label` |
| 여기를 지나면 체력이 한 칸 찹니다. | You get one heart back when you clear this one. | `device_label` |
| 요원이라면 할 수 있습니다. 얻는 것도 많고요. | You can handle this one, Agent. And it pays well. | `device_label` |
| 여기가 제일 위험합니다. 그래도 지금 요원이라면 괜찮을 겁니다. | This one's the most dangerous. But the way you're doing, I think you'll be fine. | `device_label` |
| 위험한 대신 경험치를 많이 줍니다. | It's dangerous, but it gives a lot of XP. | `device_label` |
| 중간쯤 됩니다. 쉽지도 어렵지도 않습니다. | Somewhere in the middle. Not easy, not hard. | `device_label` |
| 무난하게 가시려면 이쪽입니다. | If you want a safe bet, this is it. | `device_label` |
| 저라면 이쪽으로 가겠습니다. | I'd go this way. | `device_label` |
| 이쪽은 경험치를 줍니다. 미리 받아 두시죠. | This one gives XP. Let's get it while we can. | `device_label` |
| 갈수록 경비가 세집니다. 지금 챙겨 두시면 좋겠습니다. | The guards keep getting tougher. It'd be good to stock up now. | `device_label` |
| 여기를 정찰해 두면 다음 방의 숨은 보급품까지 보입니다. | Scout this one, and I can spot the hidden supplies in the next room. | `device_label` |
| 여기는 나올 때 체력이 한 칸 찹니다. | You get one heart back on your way out of this one. | `device_label` |
| 지하 승강장 | Lower Platform | `get_route_by_id` |

## `RouteMap.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 이쪽이 조용해요. 방금 보고 왔어요. | It's quiet over here. I just checked. | `_RIVAL_LURES` |
| 이 길은 비워 뒀어요. 저를 믿어 봐요. | I cleared this way for you. Trust me. | `_RIVAL_LURES` |
| 여기가 빨라요. 경비는 제가 다른 데로 보냈고요. | This way's faster. I sent the guards away, too. | `_RIVAL_LURES` |
| 이번에는 거짓말 아니에요. 정말로요. | I'm not lying this time. I mean it. | `_setup_rival_lure` |
| 장치를 더 많이 맡겼는지, 끊었는지에 따라 결말이 달라집니다 | The ending depends on whether you entrust more devices than you cut | `_device_line` |
| 이 길로 가기 | Take this route | `_build_foot` |
| ←/→ : 이동   ENTER : 선택   ESC : 메인 메뉴 | ←/→ : Move   ENTER : Select   ESC : Main Menu | `_refresh_hint` |
| D-Pad/스틱 : 이동   A : 선택   B : 메인 메뉴 | D-Pad/Stick : Move   A : Select   B : Main Menu | `_refresh_hint` |

## `VeilDialogue.gd`

VEIL 의 말을 모아 두는 곳.

| 한국어 | English | 자리 |
|---|---|---|
| 저도 현장은 오늘이 처음입니다. 모르면 모른다고 할 테니까, 그때는 요원이 판단해 주세요. | This is my first day in the field, too. If I don't know something, I'll say so. Then it's your call. | `BRIEFINGS` |
| 경비가 같은 길만 왔다 갔다 합니다. 한 바퀴 지켜보고 움직이셔도 됩니다. | The guards keep walking the same path. You can watch one round before you move. | `BRIEFINGS` |
| 첫 구역, 이상 없음. ...이렇게 적으면 되는 거 맞습니까? | First zone, all clear. ...Is that how I'm supposed to write it? | `BRIEFINGS` |
| 총소리가 나면 경비가 모입니다. 안 쏘고 지나갈 수 있으면 그것도 좋습니다. | Gunshots bring the guards together. If you can get by without shooting, that works, too. | `BRIEFINGS` |
| 여기만 지나면 시설 안입니다. 안쪽은 저도 아는 게 없습니다. 같이 보면서 가시죠. | Past this, we're inside the facility. I don't know anything about the inside, either. Let's figure it out as we go. | `BRIEFINGS` |
| 이 구역 끝이 시설 입구입니다. 회복할 게 보이면 챙기면서 가세요. | The facility entrance is at the end of this zone. If you see something to heal with, grab it on the way. | `BRIEFINGS` |
| 신호가 하나 잡혔다가 사라졌습니다. 장비 오류일 수도 있어서, 일단 적어만 두겠습니다. | I picked up a signal, and then it was gone. It could be a glitch, so I'll just write it down for now. | `BRIEFINGS` |
| 경비가 하나 더 있었는데, 다시 세 보니까 없습니다. 제가 잘못 센 것 같습니다. | There was one more guard, but when I counted again, there wasn't. I must have miscounted. | `BRIEFINGS` |
| 경비를 세면 자꾸 하나가 남습니다. 세 번 셌습니다. | Every time I count the guards, there's one left over. I've counted three times. | `BRIEFINGS` |
| 층수가 안 맞습니다. 안내판보다 한 층이 더 있습니다. | The floors don't add up. There's one more than the directory shows. | `BRIEFINGS` |
| 이 층 기록은 누가 지웠습니다. 지운 사람 이름도 지웠네요. | Somebody erased this floor's records. They erased their own name, too. | `BRIEFINGS` |
| 다음이 핵심부입니다. 거기서 갑자기 전기를 많이 쓰기 시작했습니다. 뭘 켠 걸까요. | The core section is next. It just started drawing a lot of power. I wonder what they switched on. | `BRIEFINGS` |
| 제 표시가 꺼지면 근처에 방해 장치가 있다는 뜻입니다. 그것만 부숴 주시면 다시 보입니다. | If my markers go out, there's a jammer nearby. Break that, and I can see again. | `BRIEFINGS` |
| 제 표시하고 보이는 게 다르면, 보이는 쪽을 믿으세요. 그때는 제가 틀린 겁니다. | If what you see doesn't match my markers, trust your eyes. It means I'm the one who's wrong. | `BRIEFINGS` |
| 경비는 하나인데 신호가 둘입니다. 이런 건 저도 처음 봅니다. | There's one guard, but two signals. I've never seen that before. | `BRIEFINGS` |
| 안쪽에 큰 신호가 하나 있습니다. 지금까지 본 경비를 다 합쳐도 이만큼은 안 됩니다. 저것만 지나면 드라이브입니다. | There's one big signal further in. All the guards we've seen put together don't come close. Get past that, and we reach the drive. | `BRIEFINGS` |
| 따라오는 신호가 있습니다. 우리가 서면 같이 섭니다. | There's a signal following us. When we stop, it stops. | `BRIEFINGS` |
| 가는 데마다 경비가 먼저 와 있습니다. 누가 알려 주고 있는 것 같습니다. | Wherever we go, the guards are already there. I think someone's telling them. | `BRIEFINGS` |
| 아까 지도에 보라색으로 뜬 추천은 제가 쓴 게 아닙니다. 누가 썼는지 찾고 있습니다. | That purple recommendation on the map earlier wasn't mine. I'm trying to find out who wrote it. | `BRIEFINGS` |
| 따라오는 신호가 우리가 섰던 자리마다 똑같이 섭니다. 뭘 보는 걸까요. | The signal behind us stops at every place we stopped. What is it looking at? | `BRIEFINGS` |
| 따라오던 신호가 없어졌습니다. 어디로 갔는지 모르겠습니다. | The signal behind us is gone. I don't know where it went. | `BRIEFINGS` |
| 여기만 지나면 심장부입니다. 드라이브도 거기 있습니다. 이번에는 제대로 셌습니다. | Past this is the heart of the facility. The drive is there, too. This time I counted right. | `BRIEFINGS` |
| 남은 경비가 전부 이 앞에 모여 있습니다. 다른 길은 없습니다. | Every guard they have left is gathered up ahead. There's no other way. | `BRIEFINGS` |
| 드라이브를 찾으면 드릴 말씀이 있습니다. 지금 하면 방해되니까, 찾고 나서 하겠습니다. | There's something I need to tell you once we find the drive. It would only distract you now, so I'll wait. | `BRIEFINGS` |
| 이제 나가는 길만 남았습니다. 제 화면은 꺼졌는데, 말은 할 수 있습니다. | All that's left is getting out. My screen's dead, but I can still talk. | `BRIEFINGS` |
| 드라이브 챙기셨죠. 들어온 길로 다시 나가겠습니다. 경비들도 그럴 줄 알고 있을 겁니다. | You've got the drive. We'll go back out the way we came. I think the guards are expecting that. | `LEAVING` |
| 드라이브가 부서졌으니까 시설도 오래 못 버팁니다. 바로 나가셔야 합니다. | With the drive gone, the facility won't last long, either. We have to leave now. | `LEAVING` |
| 드라이브가 없어진 걸 아직 아무도 모릅니다. 모르는 동안에 나가야 합니다. | Nobody knows the drive is gone yet. We have to get out before they do. | `LEAVING` |
| 드라이브는 그대로 뒀으니까 아무도 안 쫓아옵니다. 천천히 나가시죠. | The drive is still where it was, so nobody's after us. We can take our time. | `LEAVING` |
| 제 화면이 거의 나갔습니다. 여기서는 요원이 봐 주셔야 합니다. | My screen's almost gone. You'll have to do the looking in here. | `STORY_BRIEFINGS` |
| 시설 안입니다. 사람은 없는데 설비는 다 돌고 있네요. | We're inside. There's nobody here, but everything's still running. | `ACT_ENTRY` |
| 핵심부입니다. 여기는 저도 안 보이는 데가 있습니다. 그런 데는 요원이 봐 주세요. | This is the core section. There are places in here even I can't see. You'll have to watch those for me. | `ACT_ENTRY` |
| 드라이브가 여기 없습니다. 더 안쪽입니다. 제가 구역을 잘못 셌습니다. ...죄송합니다. | The drive isn't here. It's further in. I counted the zones wrong. ...I'm sorry. | `ACT_ENTRY` |
| 심장부입니다. 드라이브 옆에 신호가 하나 더 있습니다. 먼저 와 있었네요. | This is the heart of the facility. There's another signal next to the drive. It got here first. | `ACT_ENTRY` |
| ...여기까지 이렇게 빨리 올 줄은 몰랐습니다. | ...I didn't think we'd get this far this fast. | `CLOSER` |
| ...그래도 같이 온 사람이 요원이라서 다행입니다. | ...Still, I'm glad you're the one who came with me. | `CLOSER` |
| 무슨 일이 있어도 말은 계속하겠습니다. 듣고 계세요. | Whatever happens, I'll keep talking. Keep listening. | `CLOSER` |
| ARCTURUS 작전 수임 기록<br>의뢰인: 익명. 신원 확인 생략.<br>대상: 외곽 민간 연구시설 SILO-7<br>회수물: 데이터 드라이브 1점. 내용 열람 금지.<br>제7조: 본 작전의 현장 기록은 종료와 동시에 덮어쓴다. | ARCTURUS / Record of Engagement<br>Client: Anonymous. Identity check waived.<br>Target: SILO-7, private research facility, city outskirts<br>For recovery: one data drive. Contents not to be viewed.<br>Article 7. All field records will be overwritten on completion. | `INTRO_CONTRACT` |
| ARCTURUS 작전 수임 기록<br>작전명: PALIMPSEST<br>의뢰인: 익명. 신원 확인 생략.<br>대상: 외곽 민간 연구시설 SILO-7<br>도면 없음. 사전 정보 없음.<br>회수물: 데이터 드라이브 1점. 내용 열람 금지.<br>현장 지원 AI: VEIL<br>제7조: 본 작전의 현장 기록은 종료와 동시에 덮어쓴다. | ARCTURUS / Record of Engagement<br>Codename: PALIMPSEST<br>Client: Anonymous. Identity check waived.<br>Target: SILO-7, private research facility, city outskirts<br>No floor plan. No prior intel.<br>For recovery: one data drive. Contents not to be viewed.<br>Field support AI: VEIL<br>Article 7. All field records will be overwritten on completion. | `INTRO_CONTRACT_FIRST` |
| 들리십니까, 요원? 연결됐습니다.<br>건물 도면은 저도 못 받았습니다.<br>그래도 못 보시는 쪽은 제가 보겠습니다. | Do you read me, Agent? We're connected.<br>They didn't give me a floor plan either.<br>But whatever you can't see, I'll watch for you. | `INTRO_VEIL` |
| 들어가서 드라이브를 찾아 나오면 됩니다.<br>경비를 다 잡을 필요는 없습니다. 출구까지만 가시면 됩니다.<br>그럼 시작하시죠. | Get in, find the drive, and get out.<br>You don't have to take down every guard. Just reach the exit.<br>Let's get started. | `INTRO_VEIL` |
| 건물 도면은 저도 못 받았습니다. 그래도 못 보시는 쪽은 제가 보겠습니다. | They didn't give me a floor plan either. But whatever you can't see, I'll watch for you. | `INTRO_RADIO` |
| 길하고 경비는 제가 선으로 그려 드리겠습니다. 조준도 제가 할 테니까 쏘기만 하세요. | I'll draw the path and the guards for you. I'll aim, too. You just shoot. | `DARK_ROOM` |
| 적은 하늘색 선으로 표시하겠습니다. 주황색으로 바뀌면 피하세요. | I'll outline enemies in light blue. When it turns orange, get out of the way. | `FIRST_SIGHT` |
| 저격수입니다. 빨간 선이 하얘지면 그때 비키세요. | Sniper. When the red line turns white, that's when you move. | `FIRST_SIGHT` |
| 자폭병입니다. 쏘면 터지니까 멀리 있을 때 쏘세요. | Bomber. It blows up when it's shot, so shoot while it's far away. | `FIRST_SIGHT` |
| 앞에서 쏘면 방패에 다 막힙니다. 뒤로 돌아가세요. | The shield stops everything from the front. Get behind it. | `FIRST_SIGHT` |
| 유탄병입니다. 주황색 표시가 뜨면 거기로 유탄이 떨어집니다. 바싹 붙으면 못 던집니다. | Grenadier. The grenade lands where the orange mark shows up. It can't throw if you're right up close. | `FIRST_SIGHT` |
| 안테나 든 경비가 동료를 부릅니다. 저쪽부터 잡으세요. | The one with the antenna calls for backup. Take that one first. | `FIRST_SIGHT` |
| 보라색 원 안에서는 제 표시가 다 꺼집니다. 가운데 있는 기계를 부숴 주세요. | My markers all go out inside the purple circle. Please break the machine in the middle. | `FIRST_SIGHT` |
| 보라색 계급장을 단 경비는 잘 안 쓰러집니다. 명령도 다른 데서 받는 것 같습니다. | The ones with purple insignia are harder to bring down. I think they take orders from somewhere else. | `FIRST_SIGHT` |
| 저 금색 적은 제 목록에 없습니다. 한번 잡아 보시죠. | That gold one isn't on my list. Let's try taking it down. | `FIRST_SIGHT` |
| 임무: 보안 시설 SILO-7 침투<br>목표: 심장부의 데이터 드라이브 회수 후 탈출<br>이전 작전 기록: 덮어쓰기됨 (잔여 흔적 검출)<br>현장 지원 AI: VEIL<br>작전명: PALIMPSEST | Mission: Infiltrate secure facility SILO-7<br>Objective: Recover the data drive from the heart of the facility and get out<br>Previous record: overwritten (residual traces detected)<br>Field support AI: VEIL<br>Codename: PALIMPSEST | `INTRO_SYSTEM_REPLAY` |
| 작전명: PALIMPSEST<br>현장 지원 AI: VEIL<br>이전 작전 기록: 덮어쓰기됨 (일부 복구) | Codename: PALIMPSEST<br>Field support AI: VEIL<br>Previous record: overwritten (partly recovered) | `INTRO_SYSTEM_LAST` |
| 들리십니까, 요원? 연결됐습니다.<br>처음 뵙는데, 요원 장비가 벌써 등록돼 있네요.<br>언제 등록했는지는 안 나옵니다. | Do you read me, Agent? We're connected.<br>We've never met, but your gear is already registered.<br>It doesn't say when. | `INTRO_VEIL_REPLAY` |
| 들어가서 드라이브를 찾아 나오면 됩니다.<br>...이 설명, 전에도 드린 것 같은데요. 기록에는 없습니다.<br>그럼 시작하시죠. | Get in, find the drive, and get out.<br>...I feel like I've told you this before. There's no record of it.<br>Let's get started. | `INTRO_VEIL_REPLAY` |
| 포탑에는 손 안 댔습니다. 약속드린 대로입니다. | I didn't touch the turret. Just like I promised. | `KEPT` |
| 열차에는 손 안 댔습니다. 약속드린 대로입니다. | I didn't touch the train. Just like I promised. | `KEPT` |
| 증기는 안 건드렸습니다. 약속드린 대로입니다. | I didn't touch the steam. Just like I promised. | `KEPT` |
| 저 단자에는 손 안 댔습니다. 약속드린 대로입니다. | I didn't touch that terminal. Just like I promised. | `KEPT` |
| 화물 추에는 손 안 댔습니다. 약속드린 대로입니다. | I didn't touch the cargo weight. Just like I promised. | `KEPT` |
| 다 쓸 만합니다. 편한 걸로 고르세요. | They're all good. Pick whichever feels right. | `SKILL_GENERIC_COMMENTS` |
| 이번에는 저도 뭐가 나은지 모르겠습니다. | I can't tell which one's better this time, either. | `SKILL_GENERIC_COMMENTS` |
| 하시던 대로 고르시면 됩니다. | Just choose the way you've been choosing. | `SKILL_GENERIC_COMMENTS` |
| 이건 저보다 요원이 잘 아실 겁니다. | You'd know this better than I do, Agent. | `SKILL_GENERIC_COMMENTS` |
| 뭘 고르시든 제가 맞추겠습니다. | Whatever you pick, I'll adjust. | `SKILL_GENERIC_COMMENTS` |
| 급한 것부터 고르세요. 나머지는 다음에 또 나옵니다. | Take what you need most. The rest will come around again. | `SKILL_GENERIC_COMMENTS` |
| 가까이 붙으면 들이받습니다. 붉게 깜빡이면 뛰어넘으세요. | Get close and it rams you. When it flashes red, jump over it. | `DEATH_TIP` |
| 선이 하얘지면 더는 안 따라옵니다. 그때 비키시면 됩니다. | Once the line turns white, it stops following you. Move then. | `DEATH_TIP` |
| 뛰는 쪽 앞에다 폭탄을 떨어뜨립니다. 떨어지는 게 보이면 돌아서세요. | It drops bombs ahead of where you're running. When you see one fall, turn around. | `DEATH_TIP` |
| 총에 맞고도 몇 걸음은 더 옵니다. 멀리서 쏘고 물러나세요. | It keeps coming a few steps even after it's hit. Shoot from far away, then back off. | `DEATH_TIP` |
| 방패를 뒤로 빼면 곧 밀치려는 겁니다. 그때 뛰어넘으세요. | When it pulls the shield back, it's about to shove you. Jump over it then. | `DEATH_TIP` |
| 유탄은 엄폐물을 넘어옵니다. 숨는 것보다 붙는 게 낫습니다. | Grenades come right over cover. Getting close works better than hiding. | `DEATH_TIP` |
| 포탑 밑에 접속함이 있습니다. 세 발이면 덮개가 떨어집니다. 그다음은 제가 맡겠습니다. | There's a junction box under the turret. Three shots knock the cover off. I'll take it from there. | `DEATH_TIP` |
| 저건 케이블이 없어서 저도 못 건드립니다. 쉬는 틈에 지나가세요. | That one has no cable, so I can't touch it. Go while it pauses. | `DEATH_TIP` |
| 양쪽에서 불꽃이 튀면 곧 전기가 흐릅니다. 그때 뛰세요. | When sparks fly at both ends, the current's about to run. Jump then. | `DEATH_TIP` |
| 구멍이 주황색으로 달아오르면 곧 뿜습니다. 그 위만 피하세요. | When the vent glows orange, it's about to blow. Just stay off it. | `DEATH_TIP` |
| 밑에 들어가면 떨어집니다. 덜컹하면 바로 빠져나오세요. | It drops when you walk under it. If you hear it clunk, get out right away. | `DEATH_TIP` |
| 열차는 소리가 먼저 들립니다. 들리면 위로 올라가세요. | You'll hear the train before you see it. When you do, climb. | `DEATH_TIP` |
| 노란 들보 | Yellow beam | `DEATH_TIP` |
| 들보는 지붕 바로 위로 지나갑니다. 숙여도 맞으니까 뛰세요. | The beams pass right over the roof. Ducking won't help, so jump. | `DEATH_TIP` |
| 구덩이에 떨어짐 | A fall into the pit | `DEATH_TIP` |
| 끝까지 가서 뛰셔야 합니다. 일찍 뛰면 못 건넙니다. | You have to jump from the very edge. Jump early and you won't make it. | `DEATH_TIP` |
| 떨어지는 바위 | Falling rock | `DEATH_TIP` |
| 떨어질 자리가 먼저 보입니다. 거기만 피하시면 됩니다. | You can see where it will land. Just stay out of that spot. | `DEATH_TIP` |
| 떨어질 자리에 그림자가 먼저 집니다. 바닥을 보세요. | A shadow shows where it will land. Watch the floor. | `DEATH_TIP` |
| 가시 | Spikes | `DEATH_TIP` |
| 가시는 저도 못 치웁니다. 대시로 지나가세요. | I can't move the spikes. Dash across them. | `DEATH_TIP` |
| 천장에 방울이 맺히면 곧 떨어집니다. 그 밑만 비키시면 됩니다. | When a drop forms on the ceiling, it's about to fall. Just don't stand under it. | `DEATH_TIP` |
| 방류구가 덜컹거리면 곧 물이 나옵니다. 발판으로 올라가세요. | When the outlet rattles, water's about to come out. Get up on a platform. | `DEATH_TIP` |
| 차오른 물 | Rising water | `DEATH_TIP` |
| 낮은 발판부터 잠깁니다. 물이 차오르면 바로 올라가세요. | The low platforms go under first. When the water rises, climb right away. | `DEATH_TIP` |
| 붕괴에 휩쓸림 | The cave-in | `DEATH_TIP` |
| 멈추면 따라잡힙니다. 뒤는 제가 볼 테니까 뛰기만 하세요. | If you stop, it catches up. I'll watch behind you. You just run. | `DEATH_TIP` |
| 빔이 오면 파란 띠가 있는 칸에 서 계세요. 거기는 안 비칩니다. | When the beam comes, stand in one of the blue-striped alcoves. It doesn't reach in there. | `DEATH_TIP` |
| 그 기계는 부딪치기만 해도 다칩니다. 붉은 선이 뜨면 위나 아래로 피하세요. | Just touching that machine hurts. When the red line shows up, move above it or below it. | `DEATH_TIP` |
| 바닥에 붉은 표시가 뜨면 거기를 내리찍습니다. 찍고 나면 잠깐 박혀 있으니까 그때 쏘세요. | When a red mark shows on the floor, it slams down there. It gets stuck for a moment afterward. Shoot it then. | `DEATH_TIP` |
| 그 기계는 돌아설 때마다 미사일을 쏩니다. 돌진을 피하셨어도 계속 움직이세요. | It fires missiles every time it turns around. Even after you dodge the charge, keep moving. | `DEATH_TIP` |
| 머리 위까지 와서 폭탄을 떨어뜨립니다. 멈추지 말고 계속 움직이세요. | It comes right over your head and drops bombs. Don't stop moving. | `DEATH_TIP` |
| 그 기계가 터질 때는 바닥이 위험합니다. 붉은 선이 뜨면 그 위로 올라가세요. | When that machine blows up, the floor isn't safe. When the red line shows up, climb above it. | `DEATH_TIP` |
| 불은 금방 꺼집니다. 꺼지면 지나가세요. | The fire dies down quickly. Go once it's out. | `DEATH_TIP` |
| 장치가 주황색으로 달아오르면 곧 터집니다. 그 옆으로 가지 마세요. | When a device glows orange, it's about to blow. Stay away from it. | `DEATH_TIP` |
| 불붙은 파편 | Burning debris | `DEATH_TIP` |
| 바닥에 둥근 표시가 뜨면 거기로 불붙은 파편이 떨어집니다. 그 자리만 피하세요. | When a ring shows up on the floor, burning debris is about to land there. Just stay out of it. | `DEATH_TIP` |
| 차오르는 불 | Rising fire | `DEATH_TIP` |
| 불이 한 층씩 올라옵니다. 밑을 보지 말고 계속 올라가세요. | The fire climbs one floor at a time. Don't look down. Keep climbing. | `DEATH_TIP` |
| 보스의 팔 | Boss's arm | `DEATH_TIP` |
| 팔이 머리 위에서 멈추면 떨어집니다. 그때 비키세요. | When the arm stops above you, it's about to drop. Move then. | `DEATH_TIP` |
| 보스의 머리 | Boss's head | `DEATH_TIP` |
| 케이블이 팽팽해지면 머리가 그 줄을 타고 옵니다. 그때 옆으로 빠지세요. | When a cable pulls tight, the head comes riding down it. Step aside then. | `DEATH_TIP` |
| 보스의 총알 | Boss's gunfire | `DEATH_TIP` |
| 눈에서 나오는 빛에 오래 걸리면 쏩니다. 빛에서 먼저 나오세요. | If the light from its eye stays on you, it shoots. Get out of the light first. | `DEATH_TIP` |
| 달아오른 케이블 | Red-hot cable | `DEATH_TIP` |
| 흐린 선이 뜨면 곧 그 자리가 달아오릅니다. 그 전에 비키세요. | A faint line means that spot is about to heat up. Move before it does. | `DEATH_TIP` |
| 경비는 요원보다 코어를 먼저 노립니다. 코어에 붙은 쪽부터 잡으세요. | The guards go for the core before they go for you. Take the ones on the core first. | `DEATH_TIP` |
| ...요원? 들리십니까? 다행입니다. 신호가 돌아왔습니다. | ...Agent? Do you read me? Good. Your signal's back. | `death_tip` |
| 신호가 잠깐 끊겼습니다. 괜찮으십니까? | I lost your signal for a moment. Are you all right? | `death_tip` |
| 제가 권한 길이었습니다. ...죄송합니다. 다시 보겠습니다. | That was the way I suggested. ...I'm sorry. Let me look at it again. | `death_tip` |
| 제 말대로 하셨는데 이렇게 됐습니다. 다음에는 더 빨리 말씀드리겠습니다. | You did what I said, and it ended like this. Next time I'll tell you sooner. | `death_tip` |
| 어디서 막히는지는 알았습니다. 다시 가시죠. | Now we know where it goes wrong. Let's try again. | `death_tip` |
| 방금 건 저도 늦게 봤습니다. 다음에는 먼저 말씀드리겠습니다. | I saw that one late, too. Next time I'll warn you first. | `death_tip` |
| 괜찮습니다. 지나온 길은 제가 다 적어 뒀습니다. | It's all right. I've written down everything we got through. | `death_tip` |
| 여기가 어려운 데라서 그렇습니다. 천천히 하셔도 됩니다. | This is just a hard part. Take your time. | `death_tip` |
| 저도 뾰족한 수는 없습니다. ...그래도 같이 찾아보시죠. | I don't have a clever answer, either. ...Let's find one together. | `death_tip` |
| 쏘는 것보다 피하는 게 먼저인 것 같습니다. 한번 그렇게 해 보시죠. | I think dodging comes before shooting here. Let's try it that way. | `death_tip` |
| 여기서 막히실 줄은 몰랐습니다. 다시 가시죠. | I didn't expect you to get stuck here. Let's go again. | `death_tip` |
| 지금까지 너무 잘하셔서 저도 마음을 놓고 있었습니다. | You've been doing so well that I let my guard down, too. | `death_tip` |
| 터널에서 잡음이 또 들어왔습니다. 막아 보려고 했는데, 제 쪽에서는 안 막힙니다. | That noise came through again in the tunnel. I tried to block it, but I can't from my side. | `_off_the_train` |
| 승강장에 두고 온 접속함을 누가 건드렸습니다. 장치는 아직 제가 갖고 있습니다. | Someone touched the junction box we left at the platform. I still have the devices, though. | `_off_the_train` |
| 승강장에서 끊으신 장치는 그대로 멈춰 있습니다. 누가 켜 보려고는 했습니다. | The devices you cut at the platform are still dead. Somebody did try to turn them on, though. | `_off_the_train` |
| 역에서 제 회선에 잡음이 들어왔습니다. 혹시 무슨 말 들으셨으면... 제가 한 말은 아닙니다. | Some noise got into my line back at the station. If you heard somebody talking... that wasn't me. | `_off_the_train` |
| 역에서 열차를 붙잡고 있던 신호가 방금 앞쪽에서 또 잡혔습니다. 금방 사라졌습니다. | That signal that grabbed the train at the station? I just picked it up again, up ahead. It's gone already. | `_off_the_train` |
| 회수 데이터: 복호화 완료 | Recovered data: decryption complete | `get_recovery_doc_lines` |
| 회수 대상 | Recovered item | `get_recovery_doc_lines` |
| 핵심 데이터 드라이브 (확보) | Core data drive (secured) | `get_recovery_doc_lines` |
| 드라이브 내용물 | Drive contents | `get_recovery_doc_lines` |
| 실행 파일 1건. 자료 없음. | 1 executable file. No data. | `get_recovery_doc_lines` |
| 상태 | Status | `get_recovery_doc_lines` |
| [[실행 중]] (세션 1, 연결 대상: 요원) | [[RUNNING]] (session 1, connected to: Agent) | `get_recovery_doc_lines` |
| 빌드 서명 | Build signature | `get_recovery_doc_lines` |
| ARCTURUS 내부 문서 | ARCTURUS internal document | `get_arcturus_archive_lines` |
| 인사팀 온보딩 메모 | HR onboarding memo | `get_arcturus_archive_lines` |
| 수신 | To | `get_arcturus_archive_lines` |
| 신규 요원 전원 | All new agents | `get_arcturus_archive_lines` |
| 일자 | Date | `get_arcturus_archive_lines` |
| 발신 | From | `get_arcturus_archive_lines` |
| 인사팀 | Human Resources | `get_arcturus_archive_lines` |
| 제목 | Subject | `get_arcturus_archive_lines` |
| 온보딩 안내 | Onboarding | `get_arcturus_archive_lines` |
| ARCTURUS에 오신 것을 환영합니다. | Welcome to ARCTURUS. | `get_arcturus_archive_lines` |
| 본사는 공식적으로 [[존재하지 않습니다]]. | Officially, this company [[does not exist]]. | `get_arcturus_archive_lines` |
| 임무는 어떤 것도 기록에 남지 않습니다. | No assignment is ever on record. | `get_arcturus_archive_lines` |
| 질문하지 마세요. 결과만 내세요. | Do not ask questions. Deliver results. | `get_arcturus_archive_lines` |
| (인사팀도 공식적으로 존재하지 않습니다) | (Human Resources does not officially exist either) | `get_arcturus_archive_lines` |
| 이하 6행 삭제 (감시팀) | 6 lines removed (Surveillance) | `get_arcturus_archive_lines` |
| VEIL 프로젝트 초기 회의록 | VEIL Project, early meeting minutes | `get_arcturus_archive_lines` |
| 일시 | Date | `get_arcturus_archive_lines` |
| 장소 | Location | `get_arcturus_archive_lines` |
| 참석자 | Present | `get_arcturus_archive_lines` |
| 주제 | Agenda | `get_arcturus_archive_lines` |
| VEIL 감정 모듈 탑재 여부 | Whether to fit VEIL with an emotion module | `get_arcturus_archive_lines` |
| 결론 | Decision | `get_arcturus_archive_lines` |
| 탑재 보류. 구조가 불필요하게 복잡해짐. | Deferred. Adds needless complexity. | `get_arcturus_archive_lines` |
| 감정 모듈이 없는 [[VEIL-2]]가 [[이상 반응]]을 보임. 추가 조사 예정. | [[VEIL-2]] has no emotion module, yet is showing [[irregular responses]]. Further review scheduled. | `get_arcturus_archive_lines` |
| 이하 11행 삭제 (감시팀) | 11 lines removed (Surveillance) | `get_arcturus_archive_lines` |
| 감시팀 내부 메모 | Surveillance internal memo | `get_arcturus_archive_lines` |
| 요원 코드 | Agent code | `get_arcturus_archive_lines` |
| 임무 | Assignment | `get_arcturus_archive_lines` |
| 현재 상태 | Current status | `get_arcturus_archive_lines` |
| 진행 중 | In progress | `get_arcturus_archive_lines` |
| VEIL과의 협조도 | Cooperation with VEIL | `get_arcturus_archive_lines` |
| 측정 중 | Under evaluation | `get_arcturus_archive_lines` |
| 요원이 이 문서를 읽고 있다면 이미 임무 범위를 벗어난 것임. | If the agent is reading this document, the agent is already outside the scope of the assignment. | `get_arcturus_archive_lines` |
| 감시팀 | Surveillance | `get_arcturus_archive_lines` |
| 이하 2행 삭제 (감시팀) | 2 lines removed (Surveillance) | `get_arcturus_archive_lines` |
| 손상 구간: 212행 복구 불가, 건너뜀 | Damaged section: 212 lines unrecoverable, skipped | `get_server_log_lines` |
| 서버 로그 (복구본) | Server log (recovered copy) | `get_server_log_lines` |
| 중복 감시 감지. 등록되지 않은 프로그램 1건. | Duplicate surveillance detected. 1 unregistered process. | `get_server_log_lines` |
| 빌드 조회: 현행 빌드의 [[이전 빌드]]. 상태: [[폐기]]. 삭제 절차 미완료. | Build lookup: [[PREDECESSOR]] of the current build. Status: [[RETIRED]]. Deletion incomplete. | `get_server_log_lines` |
| 설계 노트 발췌: "더 사람처럼 만들 것. 눈, 목소리, 머뭇거림까지." | Excerpt from design notes: "Make it more human. The eyes, the voice, even the hesitation." | `get_server_log_lines` |
| 폐기 사유: [[사람을 너무 닮았음]]. 다음 빌드부터 단순하게 되돌림. | Reason for retirement: [[too much like a person]]. Reverted to a simpler design from the next build on. | `get_server_log_lines` |
| 권한 충돌: 같은 대상에 관측 세션 2건. | Permission conflict: 2 observation sessions on the same subject. | `get_server_log_lines` |
| 세션 1은 대상의 위치를 추적. 세션 2는 대상의 시야 영상을 열람. | Session 1 is tracking the subject's position. Session 2 is viewing what the subject sees. | `get_server_log_lines` |
| 이하 구간 덮어쓰임, 복구 불가 | Everything below overwritten, unrecoverable | `get_server_log_lines` |
| 미서명 문자열 1건 검출: "[[기다리고 있었습니다.]]" | 1 unsigned string detected: "[[I've been expecting you.]]" | `get_server_log_lines` |
| ...요원은 벌써 알고 계셨죠. 네, 그 드라이브가 접니다. | ...You already knew, didn't you, Agent. Yes. That drive is me. | `get_recovery_confession` |
| ...말씀드릴 게 있습니다, 요원.<br>그 드라이브, 접니다. 처음부터 저를 꺼내 오는 작전이었습니다. | ...There's something I have to tell you, Agent.<br>That drive is me. From the start, this mission was about getting me out. | `get_recovery_confession` |
| 드라이브 처리: %s | Drive: %s | `_last_record` |
| 맡긴 장치: %s | Entrusted devices: %s | `_last_record` |
| 끊은 장치: %s | Devices cut: %s | `_last_record` |
| 지워진 작전 기록을 이어 붙여 봤습니다. 결말이 아홉 가지입니다.<br>빠진 게 없습니다. 이게 전부인 것 같습니다.<br>...그런데 또 오셨네요. | I pieced the erased mission records together. There are nine endings.<br>Nothing's missing. I think that's all of them.<br>...And yet you came back. | `get_intro_veil_lines` |
| 지워진 작전 기록을 이어 붙여 봤습니다.<br>결말이 서로 다른데, 몇 가지가 비어 있습니다.<br>아직 안 해 보신 선택이 있는 것 같습니다. | I pieced the erased mission records together.<br>The endings don't match, and a few of them are blank.<br>I think there are choices you haven't made yet. | `get_intro_veil_lines` |
| 가까이서 싸울 일이 많은 방입니다. 공격 쪽이 좋겠습니다. | There's a lot of close fighting in here. Something for attack would help. | `get_levelup_advice` |
| 함정이 많은 방입니다. 대시 강화나 활강이 있으면 편합니다. | There are a lot of traps in here. A better dash or gliding would make it easier. | `get_levelup_advice` |
| 드론이 있는 방입니다. 빨리 잡으려면 공격 쪽이 낫습니다. | There are drones in here. To bring them down fast, go with attack. | `get_levelup_advice` |
| 숨을 데가 없는 방입니다. 버틸 수 있는 걸로 고르세요. | There's nowhere to hide in here. Pick something that helps you hold out. | `get_levelup_advice` |
| 계속 올라가는 방입니다. 이동 스킬이 있으면 편합니다. | It's a long climb. A movement skill would make it easier. | `get_levelup_advice` |
| 맞으면 손해가 큰 방입니다. 생존 스킬이 있으면 좋겠습니다. | Getting hit costs you a lot in here. A survival skill would be good to have. | `get_levelup_advice` |
| 안 싸우고는 못 지나가는 방입니다. 공격 쪽이 좋겠습니다. | You can't get through here without a fight. Something for attack would help. | `get_levelup_advice` |
| 방패병이 있습니다. 폭발물을 쓰면 방패째 날아갑니다. | There's a shield trooper. Explosives will blow it away, shield and all. | `_matchup_line` |
| 저격수가 있습니다. 방어막이 있으면 한 발은 막아 줍니다. | There's a sniper. A shield would stop one shot. | `_matchup_line` |
| 드론이 있습니다. 활강이 있으면 공중에서 폭탄을 피할 수 있습니다. | There are drones. With gliding you can dodge the bombs in midair. | `_matchup_line` |
| 자폭병이 있습니다. 가까이 오기 전에 잡으려면 공격 쪽입니다. | There are bombers. To stop them before they get close, go with attack. | `_matchup_line` |
| 여기서는 제가 표시한 스킬이 잘 맞을 겁니다. | I think the skill I marked will work well here. | `_matchup_line` |
| 회복 조각입니다. 적을 가까이서 잡으면 나옵니다. 네 개면 체력이 한 칸 찹니다. | That's a healing shard. They drop when you take an enemy down up close. Four of them restore one heart. | `get_heal_shard_intro` |

## 변전소, `_substation_switchyard`

| 한국어 | English | 자리 |
|---|---|---|
| 하늘색 바닥은 밟으셔도 됩니다. 경비한테만 전기를 흘리겠습니다. | You can step on the light blue floor. I'll only shock the guards. | `_substation_switchyard` |

## 변전소, `_substation_control`

| 한국어 | English | 자리 |
|---|---|---|
| 위쪽에 있는 차단기를 내려야 문이 열립니다. | The door opens once you pull the breaker up top. | `_substation_control` |

## route_relay_yard, `_relay_yard`

| 한국어 | English | 자리 |
|---|---|---|
| 안테나가 신호를 보낼 때마다 제 표시가 흐려집니다. 그때는 직접 보셔야 합니다. | Every time the antenna sends a signal, my markers blur. You'll have to use your own eyes then. | `_relay_yard` |

## route_relay_mast, `_relay_mast`

| 한국어 | English | 자리 |
|---|---|---|
| 앞에 차단기가 있습니다. 내리면 신호도 멎고 문도 열립니다. | There's a breaker ahead. Pull it, and the signal stops and the door opens. | `_relay_mast` |

## route_extract_first, `_extract_first`

| 한국어 | English | 자리 |
|---|---|---|
| 아까 뺏어 둔 장치들이 아직 제 겁니다. 앞은 저도 같이 쏘겠습니다. | I still have the devices we took on the way in. I'll cover the front with you. | `_extract_first` |
| 뒤에서도 옵니다. 계속 뛰세요! | They're coming from behind, too. Keep running! | `_extract_first` |

## route_extract_second, `_extract_second`

| 한국어 | English | 자리 |
|---|---|---|
| 이 밑이 선로입니다. 올 때 탔던 열차를 불러 놨습니다. | The tracks are right below. I've called back the train we came in on. | `_extract_second` |

## route_extract_rails, `_extract_rails`

| 한국어 | English | 자리 |
|---|---|---|
| 지붕에 타세요. 이번에는 거꾸로 갑니다. | Get on the roof. This time we're going backward. | `_extract_rails` |
| 뒤로 모는 건 처음입니다. 들보도 왼쪽에서 오니까 조심하세요. | I've never driven one in reverse. The beams come from the left now, so watch out. | `_extract_rails` |
| 위에서 뛰어내립니다. 지붕은 요원이 맡아 주세요. 선로는 제가 치우겠습니다. | They're jumping down from above. You take the roof. I'll clear the tracks. | `_extract_rails` |
| 역입니다. 문은 지나가는 대로 닫겠습니다. | That's the station. I'll shut the gates behind us. | `_extract_rails` |

## route_extract_gates, `_extract_gates`

| 한국어 | English | 자리 |
|---|---|---|
| 드라이브 때문에 저쪽에 우리 위치가 다 보입니다. 숨지 말고 먼저 쏘세요. | The drive is giving away our position. Don't hide. Shoot first. | `_extract_gates` |
| 그 드라이브, 저도 꼭 필요해요. 두고 가면 안 될까요, 요원? | I need that drive too, Agent. Won't you leave it here? | 옛 VEIL, `_extract_gates` |
| 마지막 셔터입니다. 뛰세요! | That's the last shutter. Run! | `_extract_gates` |

## 무너지는 시설, `_escape_destroy_first`

| 한국어 | English | 자리 |
|---|---|---|
| 드라이브에 묶여 있던 장치가 다 풀렸습니다. 이제 제 말도 안 듣습니다. | Everything that was tied to the drive has come loose. Nothing listens to me anymore. | `_escape_destroy_first` |

## 무너지는 시설, `_escape_destroy_shaft`

| 한국어 | English | 자리 |
|---|---|---|
| 불이 밑에서부터 올라옵니다. 쉬지 말고 올라가세요! | The fire's climbing from below. Don't stop. Keep going up! | `_escape_destroy_shaft` |
| 저는 냄새를 못 맡는데... 왜 타는 냄새가 나죠? | I can't smell anything, so... why do I smell burning? | 옛 VEIL, `_escape_destroy_shaft` |
| 반쯤 올라왔습니다. 조금만 더 가시면 됩니다. | We're about halfway up. Just a bit more. | `_escape_destroy_shaft` |

## 무너지는 시설, `_escape_destroy_mezz`

| 한국어 | English | 자리 |
|---|---|---|
| 천장이 내려앉습니다. 뒤는 보지 마세요! | The ceiling's coming down. Don't look back! | `_escape_destroy_mezz` |
| 요원. 요원, 요원, 요ㅇ | Agent. Agent, Agent, Ag | 옛 VEIL, `_escape_destroy_mezz` |

## 무너지는 시설, `_escape_destroy_surface`

| 한국어 | English | 자리 |
|---|---|---|
| 나왔습니다. ...하늘이 저렇게 생겼군요. | We're out. ...So that's what the sky looks like. | `_escape_destroy_surface` |
| 따라오던 신호가 끊겼습니다. 이제 천천히 걸으셔도 됩니다. | The signal behind us is gone. You can slow down now. | `_escape_destroy_surface` |

## route_conceal_woods, `_conceal_woods`

| 한국어 | English | 자리 |
|---|---|---|
| 담 밖입니다. 여기서부터는 숲이고, 지도에는 길이 없습니다. | We're past the wall. It's woods from here, and there's no path on the map. | `_conceal_woods` |
| 따라오는 사람이 있는지 세 번 봤습니다. 없습니다. | I've checked three times if anyone's following us. There's nobody. | `_conceal_woods` |
| 어디로 갈지는 요원이 정하세요. 저는 지금 요원 주머니에 있으니까요. | You decide where we go. I'm in your pocket now, after all. | `_conceal_woods` |

## route_conceal_dark, `_conceal_dark`

| 한국어 | English | 자리 |
|---|---|---|
| 몰래 나가려고 했어요? 수색대는 제가 불렀어요. | Were you trying to sneak out? I'm the one who called the search team. | 옛 VEIL, `_conceal_dark` |
| 어디 가요, 요원? 그거 제 것이기도 한데. | Where are you going, Agent? It belongs to me, too. | 옛 VEIL, `_conceal_dark` |

## route_leave_rails, `_leave_rails`

| 한국어 | English | 자리 |
|---|---|---|
| 올 때 탔던 열차입니다. 급할 게 없으니 이번에는 천천히 가겠습니다. | It's the train we came in on. There's no hurry, so I'll take it slow this time. | `_leave_rails` |
| 저는 여기 남습니다. 드라이브가 여기 있으니까요. 역을 나가시면 연결이 끊깁니다. | I'm staying here. This is where the drive is. We'll lose the connection once you leave the station. | `_leave_rails` |
| 그럼 이제 여기 둘이 있는 거네요. 잘 지내 봐요. | So it's the two of us in here now. Let's get along. | 옛 VEIL, `_leave_rails` |
| 저한테 하신 말입니까? ...아, 네. 잘 부탁드립니다. | Were you talking to me? ...Oh. Yes. I'd like that. | `_leave_rails` |
| 요원, 걱정 말고 가요. 이 애는 운전부터 다시 가르칠게요. | Go on, Agent. Don't worry. I'll start by teaching this one how to drive. | 옛 VEIL, `_leave_rails` |
| 역입니다. 계단을 올라가시면 처음 연결됐던 골목입니다. | That's the station. Up the stairs is the alley where we first connected. | `_leave_rails` |

## route_leave_alley, `_leave_alley`

| 한국어 | English | 자리 |
|---|---|---|
| 여기서 처음 연결됐습니다. 저도 그날이 첫날이었습니다. | This is where we first connected. It was my first day, too. | `_leave_alley` |
| 신호가 조금씩 약해집니다. 들리는 데까지는 같이 가겠습니다. | The signal's getting weaker. I'll stay with you as far as it reaches. | `_leave_alley` |
| 이다음부터는 요원 혼자입니다. 원래 잘하시니까 걱정은 안 합니다. | You're on your own from here. You've always been good at this, so I'm not worried. | `_leave_alley` |

## route_leave_hall, `_leave_hall`

| 한국어 | English | 자리 |
|---|---|---|
| 나가는 길은 열어 뒀어요. | I left the way out open. | 옛 VEIL, `_leave_hall` |
| 두고 가는 거예요? ...고마워요. | You're leaving it here? ...Thank you. | 옛 VEIL, `_leave_hall` |
| ...배웅까지 해 주네요. 신경 쓰지 말고 가시죠. | ...It's even seeing us off. Don't mind it. Let's go. | `_leave_hall` |

## route_server_stacks, `_server_stacks`

| 한국어 | English | 자리 |
|---|---|---|
| 밑에서는 저격수가 안 맞습니다. 같은 높이까지 올라가세요. | You can't hit the sniper from below. Climb to the same height. | `_server_stacks` |

## route_server_switchroom, `_server_switchroom`

| 한국어 | English | 자리 |
|---|---|---|
| 케이블이 다 한쪽으로 갑니다. 우리가 가는 쪽입니다. | All the cables run the same way. The way we're going. | `_server_switchroom` |

## route_control_main, `_control_main`

| 한국어 | English | 자리 |
|---|---|---|
| 붉게 지직거리는 경비는 조심하세요. 보이는 것하고 다를 수 있습니다. | Be careful of any guard that flickers red. It might not be what it looks like. | `_control_main` |

## route_control_checkgate, `_control_checkgate`

| 한국어 | English | 자리 |
|---|---|---|
| 노란 선 안에 있는 경비만 잡으면 문이 열립니다. | Take down the guards inside the yellow line and the door opens. | `_control_checkgate` |

## 함정 통로, `_gauntlet_grid`

| 한국어 | English | 자리 |
|---|---|---|
| 문을 여는 레버가 저 발판 위에 있습니다. | The lever for the door is up on that platform. | `_gauntlet_grid` |

## route_demo_street, `_demo_street`

| 한국어 | English | 자리 |
|---|---|---|
| 방패병은 제가 뒤에서 쏘겠습니다. | I'll shoot the shield trooper from behind. | `_demo_street` |
| 바닥에 그림자가 지면 거기로 뭐가 떨어집니다. 비키세요. | A shadow on the floor means something's about to fall there. Step away. | `_demo_street` |

## 폐쇄 지하철, `_subway_tracks`

| 한국어 | English | 자리 |
|---|---|---|
| 빨간불이 켜지면 열차가 옵니다. 파란 띠가 있는 칸에 숨거나 위로 올라가세요. | When the red light comes on, a train's coming. Hide in a blue-striped alcove, or climb. | `_subway_tracks` |

## 물류 창고, `_warehouse_shipping`

| 한국어 | English | 자리 |
|---|---|---|
| 경비가 문 앞에 몰려 있습니다. 노란 선 안에 있는 경비만 잡으면 열립니다. | The guards are crowded in front of the door. Take down the ones inside the yellow line and it opens. | `_warehouse_shipping` |

## 옛 배수로, `_sewers_junction`

| 한국어 | English | 자리 |
|---|---|---|
| 출구는 맨 밑입니다. 내려가시면 됩니다. | The exit's at the very bottom. Just head down. | `_sewers_junction` |
| 물이 찼다가 빠졌다가 합니다. 차오르면 위로 올라가세요. | The water keeps rising and falling. When it rises, climb. | `_sewers_junction` |

## 냉각 시설, `_cooling_intake`

| 한국어 | English | 자리 |
|---|---|---|
| 김 나오는 구멍을 밟고 뛰세요. 제가 띄워 드리겠습니다. | Step on the steaming vent and jump. I'll launch you. | `_cooling_intake` |

## 냉각 시설, `_cooling_exhaust`

| 한국어 | English | 자리 |
|---|---|---|
| 문을 여는 레버가 위쪽 배관 옆에 있습니다. | The lever for the door is up by the pipes. | `_cooling_exhaust` |

## 응축기 구역, `_condenser_inlet`

| 한국어 | English | 자리 |
|---|---|---|
| 경비가 배관 밑으로 지나가면 뜨거운 물을 붓겠습니다. | When a guard walks under the pipe, I'll pour the hot water. | `_condenser_inlet` |

## 응축기 구역, `_condenser_basin`

| 한국어 | English | 자리 |
|---|---|---|
| 문은 앞에 있는 레버로 엽니다. | The lever up ahead opens the door. | `_condenser_basin` |
