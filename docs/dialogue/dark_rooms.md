# 불 꺼진 방의 말

막마다 몇 곳만 있는 어두운 방에서 VEIL이 요원에게 하는 짧은 무전이다. 방의 규칙은 [docs/design/dark_rooms.md](../design/dark_rooms.md)에 있다.
이 파일에는 어느 어두운 방에서나 나오는 말만 싣는다. 한 방에서만 나오는 말은 [briefing_routes.md](briefing_routes.md)의 그 방 항목에 있다.
옛 배수로, 격리 병동, 변전소, 통제실 복도, 통신 중계소, 정비 갱도가 그런 방이다.

한 번 들은 말은 그 판이 끝날 때까지 다시 하지 않는다. 다른 어두운 방에 가도 마찬가지이고, 이어하기를 해도 그대로다. `shown`만 방마다 한 번씩 나온다.
급한 말은 하던 말을 거두고 먼저 나온다. 정비 갱도에서는 VEIL이 눈을 잃었으므로 `dark`, `first`, `steps`, `shown`이 나오지 않는다.
처음 말투는 말하는 자리의 코드(`scripts/stage/StageNight.gd`, `scripts/night/NightAlarm.gd`)에 있고, 가까워진 뒤의 말투는 `scripts/night/NightWords.gd`의 `WARM`에 같은 이름으로 있다.
조건 칸에 '높음'이라고 적은 줄이 가까워진 뒤의 말투다. 화면은 모두 불이 꺼진 방이고, 길과 경비의 윤곽이 청록 선으로 보인다.

## 1. VEIL의 무전

