# 화면의 문구

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `Accessibility.gd`

접근성 오버레이 · autoload.

| 한국어 | English | 자리 |
|---|---|---|
| 적에게 들킴 | Spotted | `CAPTION_MAP` |
| 적이 쏨 | Enemy gunfire | `CAPTION_MAP` |
| 포탑이 겨눔 | Turret aiming | `CAPTION_MAP` |
| 포탑이 쏨 | Turret fire | `CAPTION_MAP` |
| 저격수가 겨눔 | Sniper aiming | `CAPTION_MAP` |
| 저격수가 쏨 | Sniper shot | `CAPTION_MAP` |
| 적이 증원을 부름 | Enemy calling for backup | `CAPTION_MAP` |
| 적이 더 나타남 | More enemies arrive | `CAPTION_MAP` |
| 드론이 폭탄을 떨어뜨림 | Drone drops a bomb | `CAPTION_MAP` |
| 유탄이 날아옴 | Grenade incoming | `CAPTION_MAP` |
| 자폭병이 곧 터짐 | Bomber about to blow | `CAPTION_MAP` |
| 자폭병이 터짐 | Bomber explodes | `CAPTION_MAP` |
| 적이 쓰러짐 | Enemy down | `CAPTION_MAP` |
| 보스의 공격이 바뀜 | Boss enters a new phase | `CAPTION_MAP` |
| 보스가 곧 공격함 | Boss about to attack | `CAPTION_MAP` |
| 보스가 미사일을 쏨 | Boss fires a missile | `CAPTION_MAP` |
| 보스가 폭탄을 떨어뜨림 | Boss drops a bomb | `CAPTION_MAP` |
| 보스가 돌진함 | Boss charges | `CAPTION_MAP` |
| 보스가 내리찍음 | Boss slams down | `CAPTION_MAP` |
| 증기가 뿜어져 나옴 | Steam bursting out | `CAPTION_MAP` |
| 보스가 멈춤 | Boss stops | `CAPTION_MAP` |
| 보스가 곧 자폭함 | Boss about to self-destruct | `CAPTION_MAP` |
| 보스가 부서짐 | Boss destroyed | `CAPTION_MAP` |
| 케이블이 끊김 | Cable cut | `CAPTION_MAP` |
| VEIL의 케이블이 끊김 | VEIL's cable cut | `CAPTION_MAP` |
| VEIL이 장치를 이어받음 | VEIL takes over the device | `CAPTION_MAP` |
| 적이 장치를 도로 빼앗음 | Enemy retakes the device | `CAPTION_MAP` |
| 보스가 VEIL의 케이블을 꽂음 | Boss plugs in VEIL's cable | `CAPTION_MAP` |
| 보스의 팔이 부러짐 | Boss's arm breaks off | `CAPTION_MAP` |
| 두건이 떨어짐 | The hood falls | `CAPTION_MAP` |
| 두건이 벗겨짐 | The hood comes off | `CAPTION_MAP` |
| 불이 다시 켜짐 | Lights back on | `CAPTION_MAP` |
| 폭발 | Explosion | `CAPTION_MAP` |
| 총알이 튕김 | Bullet deflected | `CAPTION_MAP` |
| 열차가 다가옴 | Train approaching | `CAPTION_MAP` |
| 열차가 지나감 | Train passing | `CAPTION_MAP` |
| 서치라이트가 다가옴 | Searchlight approaching | `CAPTION_MAP` |
| 천장에서 잔해가 떨어짐 | Debris falling | `CAPTION_MAP` |
| 물이 차오름 | Water rising | `CAPTION_MAP` |
| 시설이 무너짐 | Facility collapsing | `CAPTION_MAP` |
| 엄폐물이 부서짐 | Cover destroyed | `CAPTION_MAP` |
| 전등이 깨짐 | A lamp breaks | `CAPTION_MAP` |
| 화면이 깨짐 | A screen breaks | `CAPTION_MAP` |
| 경보가 울림 | Alarm | `CAPTION_MAP` |
| 불이 꺼짐 | Lights out | `CAPTION_MAP` |
| 문이 열림 | Door opens | `CAPTION_MAP` |
| 선로의 문이 내려옴 | Track gate coming down | `CAPTION_MAP` |
| 셔터가 부서짐 | Shutter smashed | `CAPTION_MAP` |
| 해치가 열림 | Hatch opens | `CAPTION_MAP` |
| 레버를 당김 | Lever pulled | `CAPTION_MAP` |
| 발판이 내려옴 | Platform coming down | `CAPTION_MAP` |
| 요원이 다침 | You're hit | `CAPTION_MAP` |
| 요원이 쓰러짐 | You're down | `CAPTION_MAP` |
| 체력을 회복함 | Health restored | `CAPTION_MAP` |
| 잠긴 체력 칸이 풀림 | Heart unlocked | `CAPTION_MAP` |
| 효과음 자막 예시 | Sample caption | `preview_caption` |

## `BestiaryData.gd`

적의 이름.

| 한국어 | English | 자리 |
|---|---|---|
| 정찰병 | Patrol Guard | `ENEMIES` |
| 조준병 | Marksman | `ENEMIES` |
| 저격수 | Sniper | `ENEMIES` |
| 드론 | Drone | `ENEMIES` |
| 자폭병 | Bomber | `ENEMIES` |
| 방패병 | Shield Guard | `ENEMIES` |
| 유탄병 | Grenadier | `ENEMIES` |
| 방해 장치 | Jammer | `ENEMIES` |
| 통신병 | Radio Guard | `ENEMIES` |
| 경비 로봇 | Guard Robot | `ENEMIES` |
| 대형 로봇 | Heavy Robot | `ENEMIES` |

