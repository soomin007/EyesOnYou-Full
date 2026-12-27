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
| `dark` | 방에 들어서며 하는 첫 말에 이어서 | 어두운 방에 처음 들어왔다 | 길하고 경비는 제가 선으로 그리겠습니다. 조준도 제가 합니다. 쏘기만 하십시오. | I'll draw you the way and the guards in outline. I'll aim, too. You just shoot. |
| `dark` | 방에 들어서며 하는 첫 말에 이어서 | 어두운 방에 처음 들어왔다, 높음 | 길하고 경비는 제가 선으로 그릴게요. 조준도 제가 하고요. 쏘기만 하세요. | I'll draw you the way and the guards in outline. I'll aim, too. You just shoot. |
| `first` | 등을 돌린 경비가 앞에 있을 때 | 그 경비가 요원을 모른다 | 경비가 등을 돌렸습니다. '조용히'가 뜰 때까지 다가가서 쏘십시오. | A guard's turned its back. Get close until you see 'Quiet', then shoot. |
| `first` | 등을 돌린 경비가 앞에 있을 때 | 그 경비가 요원을 모른다, 높음 | 경비가 등을 돌렸어요. '조용히'가 뜰 때까지 다가가서 쏘세요. | The guard's turned its back. Get close until you see 'Quiet', then shoot. |
| `seek` | 소리를 들은 경비가 다가올 때 | 요원은 아직 들키지 않았다 | 경비가 소리를 들었습니다. 이쪽으로 옵니다. 비키십시오. | A guard heard that. It's coming this way. Move. |
| `seek` | 소리를 들은 경비가 다가올 때 | 요원은 아직 들키지 않았다, 높음 | 경비가 소리를 들었어요. 이쪽으로 오니까 비키세요. | A guard heard that. It's coming this way, so move. |
| `lamp` | VEIL의 조준선이 켜진 전등에 닿았을 때 |  | 저 전등을 쏘면 어두워집니다. 대신 깨지는 소리가 큽니다. | Shoot that light and it goes dark. The breaking glass is loud. |
| `lamp` | VEIL의 조준선이 켜진 전등에 닿았을 때 | 높음 | 저 전등을 쏘면 어두워져요. 대신 깨지는 소리가 크고요. | Shoot that light and it goes dark. The breaking glass is loud, though. |
| `steps` | 발소리만 들리는 경비가 가까이 있을 때 | VEIL이 그 경비를 보지 못한다 | 발소리는 나는데 저한테는 안 보입니다. 손전등으로 비춰 주십시오. | I hear footsteps, but I can't see anyone. Shine your flashlight over there. |
| `steps` | 발소리만 들리는 경비가 가까이 있을 때 | VEIL이 그 경비를 보지 못한다, 높음 | 발소리는 나는데 저한테는 안 보여요. 손전등으로 비춰 주세요. | I hear footsteps, but I can't see anyone. Point your flashlight that way. |
| `shown` | 그 경비를 손전등으로 비춘 직후 |  | 보입니다. 이제 겨누겠습니다. | I see it. Aiming now. |
| `shown` | 그 경비를 손전등으로 비춘 직후 | 높음 | 보여요. 이제 겨눌게요. | I see it. I'll aim now. |
| `plate` | 앞에서 쏜 총알을 방탄조끼가 막은 직후 |  | 앞은 방탄조끼가 막습니다. 뒤에서는 한 발이면 됩니다. | The vest stops shots from the front. From behind, one shot's enough. |
| `plate` | 앞에서 쏜 총알을 방탄조끼가 막은 직후 | 높음 | 앞은 방탄조끼가 막아요. 뒤에서는 한 발이면 되고요. | The vest stops shots from the front. From behind, one's enough. |
| `body` | 쓰러진 경비를 다른 경비가 보았을 때 |  | 경비가 쓰러진 동료를 봤습니다. 저 근처를 뒤질 겁니다. | A guard found one of theirs down. It'll search around there. |
| `body` | 쓰러진 경비를 다른 경비가 보았을 때 | 높음 | 경비가 쓰러진 동료를 봤어요. 저 근처를 뒤지겠네요. | A guard found one of theirs down. It's going to search around there. |
| `call` | 들킨 직후 | 요원을 본 경비의 머리 위에서 무전 고리가 차오른다 | 저 경비가 무전을 칩니다. 끝나기 전에 쏘십시오. 안 그러면 더 옵니다. | That guard's radioing for help. Shoot before it finishes, or more will come. |
| `call` | 들킨 직후 | 요원을 본 경비의 머리 위에서 무전 고리가 차오른다, 높음 | 저 경비가 무전을 치네요. 끝나기 전에 쏘세요. 안 그러면 더 와요. | That guard's radioing for help. Shoot before it's done, or more will come. |
| `alarm` | 무전이 끝나 불이 켜진 직후 | 증원이 들어오기 시작한다 | 들켰습니다. 10초만 버티십시오. 불은 제가 끄겠습니다. | They've seen you. Hold out for 10 seconds. I'll put the lights out. |
| `alarm` | 무전이 끝나 불이 켜진 직후 | 증원이 들어오기 시작한다, 높음 | 들켰어요. 10초만 버티세요. 불은 제가 끌게요. | They've seen you. Hold out for 10 seconds. I'll put the lights out. |
| `gap` | 증원 둘째가 들어온 직후 | 불이 켜져 있다 | 밝으니까 방탄조끼 틈이 보입니다. 앞에서 쏴도 한 발입니다. | In the light, the gaps in their vests show. One shot from the front will do. |
| `gap` | 증원 둘째가 들어온 직후 | 불이 켜져 있다, 높음 | 밝으니까 방탄조끼 틈이 보이네요. 앞에서 쏴도 한 발이에요. | In the light, you can see the gaps in their vests. One shot from the front will do. |
| `cut` | 10초를 버텨 불이 다시 꺼진 직후 |  | 불 껐습니다. 지금 자리를 옮기십시오. | The lights are out. Change position now. |
| `cut` | 10초를 버텨 불이 다시 꺼진 직후 | 높음 | 불 껐어요. 지금 자리를 옮기세요. | The lights are out. Move somewhere else now. |

## 2. 화면에 뜨는 글

| 자리 | KO | EN |
|---|---|---|
| 들켜서 불이 켜진 동안 화면 위쪽의 막대 | VEIL이 불을 끄는 중 | VEIL is cutting lights |

## 3. 시험판에만 있는 글

`?try=dark`로 여는 시험판은 처음 말투만 쓰고 한국어로만 나온다. 안내 카드와 끝 화면의 글, 버티는 시간을 5초로 줄이는 스킬을 익혔을 때의 말("5초만 버티십시오")은 번역하지 않으므로 여기에 싣지 않았다.
`torn`(가짜 윤곽을 처음 찢었을 때)과 `door`(VEIL이 문을 열어 줄 때)는 번역까지 되어 있지만 지금은 시험판의 방에서만 나온다. 코드는 `scripts/night/Trial.gd`와 `scripts/night/NightSkills.gd`에 있다.