| 이름 | 자리 | 조건 | KO | EN |
|---|---|---|---|---|
| `dark` | 방에 들어서며 하는 첫 말에 이어서 | 어두운 방에 처음 들어왔다 | 길과 경비는 제가 선으로 그리고, 조준도 제가 맡겠습니다. | I'll outline the path and the guards, and handle your aim. |
| `dark` | 방에 들어서며 하는 첫 말에 이어서 | 어두운 방에 처음 들어왔다, 높음 | 길과 경비는 제가 선으로 그리고, 조준도 제가 맡을게요. | I'll outline the path and the guards. Leave the aiming to me, too. |
| `first` | 등을 돌린 경비가 앞에 있을 때 | 그 경비가 요원을 모른다 | 경비가 이쪽에 등을 돌리고 있습니다. 바짝 붙어서 쏘면 아무도 듣지 못합니다. | The guard has its back to you. Shoot point-blank and no one will hear. |
| `first` | 등을 돌린 경비가 앞에 있을 때 | 그 경비가 요원을 모른다, 높음 | 경비가 이쪽에 등을 돌리고 있어요. 바짝 붙어서 쏘면 아무도 듣지 못합니다. | The guard's got its back to you. Get right up close, shoot, and no one will hear. |
| `seek` | 소리를 들은 경비가 다가올 때 | 요원은 아직 들키지 않았다 | 경비가 소리를 듣고 살피러 옵니다. 그 자리에서 비키십시오. | A guard heard that and is coming to check. Get away from there. |
| `seek` | 소리를 들은 경비가 다가올 때 | 요원은 아직 들키지 않았다, 높음 | 경비가 소리를 듣고 살피러 와요. 그 자리에서 비키세요. | A guard heard that and is coming to look. Get out of there. |
| `lamp` | VEIL의 조준선이 켜진 전등에 닿았을 때 |  | 저 전등을 쏘면 어두워집니다. 대신 깨지는 소리가 납니다. | Shoot that lamp and it goes dark. But they'll hear it break. |
| `lamp` | VEIL의 조준선이 켜진 전등에 닿았을 때 | 높음 | 저 전등을 쏘면 어두워져요. 대신 깨지는 소리가 납니다. | Shoot that lamp and it'll go dark. They'll hear it break, though. |
| `steps` | 발소리만 들리는 경비가 가까이 있을 때 | VEIL이 그 경비를 보지 못한다 | 발소리는 들리는데 제 눈에는 안 보입니다. 손전등으로 비춰 주십시오. | I hear footsteps, but I can't see anyone. Put your flashlight on them. |
| `steps` | 발소리만 들리는 경비가 가까이 있을 때 | VEIL이 그 경비를 보지 못한다, 높음 | 발소리는 들리는데 제 눈에는 안 보여요. 손전등으로 비춰 주세요. | I can hear footsteps, but I can't see anyone. Shine your light over there. |
| `shown` | 그 경비를 손전등으로 비춘 직후 |  | 보입니다. 이제 겨눌 수 있습니다. | There it is. I can aim now. |
| `shown` | 그 경비를 손전등으로 비춘 직후 | 높음 | 보여요. 이제 겨눌 수 있습니다. | Got it. I can aim for you now. |
| `plate` | 앞에서 쏜 총알을 방탄조끼가 막은 직후 |  | 방탄조끼가 앞에서 쏜 총알을 막습니다. 등 뒤에서 쏘면 한 발에 쓰러집니다. | The vest stops bullets from the front. Shoot from behind and it drops in one. |
| `plate` | 앞에서 쏜 총알을 방탄조끼가 막은 직후 | 높음 | 방탄조끼가 앞에서 쏜 총알을 막아요. 등 뒤에서 쏘면 한 발에 쓰러집니다. | The vest stops bullets from the front. From behind, one shot does it. |
| `body` | 쓰러진 경비를 다른 경비가 보았을 때 |  | 다른 경비가 쓰러진 경비를 발견했습니다. 곧 그 주변을 뒤질 겁니다. | Another guard found the body. It'll start searching around it soon. |
| `body` | 쓰러진 경비를 다른 경비가 보았을 때 | 높음 | 다른 경비가 쓰러진 경비를 발견했어요. 곧 그 주변을 뒤질 겁니다. | Another guard's found the body. It'll be searching around there any second. |
| `call` | 들킨 직후 | 요원을 본 경비의 머리 위에서 무전 고리가 차오른다 | 경비가 무전을 칩니다. 끝나기 전에 쓰러뜨리면 증원은 오지 않습니다. | The guard's on the radio. Drop it before it finishes and no backup comes. |
| `call` | 들킨 직후 | 요원을 본 경비의 머리 위에서 무전 고리가 차오른다, 높음 | 경비가 무전을 쳐요. 끝나기 전에 쓰러뜨리면 증원은 오지 않습니다. | It's calling it in. Drop it before it finishes and no backup comes. |
| `alarm` | 무전이 끝나 불이 켜진 직후 | 증원이 들어오기 시작한다 | 들켰습니다. 10초만 버티십시오. 제가 불을 다시 끄겠습니다. | You've been spotted. Hold out for 10 seconds. I'll cut the lights again. |
| `alarm` | 무전이 끝나 불이 켜진 직후 | 증원이 들어오기 시작한다, 높음 | 들켰어요. 10초만 버티세요. 제가 불을 다시 끄겠습니다. | You've been spotted. Just hold out for 10 seconds. I'll cut the lights again. |
| `gap` | 증원 둘째가 들어온 직후 | 불이 켜져 있다 | 밝으면 방탄조끼의 틈이 보입니다. 이제 앞에서 쏘아도 한 발이면 됩니다. | In the light, the gaps in their vests show. Now one shot from the front will do. |
| `gap` | 증원 둘째가 들어온 직후 | 불이 켜져 있다, 높음 | 밝으면 방탄조끼의 틈이 보여요. 이제 앞에서 쏘아도 한 발이면 됩니다. | In the light, you can see the gaps in their vests. One shot from the front will do now. |
| `cut` | 10초를 버텨 불이 다시 꺼진 직후 |  | 불을 껐습니다. 지금 그 자리를 벗어나십시오. | Lights are out. Get away from there now. |
| `cut` | 10초를 버텨 불이 다시 꺼진 직후 | 높음 | 불을 껐어요. 지금 그 자리를 벗어나세요. | Lights are out. Get away from that spot, now. |

## 2. 화면에 뜨는 글

| 자리 | KO | EN |
|---|---|---|
| 들켜서 불이 켜진 동안 화면 위쪽의 막대 | VEIL이 불을 끄는 중 | VEIL is cutting lights |

## 3. 시험판에만 있는 글

`?try=dark`로 여는 시험판은 처음 말투만 쓰고 한국어로만 나온다. 안내 카드와 끝 화면의 글, 버티는 시간을 5초로 줄이는 스킬을 익혔을 때의 말("5초만 버티십시오")은 번역하지 않으므로 여기에 싣지 않았다.
`torn`(가짜 윤곽을 처음 찢었을 때)과 `door`(VEIL이 문을 열어 줄 때)는 번역까지 되어 있지만 지금은 시험판의 방에서만 나온다. 코드는 `scripts/night/Trial.gd`와 `scripts/night/NightSkills.gd`에 있다.