## `Bomb.gd`

드론이 투하하는 폭탄.

| 한국어 | English | 자리 |
|---|---|---|
| 보스의 폭탄 | Boss's bomb | `_explode` |

## `BossMissile.gd`

보스 SENTINEL 측면 미사일.

| 한국어 | English | 자리 |
|---|---|---|
| 보스의 미사일 | Boss's missile | `_on_body_entered` |

## `BulletTrap.gd`

발사 포탑 · 표면에 장착되어 정해진 방향으로 빠른 총알을 쏜다.

| 한국어 | English | 자리 |
|---|---|---|
| 자동 포탑 | Automatic turret | `_fire_one` |

## `CondensateDrip.gd`

냉각 배관 구역 시그니처 해저드 · 응축수 낙수(map_identity_rework §8, 2026-08-17).

| 한국어 | English | 자리 |
|---|---|---|
| 배관의 뜨거운 물 | Scalding water from the pipes | `_check_hit` |

## `Death.gd`

쓰러진 화면.

| 한국어 | English | 자리 |
|---|---|---|
| 코어 | Core | `_ready` |
| 다시 시도 | Try Again | `_layout` |
| 난이도 | Difficulty | `_layout` |
| 이미 얻은 점수는 그대로입니다. | Points you already have stay as they are. | `_change_level` |
| 게임 처음부터 다시 시작 | Restart the game from the beginning | `_resume_line` |
| %d막 첫 스테이지부터 다시 시작 | Restart from the first stage of Act %d | `_resume_line` |
| 이 방부터 다시 시작 | Restart from this room | `_resume_line` |
| 터널 입구부터 다시 시작 | Restart from the tunnel entrance | `_resume_line` |
| 열차에 올라탄 자리부터 다시 시작 | Restart from where you boarded the train | `_resume_line` |
| 하역장부터 다시 시작 | Restart from the loading yard | `_resume_line` |
| 이 스테이지부터 다시 시작 | Restart from this stage | `_resume_line` |
| 보스전 처음부터 다시 시작 | Restart the boss fight from the beginning | `_resume_line` |
| 보스전 %d단계부터 다시 시작 | Restart the boss fight from phase %d | `_resume_line` |

## `DischargeJet.gd`

배수 펌프장 시그니처 해저드 · 방류 사이클(2026-08-22 사용자 "펌프장 컨셉을 모르겠다" 3회째).

| 한국어 | English | 자리 |
|---|---|---|
| 배수관의 물줄기 | Water from a drain pipe | `_check_hit` |

## `ElectricArc.gd`

변전소 시그니처 해저드 · 바닥 통전 구간(map_identity_rework §5 확산, 2026-08-17).

| 한국어 | English | 자리 |
|---|---|---|
| 전기 | Electricity | `_check_hit` |

## `Enemy.gd`

모든 적의 공통 몸체.

| 한국어 | English | 자리 |
|---|---|---|
| 로봇은 때려도 소용없어요. 떨어져서 쏘세요. | Hitting robots does nothing. Back off and shoot. | `_clang` |

## `FallingDebris.gd`

철거구역 시그니처 해저드 · 낙하 잔해(map_identity_rework §5 확산, 2026-08-17).

| 한국어 | English | 자리 |
|---|---|---|
| 떨어지는 잔해 | Falling debris | `_check_hit` |

## `GameInfo.gd`

맵 진입 브리핑에서 한 줄씩 돌려 보이는 요령의 단일 소스(피드백 "게임이 안 알려준다" 보완).

| 한국어 | English | 자리 |
|---|---|---|
| 공중에서 점프를 한 번 더 누르면 더 높이 뜁니다. 높은 발판은 더블 점프로 오르세요. | Press jump again in midair to go higher. Use a double jump for the high platforms. | `TIPS` |
| 적의 머리 위에 느낌표가 뜨면 들킨 것입니다. 등 뒤로 돌아가면 들키지 않고 가까이 갈 수 있습니다. | An exclamation mark over an enemy means it has seen you. Come up behind it and you won't be noticed. | `TIPS` |
| 대시하는 순간에는 다치지 않습니다. 총알이 코앞에 왔을 때 대시하면 그대로 지나갑니다. | You can't be hurt at the start of a dash. Dash just as a bullet reaches you and it passes right through. | `TIPS` |
| 저격수를 잡으면 저격총을, 기관총을 든 로봇을 잡으면 기관총을 주울 수 있습니다. 주운 총은 스테이지가 끝나면 사라지니 아끼지 말고 쏘세요. | Take out a sniper to get a sniper rifle, or a robot carrying a machine gun to get the machine gun. You lose them when the stage ends, so don't save your shots. | `TIPS` |
| 적을 모두 잡지 않아도 됩니다. 대부분의 방은 출구까지만 가면 지나갈 수 있습니다. | You don't have to take down every enemy. In most rooms, getting to the exit is enough. | `TIPS` |
| 방패병은 앞에서 쏜 총알을 막습니다. 뒤로 돌아가서 쏘거나, 폭발물이 있으면 던지세요. | Shield guards block bullets from the front. Get behind them and shoot, or throw an explosive if you have one. | `TIPS` |
| 적에게 바짝 붙어서 공격하면 총을 쏘는 대신 개머리판으로 쳐서 밀어냅니다. 로봇에게는 통하지 않습니다. | Attack right up against an enemy and you shove them back with the gunstock instead of firing. It doesn't work on robots. | `TIPS` |
| 가까이에서 적을 잡으면 회복 조각이 날아옵니다. 네 개를 모으면 체력 한 칸이 찹니다. | Take down an enemy up close and a heal shard flies to you. Four of them restore one heart. | `TIPS` |
| 적의 공격이 닿기 직전에 대시하면 시간이 잠깐 느려지고 회복 조각을 하나 얻습니다. | Dash right before an enemy's attack lands and time slows for a moment. You also get a heal shard. | `TIPS` |
| 저격수의 조준선이 하얗게 변하면 곧 쏩니다. 그때 점프하거나 발판에서 내려오면 맞지 않습니다. | When a sniper's laser sight turns white, the shot is about to come. Jump or drop off the platform then, and it will miss. | `TIPS` |
| 총알은 똑바로 앞으로만 나갑니다. 머리 위의 드론은 더블 점프로 같은 높이까지 뛰어올라 쏘세요. | Bullets only go straight ahead. For a drone overhead, double jump up to its height and shoot. | `TIPS` |
| 방패병이 방패로 밀친 직후에는 빈틈이 생깁니다. 피한 다음 바로 쏘세요. | A shield guard's front is open right after it shoves. Dodge the shove, then shoot. | `TIPS` |
| 레벨이 올랐을 때 'VEIL 추천'이 붙은 카드는 지금 스테이지에 잘 맞는 스킬입니다. | When you level up, the card marked "VEIL's pick" is a skill that suits the stage you're in. | `TIPS` |
| 체력이 가득할 때 모은 회복 조각은 네 개까지 남아 있다가, 다친 뒤에 저절로 쓰입니다. | Heal shards you pick up at full health are saved, up to four, and used automatically once you get hurt. | `TIPS` |
| 엔딩은 하나가 아닙니다. 다음번에는 드라이브를 다르게 처리해 보세요. | There's more than one ending. Next time, try doing something else with the drive. | `TIPS` |

## `GameState.gd`

게임 전체가 함께 쓰는 값과 규칙.

| 한국어 | English | 자리 |
|---|---|---|
| 침투 | Break-In | `ACTS` |
| 잠입 | Inside | `ACTS` |
| 핵심부 | The Core | `ACTS` |
| 추적 | Pursuit | `ACTS` |
| 대면 | Face to Face | `ACTS` |
| 마우스 왼쪽 | Left Click | `action_label` |
| 마우스 오른쪽 | Right Click | `action_label` |
| 마우스 가운데 | Middle Click | `action_label` |
| 왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 내려가기   X/RT : 사격   B/RB : 대시   Y : 스킬   START : 일시정지 | Left Stick/D-Pad : Move   A : Jump   ↓ : Drop   X/RT : Shoot   B/RB : Dash   Y : Skill   START : Pause | `controls_hint_line` |
| %s/%s : 이동   %s : 점프   %s : 내려가기   %s : 사격   %s : 대시   %s : 스킬   %s : 일시정지 | %s/%s : Move   %s : Jump   %s : Drop   %s : Shoot   %s : Dash   %s : Skill   %s : Pause | `controls_hint_line` |
| 체력 한 칸 회복 | One heart restored | `on_stage_clear` |
| 정찰 자료 획득<br>다음 스테이지의 숨은 레버와 보급품 표시 | Recon data acquired<br>Hidden levers and supplies marked in the next stage | `on_stage_clear` |

## `LevelUpOverlay.gd`

레벨업 시 호출.

| 한국어 | English | 자리 |
|---|---|---|
| 예비 체력 | Spare Heart | `show` |
| 스킬을 모두 익혔습니다. 대신 체력 칸이 하나 늘어납니다. | You've learned every skill. You get one more heart instead. | `show` |
| 응급 처치 | First Aid | `show` |
| 스킬을 모두 익혔습니다. 대신 체력을 %d칸 회복합니다. | You've learned every skill. You recover %d hearts instead. | `show` |
| 추가 점수 | Bonus Score | `show` |
| 스킬을 모두 익혔습니다. 대신 점수를 %d점 받습니다. | You've learned every skill. You get %d points instead. | `show` |
| 보상을 받으세요 | Claim Your Reward | `show` |
| 스킬을 고르세요 | Choose a Skill | `show` |
| 스킬 트리 보기 | View Skill Tree | `show` |
| VEIL 추천 | VEIL's pick | `_card` |

## `LeverInteractable.gd`

환경 퍼즐용 레버.

| 한국어 | English | 자리 |
|---|---|---|
| 사격 버튼으로 당기기 | Press Shoot to pull | `_build_visual` |

## `OrientationGuard.gd`

모바일 웹 가로 유도/강제 + 터치 기기 감지 + 탭 진행 헬퍼 (autoload).

| 한국어 | English | 자리 |
|---|---|---|
| 기기를 가로로 돌려 주세요 | Please rotate your device | `_render` |
| 화면 회전 잠금이 켜져 있으면 꺼 주세요 | If screen rotation is locked, unlock it. | `_render` |

## `PauseHelper.gd`

일시정지 층을 만들어 돌려준다.

| 한국어 | English | 자리 |
|---|---|---|
| 계속하기 | Resume | `build` |
| 스킬 트리 | Skill Tree | `build` |
| 설정 | Settings | `build` |
| 체력은 바로, 적의 수는 다음 방부터 바뀝니다. 이미 얻은 점수는 그대로입니다. | Hearts change right away. Enemy count changes from the next room. Points you already have stay as they are. | `build` |

## `Player.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 취소 | Cancel | `_hold_grenade` |

## `Settings.gd`

설정 창의 껍데기.

| 한국어 | English | 자리 |
|---|---|---|
| 조작법 | Controls | `_ready` |
| 화면과 소리 | Display & Audio | `_ready` |
| 접근성 | Accessibility | `_ready` |
| 진행 기록 | Save Data | `_ready` |
| 디버그 | Debug | `_ready` |
| LB/RB : 탭 전환 | LB/RB : Switch Tab | `_hint_text` |
| Q/E : 탭 전환 | Q/E : Switch Tab | `_hint_text` |

## `SkillTreeData.gd`

스킬 트리 · 3계열 × 여러 라인 × 3티어.

| 한국어 | English | 자리 |
|---|---|---|
| 생존 | Survival | `FAMILY_SURVIVAL` |
| 속사 | Rapid Fire | `is_open` |
| 20% 더 빨리 쏩니다. 쏘는 동안 발도 덜 느려집니다. | You shoot 20% faster. Shooting slows you down less, too. | `is_open` |
| 관통 | Pierce | `is_open` |
| 총알이 적 한 명을 뚫고 나가 뒤에 있는 적까지 맞힙니다. | Bullets go through one enemy and hit the next one behind. | `is_open` |
| 사격 강화 | Firepower | `is_open` |
| 총알 피해가 1에서 2로 늘어납니다. | Bullet damage goes up from 1 to 2. | `is_open` |
| 세 갈래 사격 | Triple Shot | `is_open` |
| 총알 세 발을 부채꼴로 쏩니다. 적 한 명에게는 한 발만 맞습니다. | Fires three bullets in a fan. Only one of them can hit each enemy. | `is_open` |
| 다섯 갈래 사격 | Five-Way Shot | `is_open` |
| 총알 다섯 발을 부채꼴로 쏩니다. | Fires five bullets in a fan. | `is_open` |
| 사거리 연장 | Long Barrel | `is_open` |
| 다섯 발이 45% 더 멀리 날아갑니다. | All five bullets fly 45% farther. | `is_open` |
| 폭발물 | Explosives | `is_open` |
| 스킬 버튼을 꾹 눌러 폭발물을 던집니다. 3.5초마다 한 번 쓸 수 있습니다. | Hold the skill button to throw. You can throw one every 3.5 seconds. | `is_open` |
| 폭발물+ | Bigger Blast | `is_open` |
| 폭발 범위가 30% 넓어집니다. 3초마다 쓸 수 있습니다. | The blast is 30% wider. You can throw one every 3 seconds. | `is_open` |
| 이중 충전 | Double Charge | `is_open` |
| 폭발물이 두 개까지 쌓입니다. 연달아 던질 수 있습니다. | You can store up to two explosives and throw them back to back. | `is_open` |
| 활강 | Glide | `is_open` |
| 점프를 누르고 있으면 천천히 떨어집니다. | Hold jump to fall slowly. | `is_open` |
| 삼단 점프 | Triple Jump | `is_open` |
| 공중에서 한 번 더 뛸 수 있습니다. 높이 떠 있는 노란 경험치에도 닿습니다. | Jump once more in midair. You can also reach the yellow XP floating high up. | `is_open` |
| 유도 사격 | Homing Shot | `is_open` |
| 공중에서 쏘면 총알 한 발이 적 쪽으로 조금 휘어집니다. | In midair, one of your bullets curves a little toward an enemy. | `is_open` |
| 대시 강화 | Quick Dash | `is_open` |
| 대시 쿨타임이 20% 줄어듭니다. | Your dash cooldown is 20% shorter. | `is_open` |
| 대시 거리+ | Long Dash | `is_open` |
| 대시로 30% 더 멀리 갑니다. | Your dash goes 30% farther. | `is_open` |
| 대시 무적 | Invincible Dash | `is_open` |
| 대시하는 내내 다치지 않습니다. 대시가 끝난 직후에도 잠깐은 안전합니다. | You can't be hurt while dashing, or for a moment after. | `is_open` |
| 체력 강화 | Extra Heart | `is_open` |
| 체력 칸이 하나 늘고, 한 칸 회복합니다. | Adds one heart and restores one. | `is_open` |
| 체력 강화+ | Extra Heart+ | `is_open` |
| 체력 칸이 하나 더 늘고, 한 칸 회복합니다. 맞은 뒤에는 1초 동안 다치지 않습니다. | Adds one more heart and restores one. After a hit, you can't be hurt for 1 second. | `is_open` |
| 슬로모션 | Slow Motion | `is_open` |
| 맞는 순간 시간이 잠깐 느려집니다. | Time slows for a moment when you're hit. | `is_open` |
| 비상 부활 | Revive | `is_open` |
| 쓰러지면 체력 한 칸으로 되살아납니다. 한 번 쓰면 사라집니다. | When you go down, you get back up with one heart. It's gone once you use it. | `is_open` |
| 부활 회복+ | Revive+ | `is_open` |
| 쓰러지면 체력 두 칸으로 되살아납니다. 한 번 쓰면 사라집니다. | When you go down, you get back up with two hearts. It's gone once you use it. | `is_open` |
| 부활 재충전 | Recharging Revive | `is_open` |
| 한 번 써도 사라지지 않습니다. 30초가 지나면 또 되살아날 수 있습니다. | It's no longer single-use. You can revive again after 30 seconds. | `is_open` |
| 방어막 | Barrier | `is_open` |
| 10초마다 방어막이 찹니다. 공격을 한 번 막아 줍니다. | A barrier charges every 10 seconds. It blocks one hit. | `is_open` |
| 방어막 가속 | Quick Barrier | `is_open` |
| 방어막이 6초마다 찹니다. | The barrier charges every 6 seconds. | `is_open` |
| 방어막 무적 | Lasting Barrier | `is_open` |
| 공격을 막은 뒤 0.6초 동안 다치지 않습니다. | You can't be hurt for 0.6 seconds after the barrier blocks a hit. | `is_open` |
| 대시 | Dash | `is_open` |
| 앞으로 짧게 돌진합니다. 출발하는 순간에는 맞아도 다치지 않습니다. | A short burst of speed. You can't be hurt at the start of it. | `is_open` |
| 더블 점프 | Double Jump | `is_open` |
| 공중에서 한 번 더 뜁니다. | Jump once more in midair. | `is_open` |

## `SkillTreeOverlay.gd`

전체 스킬 트리 열람 오버레이(독립).

| 한국어 | English | 자리 |
|---|---|---|
| 익힘 | Learned | `_layout` |
| 다음에 나올 수 있음 | May appear next | `_layout` |
| 잠김 | Locked | `_layout` |
| 레벨이 오를 때마다 전투, 이동, 생존 카드가 한 장씩 나옵니다. | Each level-up offers one card each from Combat, Movement and Survival. | `_layout` |
| 스킬을 고르면 세 단계의 효과가 여기에 보입니다. | Pick a skill to see what each of its three tiers does. | `_layout` |
| ←/→/↑/↓ : 둘러보기   ESC : 닫기 | ←/→/↑/↓ : Browse   ESC : Close | `_layout` |
| D-Pad/스틱 : 둘러보기   B : 닫기 | D-Pad/Stick : Browse   B : Close | `_layout` |
| %s (기본) | %s (Base) | `_bud_name` |
| %s 계열 | %s Branch | `_show_line_desc` |
| 기본 스킬 | Base Skill | `_show_line_desc` |
| (%d / 3단계) | (Tier %d of 3) | `_show_line_desc` |
| (잠김) | (Locked) | `_show_line_desc` |
| (다음에 나올 수 있음) | (may appear next) | `_show_line_desc` |
| (나중에 열림) | (unlocks later) | `opens` |
| (%d막부터) | (from Act %d) | `opens` |
| 눌러서 사용 | Active | `_step` |

## `Stage.gd`

스테이지 한 판.

| 한국어 | English | 자리 |
|---|---|---|
| 아까 정찰한 게 도움이 됐네요. 숨은 레버하고 보급품은 파란색으로 표시했습니다. | The scouting paid off. I've marked the hidden levers and supplies in blue. | `_ready` |

## `Title.gd`

제목과 메인 메뉴.

| 한국어 | English | 자리 |
|---|---|---|
| VEIL과 함께하는 침투 작전 | Break into SILO-7 with VEIL in your ear | `_build_press` |
| 화면을 누르세요 | Tap the screen | `_refresh_prompt` |
| 아무 키나 누르세요 | Press any key | `_refresh_prompt` |
| 아무 버튼이나 누르세요 | Press any button | `_refresh_prompt` |
| 이어하기 | Continue | `_build_main` |
| 새로 시작 | New Game | `_build_main` |
| 게임 시작 | Start Game | `_build_main` |
| 게임 종료 | Quit Game | `_build_main` |
| 검증 갤러리 | QA Gallery | `_build_main` |
| 언어 (Language) | Language | `_build_main` |
| 전설 요원 난이도가 열렸습니다. | Legendary Agent difficulty unlocked. | `_build_main` |
| 금색 스킨을 얻었습니다. 설정에서 바꾸세요. | Gold skin earned. Switch to it in Settings. | `_build_main` |
| F11 : 전체 화면 | F11 : Fullscreen | `_build_hint` |
| 뒤로 | Back | `_build_level` |
| 엔딩을 보면 금색 스킨을 얻습니다. | Reach an ending to earn the gold skin. | `_build_rules` |
| 보상 | Reward | `_build_rules` |
| 현장 요원이나 베테랑 요원으로 엔딩을 보면 열립니다. | Reach an ending as Field Agent or Veteran Agent to unlock this. | `_build_rules` |
| 전설 요원으로 시작하면 도중에 난이도를 바꿀 수 없습니다. | If you start as Legendary Agent, you can't change the difficulty later. | `_on_level_focused` |
| 난이도는 게임 중에도 바꿀 수 있습니다. | You can change the difficulty during the game. | `_on_level_focused` |
| 어디에서 시작할까요? | Where do you want to start? | `_build_doors` |
| 튜토리얼부터 | Play Tutorial | `_build_doors` |
| 바로 시작 | Skip Tutorial | `_build_doors` |
| 조작을 익힌 다음 첫 스테이지로 갑니다. | Learn the controls, then go to the first stage. | `_build_doors` |
| 첫 스테이지로 바로 갑니다. | Go straight to the first stage. | `_build_doors` |
| 하던 게임이 있습니다. 새로 시작하면 그 기록은 지워집니다. | You have a game in progress. Starting a new one erases it. | `_build_confirm` |
| ↑/↓ : 이동   ENTER/SPACE : 선택 | ↑/↓ : Move   ENTER/SPACE : Select | `_refresh_hint` |
| D-Pad/스틱 : 이동   A : 선택 | D-Pad/Stick : Move   A : Select | `_refresh_hint` |
| ↑/↓ : 이동   ENTER/SPACE : 선택   ESC : 뒤로 | ↑/↓ : Move   ENTER/SPACE : Select   ESC : Back | `_refresh_hint` |
| D-Pad/스틱 : 이동   A : 선택   B : 뒤로 | D-Pad/Stick : Move   A : Select   B : Back | `_refresh_hint` |
| 하늘색 스킨을 얻었습니다. 지금부터 적용됩니다. | Sky blue skin earned. You're wearing it now. | `_show_skin_unlock_toast` |
| 설정에 디버그 탭이 열렸습니다. | Debug tab unlocked in Settings. | `_show_debug_unlock_toast` |

## `TouchControls.gd`

모바일 터치 조작 오버레이 · 인게임(Stage)에 얹는 가상 버튼 패드.

| 한국어 | English | 자리 |
|---|---|---|
| 사격 | Shoot | `_build_buttons` |
| 점프 | Jump | `_build_buttons` |
| 스킬 | Skill | `_build_buttons` |
| 손전등 | Light | `_draw_button` |

## `Tutorial.gd`

튜토리얼 맵 디자인 (좌→우 진행)

| 한국어 | English | 자리 |
|---|---|---|
| 여기는 본부, VEIL입니다. 들리세요, 요원? 작전 전에 몸부터 푸세요. | This is VEIL at HQ. Do you read me, Agent? Warm up before the mission. | `_ready` |
| 내려가기 | Drop Down | `_build_signs` |
| 레벨 업 | Level Up | `_refresh_hud` |
| 스킬 사용 | Use a Skill | `_refresh_hud` |
| 튜토리얼 완료 | Tutorial Complete | `_refresh_hud` |
| 출구로 나가세요 | Head for the exit | `_refresh_hud` |
| 튜토리얼 %d/%d | Tutorial %d/%d | `_refresh_hud` |
| 발판으로 올라가 보세요. | Try getting up on the platform. | `_advance_to` |
| 표적입니다. 편하게 쏘세요. | These are targets. Take your time. | `_advance_to` |
| 저 둘을 잡으면 레벨이 올라요. 그때마다 스킬을 하나씩 고르세요. | Take down those two and you'll level up. Every time you do, you get to choose a skill. | `_advance_to` |
| 폭발물이에요. 꾹 눌렀다가 떼면 던집니다. | That's an explosive. Hold, then let go to throw it. | `_advance_to` |
| 누르고 있으면 떨어질 곳이 멀어졌다가 다시 가까워집니다. 원하는 곳에 왔을 때 떼세요. | While you hold, the landing spot moves away, then comes back. Let go when it's where you want it. | `_advance_to` |
| 가시는 대시로 지나가세요. ...훈련장인데 진짜 가시네요. | Dash across the spikes. ...This is a training room, and those are real spikes. | `_advance_to` |
| 다 됐어요. 출구로 나가면 바로 SILO-7입니다.<br>저도 준비됐습니다. ...아마도요. | That's everything. SILO-7 is right outside the exit.<br>I'm ready, too. ...I think. | `_advance_to` |
| 저기는 한 번 뛰어서는 못 올라가요. 공중에서 한 번 더 뛰세요. | You can't reach that in one jump. Jump again in midair. | `_teach_double` |
| 제일 높이 떴을 때 한 번 더 누르세요. | Press jump again at the top of your jump. | `_miss` |
| 맨 위에 있는 초록색 보석을 가져와야 문이 열립니다. | The door opens once you grab the green gem at the top. | `_physics_process` |
| 이 스킬은 훈련용이라 작전에는 못 가져갑니다. | This skill's only for training. You can't take it on the mission. | `_show_levelup` |
| 표적 둘 더 쏘기 | Shoot two more targets | `_build_skill_sign` |
| 꾹 눌러 던지기 | Hold to throw | `_build_skill_sign` |
| 패시브 | Passive | `_build_skill_sign` |
| %s 자동 적용<br>표적 둘 쏘기 | %s is always on<br>Shoot two targets | `_build_skill_sign` |
| 이 표적에는 총알이 통하지 않습니다. 폭발물을 던지세요. | Bullets don't work on this target. Throw an explosive. | `_show_skill_hint_toast` |
| 스킬 버튼으로 사용 | Use with the skill button | `_update_levelup_sign` |
| 누르지 않아도 적용됨 | Always on | `_update_levelup_sign` |
| %s 획득<br>%s | Got %s<br>%s | `_update_levelup_sign` |

## `arms/Arms.gd`

적이 들고 있다가 떨어뜨리는 총 셋.

| 한국어 | English | 자리 |
|---|---|---|
| 기관총 %d발 | Machine gun (%d) | `KINDS` |
| 기관총으로 바꾸기 (%d발) | Swap for machine gun (%d) | `KINDS` |
| 저격총 %d발 | Sniper rifle (%d) | `KINDS` |
| 저격총으로 바꾸기 (%d발) | Swap for sniper rifle (%d) | `KINDS` |

## `arms/FallenArm.gd`

바닥에 떨어진 총.

| 한국어 | English | 자리 |
|---|---|---|
| 총의 잠금은 제가 풀었습니다. 지나가면서 주우세요. | I've unlocked that gun. Pick it up on your way past. | `_process` |
| 저격총은 방패도 뚫고 뒤에 있는 적까지 맞힙니다. 적이 한 줄로 섰을 때 쏘세요. | The sniper rifle goes through shields and hits whoever is behind. Fire when they line up. | `_take` |

## `settings/SettingsAccessTab.gd`

접근성 탭.

| 한국어 | English | 자리 |
|---|---|---|
| 화면 밝기 | Screen Brightness | `_init` |
| 회색 칸 여섯 개가 모두 구분되도록 맞추세요. 기본값은 100%입니다. | Adjust it until you can tell all six gray boxes apart. The default is 100%. | `_init` |
| 배경 그림 | Background Art | `_init` |
| 배경이 산만하거나 눈이 피로하면 낮추세요. 요원과 적, 발판은 그대로 보입니다. 기본값은 100%입니다. | Lower this if the background is distracting or tiring on the eyes. The agent, enemies and platforms don't change. The default is 100%. | `_init` |
| 선명도 | Clarity | `_init` |
| 효과음 자막 | Sound Captions | `_init` |
| 적의 총소리나 폭발처럼 중요한 소리를 화면 오른쪽 위에 글로 보여 줍니다. 소리를 끄고 할 때 켜세요. | Shows important sounds, like gunfire and explosions, as text in the top right corner. Turn this on if you play with the sound off. | `_init` |
| 자막 표시 | Show Captions | `_init` |
| 흔들림과 번쩍임 | Screen Shake and Flashing | `_init` |
| 어지럽거나 눈이 부시면 끄세요. 꺼도 게임 규칙은 달라지지 않습니다. | Turn these off if they make you dizzy or hurt your eyes. It won't change how the game plays. | `_init` |
| 화면 흔들림 | Screen Shake | `_init` |
| 번쩍임과 글리치 | Flashing and Glitch Effects | `_init` |
| 밝기 | Brightness | `_make_brightness_row` |

## `settings/SettingsAvTab.gd`

설정 창의 그래픽 / 사운드 탭.

| 한국어 | English | 자리 |
|---|---|---|
| 기본 | Default | `GEARS` |
| 하늘색 | Sky Blue | `GEARS` |
| 금색 | Gold | `GEARS` |
| 요원 | Agent | `_init` |
| 스킨 | Skin | `_init` |
| 소리 | Audio | `_init` |
| 배경 음악 | Music | `_init` |
| 효과음 | Sound Effects | `_init` |
| 화면 | Display | `_make_display_section` |
| 전체 화면 | Fullscreen | `_make_display_section` |
| 터치하면 전체 화면으로 바꾸기 | Go Fullscreen on Touch | `_make_display_section` |
| 창 크기는 브라우저 창을 따라갑니다. | The game follows the size of your browser window. | `_make_display_section` |
| 창 크기 | Window Size | `_make_display_section` |
| 에디터에서 실행하면 창 크기가 바뀌지 않을 수 있습니다. | Window size may not change when you run the game from the editor. | `_make_display_section` |

## `settings/SettingsCreditsTab.gd`

크레딧 탭 · 패널에서 직접 띄우는 오버레이.

| 한국어 | English | 자리 |
|---|---|---|
| 누가 만들었고 어떤 음악과 글꼴을 썼는지 적어 두었습니다. 크레딧은 엔딩을 본 뒤에도 한 번 나옵니다. | See who made the game, plus its music and fonts. The credits also play once after an ending. | `_init` |
| 크레딧 보기 | View Credits | `_init` |

## `settings/SettingsDataTab.gd`

데이터 탭(모든 유저 노출) · 진행 데이터 초기화.

| 한국어 | English | 자리 |
|---|---|---|
| 저장 데이터 삭제 | Erase Save Data | `DATA_RESET_LABEL` |
| 정말 지울까요? 한 번 더 누르면 지워집니다. | Are you sure? Press again to erase. | `DATA_RESET_CONFIRM_LABEL` |
| 클리어 | Runs Completed | `_init` |
| 엔딩 | Endings | `_init` |
| 클리어 횟수와 엔딩, 이어하기 기록을 모두 지웁니다. 조작법과 화면, 소리, 접근성 설정은 그대로 둡니다. | This erases your completed runs, your endings and your saved game. Controls, display, sound and accessibility settings stay as they are. | `_init` |
| 지운 기록은 되살릴 수 없습니다. 지운 뒤에는 메인 메뉴로 돌아갑니다. | This can't be undone. You'll go back to the main menu. | `_init` |
| %d회 | %d | `refresh_status` |
| 기록 있음 | Saved | `refresh_status` |
| 기록 없음 | No record | `refresh_status` |

## `settings/SettingsKeybindTab.gd`

설정 창의 조작법 탭.

| 한국어 | English | 자리 |
|---|---|---|
| 왼쪽으로 이동 | Move Left | `ACTIONS` |
| 왼쪽 스틱/D-Pad | Left Stick/D-Pad | `ACTIONS` |
| 오른쪽으로 이동 | Move Right | `ACTIONS` |
| 스킬 (폭발물) | Skill (Explosives) | `ACTIONS` |
| 일시정지 | Pause | `ACTIONS` |
| 컨트롤러 | Controller | `_init` |
| 칸을 누른 뒤 새 키나 마우스 버튼을 누르면 바뀝니다.<br>칸에 적혀 있지 않아도 위 방향키(점프), 마우스 왼쪽(사격), Shift(대시), 마우스 오른쪽(스킬)은 쓸 수 있습니다. | Select a box, then press a new key or mouse button to change it.<br>Up (jump), left click (shoot), Shift (dash) and right click (skill) work too. | `_init` |
| 기본값으로 되돌리기 | Reset to Defaults | `_init` |
| 마우스 X1 | Mouse X1 | `_event_label` |
| 마우스 X2 | Mouse X2 | `_event_label` |
| 마우스 버튼 %d | Mouse Button %d | `_event_label` |
| 패드 A | Pad A | `_event_label` |
| 패드 B | Pad B | `_event_label` |
| 패드 X | Pad X | `_event_label` |
| 패드 Y | Pad Y | `_event_label` |
| 패드 LB | Pad LB | `_event_label` |
| 패드 RB | Pad RB | `_event_label` |
| 패드 BACK | Pad BACK | `_event_label` |
| 패드 START | Pad START | `_event_label` |
| 패드 위 | D-Pad Up | `_event_label` |
| 패드 아래 | D-Pad Down | `_event_label` |
| 패드 왼쪽 | D-Pad Left | `_event_label` |
| 패드 오른쪽 | D-Pad Right | `_event_label` |
| 패드 버튼 %d | Pad Button %d | `_event_label` |
| 좌스틱 오른쪽 | L-Stick Right | `_event_label` |
| 좌스틱 왼쪽 | L-Stick Left | `_event_label` |
| 좌스틱 아래 | L-Stick Down | `_event_label` |
| 좌스틱 위 | L-Stick Up | `_event_label` |
| 우스틱 오른쪽 | R-Stick Right | `_event_label` |
| 우스틱 왼쪽 | R-Stick Left | `_event_label` |
| 우스틱 아래 | R-Stick Down | `_event_label` |
| 우스틱 위 | R-Stick Up | `_event_label` |
| 패드 LT | Pad LT | `_event_label` |
| 패드 RT | Pad RT | `_event_label` |
| 축 %d %s | Axis %d %s | `_event_label` |
| 새 키를 누르세요 | Press a new key | `_on_key_button_pressed` |

## `settings/SettingsWidgets.gd`

설정 창의 부품을 만드는 곳.

| 한국어 | English | 자리 |
|---|---|---|
| 켜짐 | On | `on_off` |
| 꺼짐 | Off | `on_off` |

## `state/Difficulty.gd`

| 한국어 | English | 자리 |
|---|---|---|
| 견습 요원 | Trainee Agent | `NAMES` |
| 신입 요원 | Rookie Agent | `NAMES` |
| 현장 요원 | Field Agent | `NAMES` |
| 베테랑 요원 | Veteran Agent | `NAMES` |
| 전설 요원 | Legendary Agent | `NAMES` |
| 매우 쉬움 | Very Easy | `PLAIN` |
| 쉬움 | Easy | `PLAIN` |
| 보통 | Normal | `PLAIN` |
| 어려움 | Hard | `PLAIN` |
| 하드코어 | Hardcore | `PLAIN` |
| 맞아도 체력이 줄지 않고, 적이 적게 나옵니다. | Hits don't cost you hearts, and there are fewer enemies. | `ABOUT` |
| 체력이 5칸이고 적이 조금 적게 나오며, 쓰러지면 그 스테이지부터 다시 시작합니다. | You have 5 hearts and face slightly fewer enemies. If you go down, you restart from that stage. | `ABOUT` |
| 체력이 3칸이고, 쓰러지면 그 막의 첫 스테이지부터 다시 시작합니다. | You have 3 hearts. If you go down, the act starts over. | `ABOUT` |
| 현장 요원과 규칙이 같고, 적이 더 많이 나옵니다. | Same rules as Field Agent, with more enemies. | `ABOUT` |
| 적의 수는 베테랑 요원과 같고, 쓰러지면 게임을 처음부터 다시 시작합니다. | As many enemies as Veteran Agent. Go down once and the game starts over. | `ABOUT` |
| 체력 | Hearts | `RULES` |
| 쓰러지면 | If downed | `RULES` |
| 적 | Enemies | `RULES` |
| 해당 없음 | You can't be downed | `FALLEN` |
| 그 스테이지부터 다시 시작합니다. | You restart from that stage | `FALLEN` |
| 그 막의 첫 스테이지부터 다시 시작합니다. | You restart from the act's first stage | `FALLEN` |
| 게임을 처음부터 다시 시작합니다. | You restart the whole game | `FALLEN` |
| 적게 나옵니다. | Fewer | `FOES` |
| 조금 적게 나옵니다. | Slightly fewer | `FOES` |
| 기본 수만큼 나옵니다. | The normal number | `FOES` |
| 더 많이 나옵니다. | More | `FOES` |
| 맞아도 줄지 않습니다. | Hits don't cost any | `rules` |
| %d칸 | %d | `rules` |
| %d배 | x%d | `rules` |

## `ui/LevelList.gd`

하는 도중에 난이도를 바꾸는 창.

| 한국어 | English | 자리 |
|---|---|---|
| 전설 요원은 게임을 새로 시작할 때만 고를 수 있습니다. | Legendary Agent can only be chosen when starting a new game. | `_layout` |
| 점수 %d배 | Score x%d | `_row` |

## `ui/PausePage.gd`

일시정지 화면의 알맹이.

| 한국어 | English | 자리 |
|---|---|---|
| 손전등, 길게 누르면 폭발물 | Light, hold for explosives | `_keys` |
| 고위험 | High risk | `_status` |

## `ui/PlaceCard.gd`

맵 선택 화면에 거는 한 장소.

| 한국어 | English | 자리 |
|---|---|---|
| 위험 | Risk | `_facts` |
| 누군가의 추천 | Someone's pick | 옛 VEIL, `_badge` |
| 시간 제한 | Time limit | 옛 VEIL, `_badge` |

## `ui/RunMark.gd`

기다리는 화면의 오른쪽 아래에서 달리는 요원과, 그 옆의 받은 만큼(%).

| 한국어 | English | 자리 |
|---|---|---|
| 네트워크 연결이 원활하지 않습니다 | Your connection is unstable | `of` |

## `ui/WaitCover.gd`

웹에서 방의 그림을 받는 동안 보이는 화면.

| 한국어 | English | 자리 |
|---|---|---|
| 훈련장 | Training Room | `_build` |
