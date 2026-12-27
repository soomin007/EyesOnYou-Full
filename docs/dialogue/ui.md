# Eyes on You 대사집, 화면 문구

> 한국어 칸은 코드의 글자열 그대로다. 코드에서 글을 고치면 이 파일도 같은 커밋에서 고친다.
> 줄이 있는 자리는 줄 번호 대신 파일과 함수 이름으로 적는다.
> 영어 칸은 게임이 읽는 `locale/en.po` 와 같은 글이다. 말투와 낱말은 `docs/design/ui_text.md` 를 따른다.
> 줄바꿈은 ⏎ 로 적었다. `%d` 와 `%s` 자리에는 수나 이름이 들어간다.
>
> 화자는 따로 적지 않으면 게임 화면의 안내다. VEIL 이 말하는 절은 5.3, 5.4, 5.5, 6.1b, 8.2 이고
> 그 말투는 `docs/design/dialogue_voice.md` 를 따른다.
>
> 여기에는 타이틀, 설정, 일시정지, 쓰러진 뒤의 화면, 레벨 업, 스킬, 적의 이름, 튜토리얼, 놀이 중의 표시,
> 기기 방향 안내, 효과음 자막을 싣는다. 방 안의 무전은 `veil_ingame.md`, 라이벌은 `rival.md`,
> 브리핑과 루트 화면은 `briefing_routes.md`, 결말과 크레딧은 `endings.md`, 문서와 복도는 `story_docs.md` 에 있다.
> 개발할 때만 보이는 글(연습장, 디버그 탭, 검증 갤러리 단추)은 싣지 않는다.

---

## 1. 타이틀 화면

### 1.1 첫 화면 (`Title.gd` `_build_main` `_refresh_hint` `_build_hint` `_build_news`)

제목 `EYES ON YOU` 는 그림이고 옮기지 않는다.

| 자리 | KO | EN |
|---|---|---|
| 제목 밑의 소개 | VEIL과 함께하는 침투 작전 | Break into SILO-7 with VEIL in your ear |
| 제목 화면의 안내, 키보드 | 아무 키나 누르세요 | Press any key |
| 제목 화면의 안내, 패드 | 아무 버튼이나 누르세요 | Press any button |
| 제목 화면의 안내, 터치 | 화면을 누르세요 | Tap the screen |
| 단추 | 게임 시작 | Start Game |
| 단추, 이어서 할 기록이 있을 때 | 이어하기 | Continue |
| 단추, 결말을 한 번 본 뒤 | 기록 재진입 | Restore a Record |
| 단추 | 설정 | Settings |
| 단추 | 피드백 보내기 | Send Feedback |
| 단추, 고를 언어가 둘 이상일 때. 못 읽는 언어로 켜져도 찾도록 영어를 함께 적는다 | 언어 (Language) | Language |
| 단추, 웹이 아닐 때 | 게임 종료 | Quit Game |
| 아래쪽 조작 안내, 키보드 | ↑/↓ : 이동   ENTER : 선택 | ↑/↓ : Move   ENTER : Select |
| 아래쪽 조작 안내, 패드 | D-Pad/스틱 : 이동   A : 선택 | D-Pad/Stick : Move   A : Select |
| 조작 안내 옆, 창으로 켰을 때 | F11 : 전체 화면 | F11 : Fullscreen |

### 1.2 모드 고르기 (`Title.gd` `_build_mode`)

문 두 개가 나란히 서 있고, 문 밑에 모드의 이름과 설명 한 줄, 다른 점 네 줄이 보인다.
스테이지 수는 일반 모드 9, 스토리 모드 5 로 나온다. 일반 모드에 막이 더 있다는 것은 4막에 들어설 때까지 알리지 않는다.

| 자리 | KO | EN |
|---|---|---|
| 위쪽의 물음 | 어느 모드로 시작할까요? | Choose a Mode |
| 왼쪽 문의 이름 | 일반 모드 | Normal Mode |
| 왼쪽 문의 설명 | 쓰러지면 그 막의 첫 스테이지로 돌아갑니다. | If you go down, the act starts over. |
| 왼쪽 문, 첫째 줄 | 체력 3칸 | 3 hearts |
| 두 문, 둘째 줄 | 스테이지 %d개 | %d stages |
| 왼쪽 문, 셋째 줄 | 보스전 3단계까지 | 3-phase boss fight |
| 왼쪽 문, 넷째 줄 | 모든 종류의 적 | Every enemy type |
| 오른쪽 문의 이름 | 스토리 모드 | Story Mode |
| 오른쪽 문의 설명 | 쓰러지지 않고 이야기를 끝까지 볼 수 있습니다. | See the whole story without dying. |
| 오른쪽 문, 첫째 줄 | 체력이 줄지 않음 | No health loss |
| 오른쪽 문, 셋째 줄 | 보스전 1단계만 | 1-phase boss fight |
| 오른쪽 문, 넷째 줄 | 드론 없음 | No drones |
| 단추 | 뒤로 | Back |

### 1.3 문마다 있는 시작 단추와 새로 시작할지 묻는 창 (`Title.gd` `_start_keys` `_build_confirm`)

| 자리 | KO | EN |
|---|---|---|
| 단추 | 튜토리얼부터 | Play Tutorial |
| 단추 | 바로 시작 | Skip Tutorial |
| 이어서 할 기록이 있는데 게임 시작을 눌렀을 때 | 하던 게임이 있습니다. 새로 시작하면 그 기록은 지워집니다. | You have a game in progress. Starting a new one erases it. |
| 단추 | 새로 시작 | New Game |
| 단추 | 취소 | Cancel |

### 1.4 숨은 것이 열렸을 때의 알림 (`Title.gd` `_show_skin_unlock_toast` `_show_debug_unlock_toast`)

| 맥락 | KO | EN |
|---|---|---|
| 숨은 명령을 입력했을 때 | 숨은 장비 색이 열렸습니다. 다음 게임부터 적용됩니다. | Hidden gear color unlocked. You'll wear it from your next game on. |
| 개발용 탭을 열었을 때 | 설정에 디버그 탭이 열렸습니다. | Debug tab unlocked in Settings. |

---

## 2. 요령 (`GameInfo.gd`)

### 2.1 최근 업데이트

업데이트 내역 화면은 2026-12-28에 없앴다. 너무 난잡하고 과하다는 말을 두 번 들었고, 처음 온 사람에게는 필요 없는 글이다. 그때까지 실렸던 글은 [release/changes_2026.md](../release/changes_2026.md)에 모두 있다.

### 2.2 방에 들어가기 전의 요령 (`GameInfo.gd` `TIPS`)

브리핑 화면 맨 아래에 `TIP` 이라는 이름표와 함께 한 번에 한 줄씩 나온다. 1번은 튜토리얼에서 배우는 것이라 튜토리얼을 마친 사람에게는 나오지 않는다.

| 순서 | KO | EN |
|---|---|---|
| 1 | 공중에서 점프를 한 번 더 누르면 더 높이 뜁니다. 높은 발판은 더블 점프로 오르세요. | Press jump again in midair to go higher. Use a double jump for the high platforms. |
| 2 | 적의 머리 위에 느낌표가 뜨면 들킨 것입니다. 등 뒤로 돌아가면 들키지 않고 가까이 갈 수 있습니다. | An exclamation mark over an enemy means it has seen you. Come up behind it and you won't be noticed. |
| 3 | 대시하는 순간에는 다치지 않습니다. 총알이 코앞에 왔을 때 대시하면 그대로 지나갑니다. | You can't be hurt at the start of a dash. Dash just as a bullet reaches you and it passes right through. |
| 4 | 적을 모두 잡지 않아도 됩니다. 대부분의 방은 출구까지만 가면 지나갈 수 있습니다. | You don't have to take down every enemy. In most rooms, getting to the exit is enough. |
| 5 | 방패병은 앞에서 쏜 총알을 막습니다. 뒤로 돌아가서 쏘거나, 폭발물이 있으면 던지세요. | Shield guards block bullets from the front. Get behind them and shoot, or throw an explosive if you have one. |
| 6 | 가까이에서 적을 잡으면 회복 조각이 날아옵니다. 네 개를 모으면 체력 한 칸이 찹니다. | Take down an enemy up close and a heal shard flies to you. Four of them restore one heart. |
| 7 | 적의 공격이 닿기 직전에 대시하면 시간이 잠깐 느려지고 회복 조각을 하나 얻습니다. | Dash right before an enemy's attack lands and time slows for a moment. You also get a heal shard. |
| 8 | 저격수의 조준선이 하얗게 변하며 멈추면 곧 쏩니다. 그때 뛰거나 발판에서 내려서면 빗나갑니다. | When a sniper's aim line stops and turns white, it fires. Jump or drop off the platform and it misses. |
| 9 | 드론은 밑에서 점프해도 따라 올라오지 않습니다. 옆으로 비켜서 더블 점프로 같은 높이까지 뛰어올라 쏘세요. | Drones don't rise when you jump. Step aside, double jump to their level, then shoot. |
| 10 | 방패병이 방패로 밀친 직후에는 앞이 빕니다. 피한 다음 바로 쏘세요. | A shield guard's front is open right after it shoves. Dodge the shove, then shoot. |
| 11 | 레벨이 올랐을 때 'VEIL 추천'이 붙은 카드는 지금 스테이지에 잘 맞는 스킬입니다. | When you level up, the card marked "VEIL's pick" is a skill that suits the stage you're in. |
| 12 | 쏘는 동안에는 발이 느려집니다. 빨리 움직여야 할 때는 잠깐 사격을 멈추세요. | You move slower while you shoot. When you need to move fast, stop shooting for a moment. |
| 13 | 체력이 가득할 때 모은 회복 조각은 네 개까지 남아 있다가, 다친 뒤에 저절로 쓰입니다. | Heal shards you pick up at full health are saved, up to four, and used automatically once you get hurt. |
| 14 | 활강은 점프를 누르고 있는 동안만 이어집니다. 손을 떼면 바로 떨어집니다. | You glide only while you hold jump. Let go and you drop. |
| 15 | 결말은 하나가 아닙니다. 다음번에는 드라이브를 다르게 처리해 보세요. | There's more than one ending. Next time, try doing something else with the drive. |

---

## 3. 설정 (`Settings.gd`, 탭의 내용은 `scripts/settings/`)

### 3.1 틀 (`Settings.gd` `_ready` `_hint_text`, `SettingsWidgets.gd` `on_off`)

| 자리 | KO | EN |
|---|---|---|
| 창 제목 | 설정 | Settings |
| 탭 | 조작법 | Controls |
| 탭 | 화면과 소리 | Display & Audio |
| 탭 | 접근성 | Accessibility |
| 탭 | 진행 기록 | Save Data |
| 탭 | 크레딧 | Credits |
| 단추 | 닫기 | Close |
| 탭을 넘기는 안내, 키보드 | Q/E : 탭 전환 | Q/E : Switch Tab |
| 탭을 넘기는 안내, 패드 | LB/RB : 탭 전환 | LB/RB : Switch Tab |
| 스위치 옆의 글 | 켜짐 | On |
| 스위치 옆의 글 | 꺼짐 | Off |

### 3.2 조작법 탭 (`SettingsKeybindTab.gd` `ACTIONS` `_init` `_event_label` `_on_key_button_pressed`)

| 자리 | KO | EN |
|---|---|---|
| 동작 | 왼쪽으로 이동 | Move Left |
| 동작 | 오른쪽으로 이동 | Move Right |
| 동작 | 점프 | Jump |
| 동작 | 사격 | Shoot |
| 동작 | 대시 | Dash |
| 동작 | 스킬 (폭발물) | Skill (Explosives) |
| 동작 | 일시정지 | Pause |
| 표의 둘째 칸 이름 | Xbox 컨트롤러 | Xbox Controller |
| 이동 줄의 패드 칸 | 왼쪽 스틱/D-Pad | Left Stick/D-Pad |
| 표 아래의 설명 | 칸을 누른 뒤 새 키나 마우스 버튼을 누르면 바뀝니다.⏎칸에 적혀 있지 않아도 위 방향키(점프), 마우스 왼쪽(사격), Shift(대시), 마우스 오른쪽(스킬)은 쓸 수 있습니다. | Select a box, then press a new key or mouse button to change it.⏎Up (jump), left click (shoot), Shift (dash) and right click (skill) work too. |
| 단추 | 기본값으로 되돌리기 | Reset to Defaults |
| 키를 기다리는 칸 | 새 키를 누르세요 | Press a new key |
| 키 이름 | 마우스 왼쪽 | Left Click |
| 키 이름 | 마우스 오른쪽 | Right Click |
| 키 이름 | 마우스 가운데 | Middle Click |
| 키 이름 | 마우스 X1 | Mouse X1 |
| 키 이름 | 마우스 X2 | Mouse X2 |
| 키 이름 | 마우스 버튼 %d | Mouse Button %d |
| 키 이름 | 패드 A | Pad A |
| 키 이름 | 패드 B | Pad B |
| 키 이름 | 패드 X | Pad X |
| 키 이름 | 패드 Y | Pad Y |
| 키 이름 | 패드 LB | Pad LB |
| 키 이름 | 패드 RB | Pad RB |
| 키 이름 | 패드 LT | Pad LT |
| 키 이름 | 패드 RT | Pad RT |
| 키 이름 | 패드 BACK | Pad BACK |
| 키 이름 | 패드 START | Pad START |
| 키 이름 | 패드 위 | D-Pad Up |
| 키 이름 | 패드 아래 | D-Pad Down |
| 키 이름 | 패드 왼쪽 | D-Pad Left |
| 키 이름 | 패드 오른쪽 | D-Pad Right |
| 키 이름 | 패드 버튼 %d | Pad Button %d |
| 키 이름 | 좌스틱 위 | L-Stick Up |
| 키 이름 | 좌스틱 아래 | L-Stick Down |
| 키 이름 | 좌스틱 왼쪽 | L-Stick Left |
| 키 이름 | 좌스틱 오른쪽 | L-Stick Right |
| 키 이름 | 우스틱 위 | R-Stick Up |
| 키 이름 | 우스틱 아래 | R-Stick Down |
| 키 이름 | 우스틱 왼쪽 | R-Stick Left |
| 키 이름 | 우스틱 오른쪽 | R-Stick Right |
| 키 이름, 이름이 없는 축 | 축 %d %s | Axis %d %s |

### 3.3 화면과 소리 탭 (`SettingsAvTab.gd` `_init` `_make_display_section`)

| 자리 | KO | EN |
|---|---|---|
| 묶음 제목 | 화면 | Display |
| 스위치 | 전체 화면 | Fullscreen |
| 스위치. 모든 기기에 보이지만 터치 기기에서만 동작한다 | 터치하면 전체 화면으로 바꾸기 | Go Fullscreen on Touch |
| 웹에서만 | 창 크기는 브라우저 창을 따라갑니다. | The game follows the size of your browser window. |
| 막대 | 창 크기 | Window Size |
| 에디터에서만 | 에디터에서 실행하면 창 크기가 바뀌지 않을 수 있습니다. | Window size may not change when you run the game from the editor. |
| 묶음 제목, 숨은 색을 연 뒤 | 요원 | Agent |
| 스위치, 숨은 색을 연 뒤 | 숨은 장비 색 | Hidden Gear Color |
| 묶음 제목 | 소리 | Audio |
| 막대 | 배경 음악 | Music |
| 막대 | 효과음 | Sound Effects |

### 3.4 접근성 탭 (`SettingsAccessTab.gd` `_init` `_make_brightness_row`)

효과음 자막을 켜면 화면 오른쪽 위에 13절의 `효과음 자막 예시` 가 한 번 뜬다.

| 자리 | KO | EN |
|---|---|---|
| 묶음 제목 | 언어 (Language) | Language |
| 묶음 제목 | 화면 밝기 | Screen Brightness |
| 회색 칸 여섯 개 위의 설명 | 회색 칸 여섯 개가 모두 구분되도록 맞추세요. 기본값은 100%입니다. | Adjust it until you can tell all six gray boxes apart. The default is 100%. |
| 막대 | 밝기 | Brightness |
| 묶음 제목 | 효과음 자막 | Sound Captions |
| 설명 | 적의 총소리나 폭발처럼 중요한 소리를 화면 오른쪽 위에 글로 보여 줍니다. 소리를 끄고 할 때 켜세요. | Shows important sounds, like gunfire and explosions, as text in the top right corner. Turn this on if you play with the sound off. |
| 스위치 | 자막 표시 | Show Captions |
| 묶음 제목 | 흔들림과 번쩍임 | Screen Shake and Flashing |
| 설명 | 어지럽거나 눈이 부시면 끄세요. 꺼도 게임 규칙은 달라지지 않습니다. | Turn these off if they make you dizzy or hurt your eyes. It won't change how the game plays. |
| 스위치 | 화면 흔들림 | Screen Shake |
| 스위치 | 번쩍임과 화면 깨짐 | Flashing and Glitch Effects |

### 3.5 진행 기록 탭 (`SettingsDataTab.gd` `_init` `refresh_status`)

| 자리 | KO | EN |
|---|---|---|
| 칸 이름 | 완주 | Runs Completed |
| 완주 칸의 값 | %d회 | %d |
| 칸 이름 | 결말 | Endings |
| 칸 이름 | 이어하기 | Continue |
| 이어하기 칸의 값 | 있음 | Available |
| 이어하기 칸의 값 | 없음 | None |
| 설명 | 완주 횟수와 결말, 이어하기 기록을 모두 지웁니다. 조작법과 화면, 소리, 접근성 설정은 그대로 둡니다. | This erases your completed runs, your endings and your saved game. Controls, display, sound and accessibility settings stay as they are. |
| 단추 | 진행 기록 지우기 | Erase Save Data |
| 한 번 누른 뒤의 단추 | 정말 지울까요? 한 번 더 누르면 지워집니다. | Are you sure? Press again to erase. |
| 붉은 글 | 지운 기록은 되살릴 수 없습니다. 지운 뒤에는 메인 메뉴로 돌아갑니다. | This can't be undone. You'll go back to the main menu. |

### 3.6 크레딧 탭 (`SettingsCreditsTab.gd` `_init`)

| 자리 | KO | EN |
|---|---|---|
| 설명 | 누가 만들었고 어떤 음악과 글꼴을 썼는지 적어 두었습니다. 크레딧은 결말을 본 뒤에도 한 번 나옵니다. | See who made the game, plus its music and fonts. The credits also play once after an ending. |
| 단추 | 크레딧 보기 | View Credits |

---

## 3.9 장면 대화의 조작 안내 (`StoryDialogue.gd` `_ready`)

대화 창의 오른쪽 아래에 있다. 넘기는 키를 길게 누르면 글이 보랏빛으로 차오르고, 0.55초 뒤에 장면을 건너뛴다.

| 기기 | KO | EN |
|---|---|---|
| 키보드 | SPACE : 다음   ESC : 건너뛰기 | SPACE : Next   ESC : Skip |
| 터치 | 탭: 다음   길게 누르기: 건너뛰기 | Tap: Next   Hold: Skip |

---

## 4. 일시정지 (`PauseHelper.gd` `build`, `ui/PausePage.gd`)

왼쪽에 단추, 오른쪽에 지금 있는 방과 체력, 익힌 스킬이 보인다. `STAGE`, `SCORE`, `LV`, `XP` 는 옮기지 않는다.

| 자리 | KO | EN |
|---|---|---|
| 제목 | 일시정지 | Pause |
| 단추 | 계속하기 | Resume |
| 단추 | 스킬 트리 | Skill Tree |
| 단추 | 설정 | Settings |
| 단추 | 메인 메뉴로 | Main Menu |
| 방 이름 옆, 위험도가 높은 방일 때 | 고위험 | High risk |

---

## 5. 사망 화면

### 5.1 고정 문구 (`Death.gd` `_ready` `_layout` `_done_hint` `_boss_resume_line`)

제목 `MISSION FAILED` 와 화자 이름 `VEIL` 은 옮기지 않는다.

| 자리 | KO | EN |
|---|---|---|
| 쓰러진 횟수 | 사망 횟수  %d | Deaths  %d |
| 단추 | 다시 시도 | Try Again |
| 단추 | 메인 메뉴 | Main Menu |
| 키보드 안내 | SPACE : 다시 시도   ESC : 메인 메뉴 | SPACE : Try Again   ESC : Main Menu |
| 패드 안내 | A : 다시 시도   B : 메인 메뉴 | A : Try Again   B : Main Menu |
| 어디서 다시 시작하는지 | %d막 첫 스테이지부터 다시 시작 | Restart from the first stage of Act %d |
| 어디서 다시 시작하는지, 보스전 첫 단계 | 보스전 처음부터 다시 시작 | Restart the boss fight from the beginning |
| 어디서 다시 시작하는지, 보스전 2, 3단계 | 보스전 %d단계부터 다시 시작 | Restart the boss fight from phase %d |
| 어디서 다시 시작하는지, 폐쇄 지하철의 선로 | 터널 입구부터 다시 시작 | Restart from the tunnel entrance |
| 어디서 다시 시작하는지, 폐쇄 지하철의 달리는 열차 | 열차에 올라탄 자리부터 다시 시작 | Restart from where you boarded the train |
| 어디서 다시 시작하는지, 폐쇄 지하철의 하역장 | 하역장부터 다시 시작 | Restart from the loading yard |

### 5.2 사망 원인 (`Death.gd` `_layout`)

제목 바로 밑에 한 줄로 나온다. 적의 이름(정찰병, 저격수, 드론, 자폭병, 방패병, 유탄병)과 장치의 이름(포탑, 열차, 증기, 전기, 화물 추, 스캔 빔)은 지도의 카드에서 쓰는 말을 그대로 쓴다.
그 밖의 이름은 아래와 같다. 요원을 때리는 코드가 `Player.take_hit` 의 셋째 값으로 이름을 대고, 대지 않으면 `tools/name_lint.py` 가 알려 준다.

| 자리 | KO | EN |
|---|---|---|
| 이름 앞의 라벨 | 사망 원인 | Killed by |
| 반응로 제어실의 코어가 부서졌을 때, 라벨 없이 | 지키던 코어가 부서짐 | The core was destroyed |
| 바닥의 가시 | 가시 | Spikes |
| VEIL 이 건드리지 못하는 포탑 | 자동 포탑 | Automatic turret |
| 바닥에 붙은 불 | 불길 | Fire |
| 천장이 부서져 떨어지는 조각 | 떨어지는 잔해 | Falling debris |
| 붕괴 갱도의 바위 | 떨어지는 바위 | Falling rock |
| 붕괴 갱도와 붕괴 회랑에서 뒤쫓아 오는 잔해 | 붕괴에 휩쓸림 | The cave-in |
| 응축기 구역의 배관 | 배관의 뜨거운 물 | Scalding water from the pipes |
| 배수 펌프장의 방류구 | 방류구의 물줄기 | Water from an outlet |
| 옛 배수로의 물 | 차오른 물 | Rising water |
| 폐쇄 지하철의 들보 | 노란 들보 | Yellow beam |
| 붕괴 갱도에서 뛰어내릴 때 | 구덩이에 떨어짐 | A fall into the pit |
| 최종 보스 | 보스의 팔 | Boss's arm |
| 최종 보스 | 보스의 머리 | Boss's head |
| 최종 보스 | 보스의 총알 | Boss's gunfire |
| 최종 보스 | 달아오른 케이블 | Red-hot cable |
| SENTINEL | 보스의 폭탄 | Boss's bomb |
| SENTINEL | 보스의 미사일 | Boss's missile |
| SENTINEL | 보스의 내리찍기 | Boss's slam |
| SENTINEL | 보스와 부딪힘 | Running into the boss |
| SENTINEL | 보스의 자폭 | Boss's self-destruct |

### 5.3 처음 당한 까닭 (`VeilDialogue.gd` `DEATH_TIP` `death_tip`)

화자는 VEIL 이다. 그 까닭으로 처음 쓰러졌을 때 평생 한 번만 나온다. 바로 위에 '사망 원인'과 그 이름이 보인다. 두 번째부터는 5.4 와 5.5 의 줄이 나온다.

| 사망 원인 | KO | EN |
|---|---|---|
| 정찰병 | 가까이 붙으면 들이받습니다. 붉게 깜빡일 때 뛰어넘으십시오. | Get close and it rams you. When it flashes red, jump over it. |
| 저격수 | 조준선이 하얘지면 더는 안 따라옵니다. 그때 비키십시오. | When the aiming line turns white, it stops following you. Move then. |
| 드론 | 달리는 쪽 앞에다 폭탄을 떨어뜨립니다. 떨어지는 게 보이면 돌아서십시오. | It drops bombs ahead of where you're running. When you see one fall, turn around. |
| 자폭병 | 자폭병은 총에 맞고도 몇 걸음 더 옵니다. 멀리 있을 때 쏘고 물러서십시오. | A bomber takes a few more steps after you shoot it. Shoot from far away, then back up. |
| 방패병 | 방패를 뒤로 빼면 곧 밀칩니다. 그때 뛰어넘으면 등이 보입니다. | When the shield pulls back, a shove is coming. Jump over it then and you'll see its back. |
| 유탄병 | 유탄은 엄폐물을 넘어옵니다. 숨지 말고 붙으십시오. | Grenades come over cover. Don't hide. Get in close. |
| 포탑 | 포탑 밑에 접속함이 있습니다. 세 발이면 끊기고, 그다음부터는 제가 씁니다. | There's a junction box under the turret. Three shots cut it, and from then on I use it. |
| 자동 포탑 | 저건 케이블이 없어서 저도 못 건드립니다. 쏘고 쉴 때 지나가십시오. | That one has no cable, so I can't touch it either. Go past when it stops firing. |
| 전기 | 양쪽에서 불꽃이 튀면 곧 전기가 흐릅니다. 그때 뛰어오르십시오. | When it sparks at both ends, the current comes next. Jump then. |
| 증기 | 구멍이 주황색으로 달아오르면 곧 뿜습니다. 그 위만 피하십시오. | When a vent glows orange, it's about to blow. Just stay off the top of it. |
| 화물 추 | 밑에 들어가면 떨어집니다. 덜컹하면 바로 빠져나오십시오. | Walk under it and it drops. When it clunks, get out right away. |
| 열차 | 열차는 소리가 먼저 옵니다. 들리면 높은 데로 올라가십시오. | You hear a train before you see it. When you do, get up high. |
| 노란 들보 | 들보는 지붕 바로 위를 지나갑니다. 숙이지 말고 뛰십시오. | The beams pass right over the roof. Don't duck. Jump. |
| 구덩이에 떨어짐 | 끝까지 가서 뛰십시오. 일찍 뛰면 못 건넙니다. | Go right to the edge, then jump. Jump early and you won't make it. |
| 떨어지는 바위 | 떨어질 자리가 먼저 보입니다. 거기만 비우십시오. | You can see where it'll land before it falls. Just don't be there. |
| 떨어지는 잔해 | 떨어질 자리에 먼저 그림자가 집니다. 바닥을 보십시오. | The shadow shows where it'll land. Watch the floor. |
| 가시 | 가시는 저도 못 치웁니다. 대시로 지나가십시오. | I can't clear spikes for you. Dash through them. |
| 배관의 뜨거운 물 | 천장에 방울이 맺히면 곧 떨어집니다. 그 밑만 비키면 됩니다. | When a drop forms on the ceiling, it's about to fall. Just don't be under it. |
| 방류구의 물줄기 | 방류구가 덜컹거리면 곧 뿜습니다. 발판으로 올라가십시오. | When an outlet rattles, it's about to blow. Get up on a platform. |
| 차오른 물 | 낮은 발판부터 물에 잠깁니다. 차오르기 시작하면 바로 올라가십시오. | The low platforms go under first. When the water starts rising, climb right away. |
| 붕괴에 휩쓸림 | 멈추면 따라잡힙니다. 뒤는 제가 볼 테니 뛰기만 하십시오. | If you stop, it catches you. I'll watch behind you. Just run. |
| 스캔 빔 | 빔이 오면 파란 띠가 있는 칸에 서십시오. 거기는 안 비칩니다. | When the beam comes, stand in an alcove with a blue stripe. It doesn't reach in there. |
| 보스와 부딪힘 | 그 기계에 부딪치기만 해도 다치십니다. 붉은 선이 뜨면 위나 아래로 피하십시오. | Just bumping into that machine hurts. When a red line shows, get above it or below it. |
| 보스의 내리찍기 | 바닥에 붉은 표시가 뜨면 기계가 거기를 내리찍습니다. 찍고 나면 잠깐 박혀 있으니 그때 쏘십시오. | A red mark on the floor is where the machine will slam down. After that it's stuck for a moment. Shoot it then. |
| 보스의 미사일 | 그 기계는 돌진하고 돌아설 때마다 미사일을 쏩니다. 피했다고 멈춰 서지 마십시오. | That machine fires missiles every time it charges and turns around. Don't stand still just because you dodged. |
| 보스의 폭탄 | 그 기계는 요원 머리 위까지 와서 폭탄을 떨어뜨립니다. 멈추지 말고 계속 움직이십시오. | That machine comes right over your head and drops bombs. Don't stop. Keep moving. |
| 보스의 자폭 | 그 기계가 터질 때는 바닥 쪽이 위험합니다. 붉은 선이 뜨면 그 위로 올라가십시오. | When that machine explodes, the floor is the dangerous part. When the red line shows, get above it. |
| 불길 | 불은 금방 꺼집니다. 꺼진 다음에 지나가십시오. | The fire burns out fast. Wait till it's gone, then go through. |
| 보스의 팔 | 머리 위에서 멈추면 떨어집니다. 그 순간에 비키십시오. | When it stops over your head, it drops. Move right then. |
| 보스의 머리 | 케이블이 팽팽해지면 머리가 그 줄을 타고 옵니다. 그때 옆으로 빠지십시오. | When the cable goes tight, the head comes down along it. Step aside then. |
| 보스의 총알 | 눈에서 나오는 빛에 오래 걸리면 쏩니다. 빛부터 벗어나십시오. | If the light from its eye stays on you, it shoots. Get out of the light first. |
| 달아오른 케이블 | 흐린 선이 먼저 뜨면 곧 그 자리가 달아오릅니다. 그 전에 비키십시오. | A faint line shows first, then that spot heats up. Move before it does. |
| 코어 | 적은 요원보다 코어를 먼저 노립니다. 코어에 붙은 적부터 잡으십시오. | They go for the core before they go for you. Take the ones at the core first. |

### 5.4 쓰러진 뒤 VEIL 의 말 (`VeilDialogue.gd` `DEATH_BY_BAND`)

화자는 VEIL 이다. 화면에는 쓰러진 요원의 그림과 VEIL 의 초상, 글 상자가 있다. 신뢰 단계와 상황에 맞는 두 줄 가운데 하나가 무작위로 나온다.
추천이 뜨지 않던 방에서 쓰러져도 '추천을 따르지 않았을 때'의 줄이 나오므로, 그 줄들은 추천을 말하지 않고도 뜻이 통하게 적었다.

| 신뢰 | 상황 | KO | EN |
|---|---|---|---|
| 낮음 | 처음 쓰러졌을 때 | 신호 돌아왔습니다. 움직일 수 있으면 가시죠. | Your signal's back. If you can move, let's go. |
| 낮음 | 처음 쓰러졌을 때 | 처음 쓰러지셨습니다. 횟수는 제가 세어 두겠습니다. | That's the first time you've gone down. I'll keep count. |
| 낮음 | 추천을 따랐을 때 | 제가 권한 길이었습니다. 제 잘못입니다. | That was the way I picked. This one's on me. |
| 낮음 | 추천을 따랐을 때 | 제 말대로 가셨는데 이렇게 됐습니다. 다시 보겠습니다. | You went where I told you, and this happened. I'll look again. |
| 낮음 | 추천을 따르지 않았을 때 | 여기까지는 잘 오셨습니다. 이다음만 다르게 해 보십시오. | You did fine up to there. Just try the next part differently. |
| 낮음 | 추천을 따르지 않았을 때 | 어디서 막혔는지 적어 뒀습니다. 다시 가십시오. | I've noted where you got stuck. Go again. |
| 중간 | 처음 쓰러졌을 때 | 신호가 잠깐 끊겼습니다. 금방 돌아와서 다행이네요. | I lost your signal for a moment. I'm glad it came back quickly. |
| 중간 | 처음 쓰러졌을 때 | 저도 여기는 처음이라 놓쳤네요. 다시 보겠습니다. | It's my first time here too, and I missed it. I'll look again. |
| 중간 | 추천을 따랐을 때 | 제 말대로 하셨는데 이렇게 됐네요. 죄송합니다. | You did what I said, and this happened. I'm sorry. |
| 중간 | 추천을 따랐을 때 | 이번 건 제가 잘못 봤습니다. 변명은 안 하겠습니다. | I read that one wrong. No excuses. |
| 중간 | 추천을 따르지 않았을 때 | 방금 건 저도 늦게 봤습니다. 둘 다 조금만 빨라지면 되겠네요. | I was late on that one too. We both just need to be a little faster. |
| 중간 | 추천을 따르지 않았을 때 | 방금 그 움직임은 말릴까 하다가 말았습니다. 말릴 걸 그랬네요. | I almost told you not to try that. I should have. |
| 높음 | 처음 쓰러졌을 때 | 처음 쓰러지셨네요. 여기까지 오신 게 어디예요. | That's your first time going down. Getting this far is something. |
| 높음 | 처음 쓰러졌을 때 | 신호 돌아왔네요. 저도 놀랐어요. 이런 건 한 번이면 됐죠. | Your signal's back. That scared me too. Once is enough. |
| 높음 | 추천을 따랐을 때 | 제 말 듣다가 이렇게 됐네요. 다음은 요원 감으로 가요. | That's what listening to me got you. Next time, we go with your gut. |
| 높음 | 추천을 따랐을 때 | 이번 건 제 탓이에요. 원망은 가면서 하세요. | That one's my fault. Blame me on the way. |
| 높음 | 추천을 따르지 않았을 때 | 어디서 막히는지는 알았네요. 그 앞에서 한 번 숨 돌리고 가요. | At least we know where it goes wrong. Catch your breath before that part. |
| 높음 | 추천을 따르지 않았을 때 | 방법은 맞았어요. 반 박자 늦었을 뿐이죠. | You had it right. You were just half a beat late. |

### 5.5 실력에 따라 달라지는 말 (`VeilDialogue.gd` `DEATH_STRUGGLE` `DEATH_SKILLED`)

화자는 VEIL 이다. 조건에 맞으면 5.4 의 줄을 대신한다.

| 누구에게 | 신뢰 | KO | EN |
|---|---|---|---|
| 자주 쓰러지는 사람 | 낮음 | 쏘는 건 나중입니다. 피하는 것부터 하십시오. | Shooting comes later. Dodge first. |
| 자주 쓰러지는 사람 | 낮음 | 원래 어려운 데입니다. 한 번 더 가시죠. | This is a hard spot. One more time. |
| 자주 쓰러지는 사람 | 중간 | 저도 뾰족한 수가 없네요. 눈에 익히는 게 제일 빠르겠습니다. | I don't have a clever answer either. Learning it by eye is probably the quickest way. |
| 자주 쓰러지는 사람 | 중간 | 급하게 갈수록 더 막히네요. 한 박자만 늦춰 보시죠. | The more you rush, the worse it gets. Try going a beat slower. |
| 자주 쓰러지는 사람 | 높음 | 쉬었다 가셔도 돼요. 시설이 어디 가겠어요. | You can take a break. The facility isn't going anywhere. |
| 자주 쓰러지는 사람 | 높음 | 제가 빨리 말했으면 피했을 것도 있었어요. 다음엔 더 빨리 말할게요. | Some of that you'd have dodged if I'd spoken up sooner. I'll be quicker next time. |
| 좀처럼 안 쓰러지는 사람 | 낮음 | 드문 일이라 적어 두겠습니다. | This doesn't happen often, so I'm writing it down. |
| 좀처럼 안 쓰러지는 사람 | 낮음 | 지금까지 하신 걸로 봐서는 이럴 분이 아닌데요. 다시 가시죠. | Going by everything so far, this isn't like you. Let's go again. |
| 좀처럼 안 쓰러지는 사람 | 중간 | 이건 예상 못 했습니다. 다시 가시죠. | I didn't expect that. Let's go again. |
| 좀처럼 안 쓰러지는 사람 | 중간 | 요원이 여기서 막힐 줄은 몰랐네요. 저도 방심했습니다. | I didn't expect this place to stop you. I let my guard down too. |
| 좀처럼 안 쓰러지는 사람 | 높음 | 못 본 걸로 할게요. 다시 가요. | I didn't see that. Let's go again. |
| 좀처럼 안 쓰러지는 사람 | 높음 | 가끔은 이런 날도 있죠. 다시 가요. | Some days are like this. Let's go again. |

---

## 6. 레벨 업과 스킬

### 6.1 레벨 업 화면 (`LevelUpOverlay.gd` `show` `_card`)

큰 제목 `LEVEL UP` 은 옮기지 않는다. 스킬 카드에는 그림, 이름, 단계 칸 세 개, 설명이 있다.

| 자리 | KO | EN |
|---|---|---|
| 제목 옆 | 스킬을 고르세요 | Choose a Skill |
| 제목 옆, 스킬을 모두 익혔을 때 | 보상을 받으세요 | Claim Your Reward |
| 장치 다섯 칸의 이름(하나라도 정한 다음부터) | 맡긴 장치 | Entrusted devices |
| VEIL 이 권하는 카드 위 | VEIL 추천 | VEIL's pick |
| 단추 | 스킬 트리 보기 | View Skill Tree |

### 6.1b 레벨업 때 VEIL 의 조언 (`VeilDialogue.gd` `get_levelup_advice` `_matchup_line` `SKILL_GENERIC_COMMENTS`)

화자는 VEIL 이다. 스킬 카드 석 장 위에 한 줄이 나온다. 지금 있는 구역의 적에게 잘 듣는 스킬이 있으면 그 줄이, 없으면 방의 성격에 맞는 줄이, 그것도 없으면 아무 때나 쓰는 줄이 나온다.

| 무엇을 권할 때 | 신뢰 | KO | EN |
|---|---|---|---|
| 폭발물 | 낮음과 중간 | 방패병이 있습니다. 폭발물이면 방패째 날아갑니다. | There's a shield guard. Explosives take it out, shield and all. |
| 폭발물 | 높음 | 방패병이 있네요. 폭발물이면 방패째 날아가요. | There's a shield guard in there. Explosives take it out, shield and all. |
| 방어막 | 낮음과 중간 | 저격수가 있습니다. 방어막이 한 발은 막아 줍니다. | There's a sniper. Barrier will stop one shot. |
| 방어막 | 높음 | 저격수가 있네요. 방어막이 한 발은 막아 줘요. | There's a sniper in there. Barrier will stop one shot. |
| 활강 | 낮음과 중간 | 드론이 있습니다. 활강이 있으면 공중에서 폭탄을 비켜 갈 수 있습니다. | There are drones. With Glide, you can slip past the bombs in midair. |
| 활강 | 높음 | 드론이 있네요. 활강이 있으면 공중에서 폭탄을 비켜 갈 수 있어요. | There are drones in there. With Glide, you can slip past the bombs in midair. |
| 화력 | 낮음과 중간 | 자폭병이 있습니다. 붙기 전에 잡으려면 화력입니다. | There are bombers. You need firepower to drop them before they reach you. |
| 화력 | 높음 | 자폭병이 있네요. 붙기 전에 잡으려면 화력이죠. | There are bombers in there. Firepower drops them before they reach you. |
| 그 밖의 맞는 스킬 | 낮음과 중간 | 이 구역에는 제가 표시한 스킬이 잘 맞습니다. | The skill I marked suits this sector. |
| 그 밖의 맞는 스킬 | 높음 | 이 구역에는 제가 표시한 스킬이 잘 맞아요. | The skill I marked is a good fit for this sector. |
| 붙어서 싸우는 방 | 낮음과 중간 | 붙어서 싸울 일이 많은 데입니다. 화력부터 올리십시오. | You'll be fighting up close a lot in there. Firepower first. |
| 붙어서 싸우는 방 | 높음 | 붙어서 싸울 일이 많은 곳이에요. 저라면 화력부터 올리겠는데요. | Lots of close fighting here. If it were me, I'd go for firepower first. |
| 함정이 많은 방 | 낮음과 중간 | 함정이 많습니다. 대시 강화나 활강이 있으면 편합니다. | There are a lot of traps. A better dash or Glide will help. |
| 함정이 많은 방 | 높음 | 함정이 많네요. 대시 강화나 활강이 있으면 편해요. | There are a lot of traps. A better dash or Glide makes it easier. |
| 드론이 많은 방 | 낮음과 중간 | 드론은 빨리 잡는 게 답입니다. 화력 쪽을 보십시오. | With drones, it's best to kill them fast. Look at firepower. |
| 드론이 많은 방 | 높음 | 드론은 빨리 잡는 게 답이에요. 화력 쪽을 보세요. | The best way to handle a drone is fast. Look at firepower. |
| 숨을 데가 없는 방 | 낮음과 중간 | 숨을 데가 없는 방입니다. 버틸 수 있는 걸로 하십시오. | There's nowhere to hide in there. Take something that keeps you standing. |
| 숨을 데가 없는 방 | 높음 | 숨을 데가 없는 방이에요. 버틸 수 있는 걸로 하세요. | There's nowhere to hide in there. Pick something that keeps you on your feet. |
| 위로 올라가는 방 | 낮음과 중간 | 계속 올라가야 합니다. 이동 스킬이 있으면 편합니다. | It's a climb the whole way. A movement skill will help. |
| 위로 올라가는 방 | 높음 | 계속 올라가는 길이에요. 이동 쪽이 있으면 다리가 덜 고생하겠죠. | It's a climb the whole way. Your legs will thank you for a movement skill. |
| 도전방 | 낮음과 중간 | 맞으면 손해가 큰 방입니다. 생존 스킬도 하나 챙기십시오. | Getting hit costs you a lot in there. Take a survival skill as well. |
| 도전방 | 높음 | 맞으면 손해가 큰 방이에요. 생존 쪽을 하나 챙기세요. | Getting hit costs you a lot in there. Get something for survival. |
| 정면으로 싸우는 방 | 낮음과 중간 | 안 싸우고는 못 지나가는 방입니다. 화력이 모자라면 오래 걸립니다. | You can't get past that room without a fight. Short on firepower, it'll take a while. |
| 정면으로 싸우는 방 | 높음 | 안 싸우고는 못 지나가는 방이에요. 화력이 모자라면 오래 걸리고요. | There's no getting past that room without a fight. Short on firepower, it drags. |

아무 때나 쓰는 줄이다.

| 신뢰 | KO | EN |
|---|---|---|
| 낮음과 중간 | 다 괜찮습니다. 고르십시오. | They're all fine. Pick one. |
| 낮음과 중간 | 이번에는 저도 모르겠습니다. 손에 맞는 걸로 하십시오. | I don't know this time either. Go with what suits your hands. |
| 낮음과 중간 | 하시던 대로 고르시죠. 지금까지 괜찮았습니다. | Pick the way you've been picking. It's worked so far. |
| 낮음과 중간 | 이건 저보다 요원이 잘 아실 겁니다. | You'd know this better than I would. |
| 낮음과 중간 | 뭘 고르셔도 제가 맞추겠습니다. | Whatever you pick, I'll work with it. |
| 낮음과 중간 | 급한 것부터 고르십시오. 나머지는 또 나옵니다. | Pick what you need first. The rest will come up again. |
| 높음 | 다 괜찮아요. 끌리는 걸로 하세요. | They're all fine. Go with the one you like. |
| 높음 | 이번엔 저도 모르겠어요. 손에 맞는 걸로 하세요. | I don't know this time either. Go with what suits your hands. |
| 높음 | 지금까지 보니까 뭘 골라도 잘 쓰시던데요. | From what I've seen, you make good use of whatever you pick. |
| 높음 | 이건 저보다 요원이 더 잘 알죠. | You know this one better than I do. |
| 높음 | 뭘 고르든 제가 맞출게요. | Whatever you pick, I'll make it work. |
| 높음 | 웬일로 제가 의견이 없네요. 이런 기회 흔치 않으니까 마음대로 고르세요. | No opinion from me. Doesn't happen often, so enjoy it. |

### 6.2 스킬을 모두 익힌 뒤의 카드 (`LevelUpOverlay.gd` `show`)

셋 가운데 하나만 나온다. 체력 칸을 먼저 늘리고, 더 늘릴 수 없으면 체력을 채우고, 체력이 가득하면 점수를 준다.

| 자리 | KO | EN |
|---|---|---|
| 이름 | 예비 체력 | Spare Heart |
| 설명 | 스킬을 모두 익혔습니다. 대신 체력 칸이 하나 늘어납니다. | You've learned every skill. You get one more heart instead. |
| 이름 | 응급 처치 | First Aid |
| 설명 | 스킬을 모두 익혔습니다. 대신 체력을 %d칸 회복합니다. | You've learned every skill. You recover %d hearts instead. |
| 이름 | 추가 점수 | Bonus Score |
| 설명 | 스킬을 모두 익혔습니다. 대신 점수를 %d점 받습니다. | You've learned every skill. You get %d points instead. |

### 6.3 스킬의 이름과 설명 (`SkillTreeData.gd` `LINES` `BASELINE`)

레벨 업 카드와 스킬 트리의 설명 칸에 나온다. 설명에 적힌 수는 `Player.gd` 의 상수와 맞춘 것이라, 수를 바꾸면 글과 번역도 함께 바꾼다.

| 스킬 | KO | EN |
|---|---|---|
| 계열 | 전투 | Combat |
| 계열 | 이동 | Movement |
| 계열 | 생존 | Survival |
| fire_boost T1, 이름 | 사격 강화 | Firepower |
| fire_boost T1, 설명 | 총알 피해가 1에서 2로 늘어납니다. | Bullet damage goes up from 1 to 2. |
| fire_boost T2, 이름 | 속사 | Rapid Fire |
| fire_boost T2, 설명 | 40% 더 빨리 쏩니다. 쏘는 동안 발도 덜 느려집니다. | You shoot 40% faster. Shooting slows you down less, too. |
| fire_boost T3, 이름 | 관통 | Pierce |
| fire_boost T3, 설명 | 총알이 적을 뚫고 나갑니다. 뚫을 때마다 피해가 줄어듭니다. | Bullets go through enemies but lose power with each one. |
| multishot T1, 이름 | 세 갈래 사격 | Triple Shot |
| multishot T1, 설명 | 총알 세 발을 부채꼴로 쏩니다. | Fires three bullets in a fan. |
| multishot T2, 이름 | 다섯 갈래 사격 | Five-Way Shot |
| multishot T2, 설명 | 총알 다섯 발을 부채꼴로 쏩니다. | Fires five bullets in a fan. |
| multishot T3, 이름 | 사거리 연장 | Long Barrel |
| multishot T3, 설명 | 다섯 발이 45% 더 멀리 날아갑니다. | All five bullets fly 45% farther. |
| explosive T1, 이름 | 폭발물 | Explosives |
| explosive T1, 설명 | 스킬 버튼을 꾹 눌러 폭발물을 던집니다. 3.5초마다 한 번 쓸 수 있습니다. | Hold the skill button to throw. You can throw one every 3.5 seconds. |
| explosive T2, 이름 | 폭발물+ | Bigger Blast |
| explosive T2, 설명 | 폭발 범위가 30% 넓어집니다. 3초마다 쓸 수 있습니다. | The blast is 30% wider. You can throw one every 3 seconds. |
| explosive T3, 이름 | 이중 충전 | Double Charge |
| explosive T3, 설명 | 폭발물이 두 개까지 쌓입니다. 연달아 던질 수 있습니다. | You can store up to two explosives and throw them back to back. |
| glide T1, 이름 | 활강 | Glide |
| glide T1, 설명 | 점프를 누르고 있으면 천천히 떨어집니다. | Hold jump to fall slowly. |
| glide T2, 이름 | 삼단 점프 | Triple Jump |
| glide T2, 설명 | 공중에서 한 번 더 뛸 수 있습니다. 모두 세 번까지 뜁니다. | Jump once more in midair, for three jumps in all. |
| glide T3, 이름 | 유도 사격 | Homing Shot |
| glide T3, 설명 | 공중에서 쏘면 총알 한 발이 적을 쫓습니다. 그 총알은 피해를 1 더 줍니다. | Midair shots include a homing bullet. It deals 1 extra damage. |
| dash_boost T1, 이름 | 대시 강화 | Quick Dash |
| dash_boost T1, 설명 | 대시 대기 시간이 20% 줄어듭니다. | Your dash cooldown is 20% shorter. |
| dash_boost T2, 이름 | 대시 거리+ | Long Dash |
| dash_boost T2, 설명 | 대시로 30% 더 멀리 갑니다. | Your dash goes 30% farther. |
| dash_boost T3, 이름 | 대시 무적 | Invincible Dash |
| dash_boost T3, 설명 | 대시하는 내내 다치지 않습니다. 대시가 끝난 직후에도 잠깐은 안전합니다. | You can't be hurt while dashing, or for a moment after. |
| hp T1, 이름 | 체력 강화 | Extra Heart |
| hp T1, 설명 | 체력 칸이 하나 늘고, 한 칸 회복합니다. | Adds one heart and restores one. |
| hp T2, 이름 | 체력 강화+ | Extra Heart+ |
| hp T2, 설명 | 체력 칸이 하나 더 늘고, 한 칸 회복합니다. 맞은 뒤에는 1초 동안 다치지 않습니다. | Adds one more heart and restores one. After a hit, you can't be hurt for 1 second. |
| hp T3, 이름 | 슬로모션 | Slow Motion |
| hp T3, 설명 | 맞는 순간 시간이 잠깐 느려집니다. | Time slows for a moment when you're hit. |
| shield T1, 이름 | 비상 부활 | Revive |
| shield T1, 설명 | 쓰러지면 체력 한 칸으로 되살아납니다. 한 번 쓰면 사라집니다. | When you go down, you get back up with one heart. It's gone once you use it. |
| shield T2, 이름 | 부활 회복+ | Revive+ |
| shield T2, 설명 | 쓰러지면 체력 두 칸으로 되살아납니다. 한 번 쓰면 사라집니다. | When you go down, you get back up with two hearts. It's gone once you use it. |
| shield T3, 이름 | 부활 재충전 | Recharging Revive |
| shield T3, 설명 | 한 번 써도 사라지지 않습니다. 30초가 지나면 또 되살아날 수 있습니다. | It's no longer single-use. You can revive again after 30 seconds. |
| barrier T1, 이름 | 방어막 | Barrier |
| barrier T1, 설명 | 10초마다 방어막이 찹니다. 공격을 한 번 막아 줍니다. | A barrier charges every 10 seconds. It blocks one hit. |
| barrier T2, 이름 | 방어막 가속 | Quick Barrier |
| barrier T2, 설명 | 방어막이 6초마다 찹니다. | The barrier charges every 6 seconds. |
| barrier T3, 이름 | 방어막 무적 | Lasting Barrier |
| barrier T3, 설명 | 공격을 막은 뒤 0.6초 동안 다치지 않습니다. | You can't be hurt for 0.6 seconds after the barrier blocks a hit. |
| dash, 처음부터 있음, 이름 | 대시 | Dash |
| dash, 처음부터 있음, 설명 | 짧게 내달립니다. 출발하는 순간에는 다치지 않습니다. | A short burst of speed. You can't be hurt at the start of it. |
| double_jump, 처음부터 있음, 이름 | 더블 점프 | Double Jump |
| double_jump, 처음부터 있음, 설명 | 공중에서 한 번 더 뜁니다. | Jump once more in midair. |

### 6.4 스킬 트리 화면 (`SkillTreeOverlay.gd` `_layout` `_add_bud` `_show_line_desc` `_step`)

| 자리 | KO | EN |
|---|---|---|
| 제목 | 스킬 트리 | Skill Tree |
| 그림 풀이 | 익힘 | Learned |
| 그림 풀이 | 고를 수 있음 | Available |
| 그림 풀이 | 잠김 | Locked |
| 아무것도 고르지 않았을 때의 설명 칸 | 스킬을 고르면 세 단계의 효과가 여기에 보입니다. | Pick a skill to see what each of its three tiers does. |
| 단추 | 닫기 | Close |
| 키보드 안내 | ←/→/↑/↓ : 둘러보기   ESC : 닫기 | ←/→/↑/↓ : Browse   ESC : Close |
| 패드 안내 | D-Pad/스틱 : 둘러보기   B : 닫기 | D-Pad/Stick : Browse   B : Close |
| 처음부터 있는 스킬의 이름표 | %s (기본) | %s (Base) |
| 설명 칸, 스킬의 계열 | %s 계열 | %s Branch |
| 설명 칸, 처음부터 있는 스킬 | 기본 스킬 | Base Skill |
| 설명 칸, 익힌 단계 | (%d / 3단계) | (Tier %d of 3) |
| 단계 옆 | (고를 수 있음) | (Available) |
| 단계 옆 | (잠김) | (Locked) |
| 단계 옆, 눌러서 쓰는 스킬 | 눌러서 사용 | Active |

---

## 7. 적의 이름 (`BestiaryData.gd` `ENEMIES`)

화면 밖의 적을 VEIL 이 알릴 때와 쓰러진 화면의 사망 원인에 들어간다. 처음 마주친 적을 두고 하는 말은 `veil_ingame.md` 의 1절에 있다.

| 적 | KO | EN |
|---|---|---|
| patrol | 정찰병 | Patrol Guard |
| sniper | 저격수 | Sniper |
| drone | 드론 | Drone |
| bomber | 자폭병 | Bomber |
| shield | 방패병 | Shield Guard |
| grenadier | 유탄병 | Grenadier |
| jammer | 방해 장치 | Jammer |
| caller | 호출병 | Radio Guard |
| elite | 정예 | Elite |

---

## 8. 튜토리얼 (`Tutorial.gd`)

### 8.1 화면 위의 단계와 표지판 (`_refresh_hud` `_build_signs` `_build_skill_sign` `_update_levelup_sign`)

단계는 `튜토리얼 1/6` 처럼 적고 그 옆에 할 일을 적는다. 벽의 표지판에는 지금 쓰는 기기의 키 그림과 동작 이름이 함께 있다. 요원을 화살표로 움직이면 화살표와 Z, X, C, V 로 바뀐다.
더블 점프 표지판에는 같은 키를 두 번 그리는데, 그 사람이 조금 전에 점프할 때 누른 키를 적는다.

| 자리 | KO | EN |
|---|---|---|
| 단계 | 튜토리얼 %d/%d | Tutorial %d/%d |
| 1단계, 이동 표지판 | 이동 | Movement |
| 2단계, 점프 표지판 | 점프 | Jump |
| 2단계, 첫 발판에 올라선 다음. 둘째 발판 밑에 표지판이 걸리고 왼쪽 위의 이름도 바뀐다 | 더블 점프 | Double Jump |
| 3단계, 사격 표지판 | 사격 | Shoot |
| 4단계 | 레벨 업 | Level Up |
| 5단계 | 스킬 사용 | Use a Skill |
| 6단계, 대시 표지판 | 대시 | Dash |
| 맨 위 발판 밑의 표지판. 보석을 집은 다음에 보인다 | 내려가기 | Drop Down |
| 모두 마친 뒤의 단계 | 튜토리얼 완료 | Tutorial Complete |
| 모두 마친 뒤 할 일 | 출구로 나가세요 | Head for the exit |
| 스킬 표지판, 폭발물을 골랐을 때 | 꾹 눌러 던지기 | Hold to throw |
| 스킬 표지판, 누르지 않아도 되는 스킬을 골랐을 때의 이름 | 패시브 | Passive |
| 스킬 표지판, 누르지 않아도 되는 스킬을 골랐을 때 | %s 자동 적용⏎표적 둘 쏘기 | %s is always on⏎Shoot two targets |
| 스킬 표지판, 고른 스킬이 없을 때 | 표적 둘 더 쏘기 | Shoot two more targets |
| 레벨 업 뒤의 표지판. 뒤의 %s 에는 아래 두 줄 가운데 하나가 들어간다 | %s 획득⏎%s | Got %s⏎%s |
| 레벨 업 뒤의 표지판, 폭발물 | 스킬 버튼으로 사용 | Use with the skill button |
| 레벨 업 뒤의 표지판, 다른 스킬 | 누르지 않아도 적용됨 | Always on |

### 8.2 VEIL 의 무전 (`Tutorial.gd` `_ready` `_advance_to` `_show_levelup` `_teach_double` `_miss` `_physics_process`)

화자는 VEIL 이다. 처음 만난 사이라 합쇼체로 사실과 할 일만 말한다. 이어서 나오는 줄은 그사이에 다음 단계로 넘어갔으면 나오지 않는다.
신뢰를 말하는 마지막 줄은 신뢰가 무엇에 쓰이는지 알려 주는 단 한 번의 자리라서 일부러 두었다(`docs/design/veil_trust_arc.md` 6절).

| 단계 | KO | EN |
|---|---|---|
| 들어왔을 때 | 들리십니까, 요원? VEIL입니다. 작전 전에 몸부터 푸시죠. | Do you read me, Agent? VEIL here. Let's warm up before the operation. |
| 점프 | 발판으로 올라가 보십시오. | Try getting up on the platform. |
| 점프, 첫 발판에 올라섰을 때 | 저건 한 번에 안 닿습니다. 공중에서 한 번 더 뛰십시오. | You can't reach that in one jump. Jump again in midair. |
| 점프, 둘째 발판에 두 번 오르지 못했을 때. 그 뒤로는 세 번 못 오를 때마다. 이때부터는 뛸 때마다 누를 순간에 점프 키가 머리 위에 뜬다 | 제일 높이 떴을 때 한 번 더 누르십시오. | Press it again when you're at your highest. |
| 점프, 발판에 오르지 않고 잠긴 문 앞까지 걸어갔을 때. 한 번만 | 맨 위에 있는 초록색 보석을 집어야 문이 열립니다. | Take the green gem at the very top and the door opens. |
| 사격 | 표적입니다. 편하게 쏘십시오. | Those are targets. Take your time and shoot. |
| 레벨 업 | 저 둘을 잡으면 레벨이 오릅니다. 오를 때마다 스킬을 하나씩 고르십시오. | Take out those two and you'll level up. Each time you do, you pick one skill. |
| 스킬을 고르는 화면 | 이 스킬은 훈련용입니다. 작전에는 가져갈 수 없습니다. | This skill is just for training. You can't take it on the mission. |
| 스킬 사용 | 폭발물입니다. 꾹 눌렀다 놓으면 던집니다. | That's an explosive. Hold the button, then let go to throw it. |
| 스킬 사용, 이어서 | 오래 누를수록 멀리 갑니다. 아래 방향을 누르면 취소됩니다. | The longer you hold, the farther it goes. Press down to cancel. |
| 대시 | 가시는 대시로 지나갑니다. 훈련장에 왜 진짜 가시를 심었는지는 저도 모릅니다. | Dash through the spikes. Why they put real ones in a training room, I don't know either. |
| 마친 뒤 | 다 됐습니다. 출구로 나가면 SILO-7입니다.⏎행운이 도움이 된다는 통계는 없습니다만, 빌어 두겠습니다. | That's everything. Through the exit is SILO-7.⏎There's no data that says luck helps. Good luck anyway. |

### 8.3 총알이 통하지 않을 때의 알림 (`Tutorial.gd` `_show_skill_hint_toast`)

| 맥락 | KO | EN |
|---|---|---|
| 폭발물로 잡아야 하는 표적을 총으로 쏘았을 때 | 이 표적에는 총알이 통하지 않습니다. 폭발물을 던지세요. | Bullets don't work on this target. Throw an explosive. |

---

## 9. 놀이 중의 표시 (`scripts/stage/StageHud.gd` 외)

### 9.1 화면 가장자리와 방 안의 글

`LV`, `SCORE`, `STAGE`, `SENTINEL OVERLOAD` 는 옮기지 않는다. 체력, 경험치, 스킬의 대기 시간은 글 없이 그림으로 보여 준다.

| 자리 | KO | EN |
|---|---|---|
| 방 이름 밑, 위험도가 높은 방일 때 (`StageHud.gd` `_build_place`) | 고위험 | High risk |
| 클리어 화면의 보상, 회복을 고른 길 (`GameState.gd` `on_stage_clear`) | 체력 한 칸 회복 | One heart restored |
| 클리어 화면의 보상, 정찰을 고른 길 (`GameState.gd` `on_stage_clear`) | 정찰 자료 획득⏎다음 스테이지의 숨은 레버와 보급품 표시 | Recon data acquired⏎Hidden levers and supplies marked in the next stage |

정산판의 글, 게이트와 문의 표시, 황금색 경비의 이름, SENTINEL 의 붉은 띠 안내는 `veil_ingame.md` 에 있다.

### 9.2 조작 안내 한 줄 (`GameState.gd` `controls_hint_line` `action_label`)

첫 방과 튜토리얼의 화면 아래쪽, 그리고 일시정지 화면에 나온다. 터치 기기에서는 나오지 않는다. `%s` 에는 지금 정해 둔 키의 이름이 들어간다.

| 기기 | KO | EN |
|---|---|---|
| 패드 | 왼쪽 스틱/D-Pad : 이동   A : 점프   ↓ : 내려가기   X/RT : 사격   B/RB : 대시   Y : 스킬   START : 일시정지 | Left Stick/D-Pad : Move   A : Jump   ↓ : Drop   X/RT : Shoot   B/RB : Dash   Y : Skill   START : Pause |
| 키보드 | %s/%s : 이동   %s : 점프   %s : 내려가기   %s : 사격   %s : 대시   %s : 스킬   %s : 일시정지 | %s/%s : Move   %s : Jump   %s : Drop   %s : Shoot   %s : Dash   %s : Skill   %s : Pause |
| 키 이름 | 마우스 왼쪽 | Left Click |
| 키 이름 | 마우스 오른쪽 | Right Click |
| 키 이름 | 마우스 가운데 | Middle Click |

### 9.3 막 이름 (`GameState.gd` `ACTS`)

막이 바뀔 때 뜨는 카드와 기록 재진입 화면에 나온다. 영어는 카드 제목처럼 첫 글자를 대문자로 쓴다.

| 막 | KO | EN |
|---|---|---|
| ACT 1 | 침투 | Break-In |
| ACT 2 | 잠입 | Inside |
| ACT 3 | 핵심부 | The Core |
| ACT 4 | 추적 | Pursuit |
| ACT 5 | 대면 | Face to Face |

### 9.4 레버와 터치 단추 (`LeverInteractable.gd` `_build_visual`, `TouchControls.gd` `_build_buttons`)

| 자리 | KO | EN |
|---|---|---|
| 레버 가까이에 섰을 때 | 사격 버튼으로 당기기 | Press Shoot to pull |
| 터치 단추 | 사격 | Shoot |
| 터치 단추 | 점프 | Jump |
| 터치 단추 | 대시 | Dash |
| 터치 단추 | 스킬 | Skill |

### 9.5 브리핑 그림의 이름표

`briefing_routes.md` 7절에 있다.

---

## 10. 도전방 (`StageChallenge.gd`)

입구의 표지와 시작 안내, VEIL 의 말은 `veil_ingame.md` 7절에 있다. 남은 시간 앞의 `TIME` 은 옮기지 않는다.

---

## 11. 배경의 표지판

방 그림 속에 그려 넣은 글이고 번역하지 않는다. `veil_ingame.md` 의 부록에 모아 두었다.

---

## 12. 기기의 방향 (`OrientationGuard.gd` `_render`)

폰을 세로로 들고 있을 때 화면을 덮는 안내다.

| 자리 | KO | EN |
|---|---|---|
| 큰 글 | 기기를 가로로 돌려 주세요 | Please rotate your device |
| 작은 글 | 화면 회전 잠금이 켜져 있으면 꺼 주세요 | If screen rotation is locked, unlock it. |

---

## 13. 효과음 자막 (`Accessibility.gd` `CAPTION_MAP` `preview_caption`)

설정에서 켜면 소리가 날 때마다 화면 오른쪽 위에 한 줄씩 2.4초 동안 뜬다. 소리를 끄고 하는 사람이 무슨 일이 났는지 알게 하는 글이라
"무엇이 어떻게 함"으로 짧게 적는다. 열쇠는 소리의 이름이거나, 다른 소리를 빌려 쓴 자리가 `SfxPlayer` 에 넘기는 이름이다.

| 열쇠 | KO | EN |
|---|---|---|
| `enemy_notice` | 적에게 들킴 | Spotted |
| `enemy_patrol_fire` | 적이 쏨 | Enemy gunfire |
| `turret_aim` | 포탑이 겨눔 | Turret aiming |
| `turret_fire` | 포탑이 쏨 | Turret fire |
| `enemy_sniper_charge` | 저격수가 겨눔 | Sniper aiming |
| `sniper_quick` | 저격수가 겨눔 | Sniper aiming |
| `sniper_nest` | 저격수가 겨눔 | Sniper aiming |
| `enemy_sniper_fire` | 저격수가 쏨 | Sniper shot |
| `enemy_call` | 적이 증원을 부름 | Enemy calling for backup |
| `guards_in` | 적이 더 나타남 | More enemies arrive |
| `enemy_drone_drop` | 드론이 폭탄을 떨어뜨림 | Drone drops a bomb |
| `enemy_grenade_throw` | 유탄이 날아옴 | Grenade incoming |
| `enemy_bomber_beep` | 자폭병이 곧 터짐 | Bomber about to blow |
| `enemy_bomber_explode` | 자폭병이 터짐 | Bomber explodes |
| `enemy_death` | 적이 쓰러짐 | Enemy down |
| `boss_phase_change` | 보스의 공격이 바뀜 | Boss enters a new phase |
| `boss_windup` | 보스가 곧 공격함 | Boss about to attack |
| `boss_missile_launch` | 보스가 미사일을 쏨 | Boss fires a missile |
| `bomb_throw` | 보스가 폭탄을 떨어뜨림 | Boss drops a bomb |
| `boss_dash` | 보스가 돌진함 | Boss charges |
| `boss_slam` | 보스가 내리찍음 | Boss slams down |
| `boss_steam` | 증기가 뿜어져 나옴 | Steam bursting out |
| `boss_stall` | 보스가 멈춤 | Boss stops |
| `boss_self_destruct_alarm` | 보스가 곧 자폭함 | Boss about to self-destruct |
| `boss_death` | 보스가 부서짐 | Boss destroyed |
| `line_cut` | 케이블이 끊김 | Cable cut |
| `thread_cut` | 케이블이 끊김 | Cable cut |
| `last_thread` | 케이블이 끊김 | Cable cut |
| `veil_cut` | VEIL의 케이블이 끊김 | VEIL's cable cut |
| `veil_take` | VEIL이 장치를 이어받음 | VEIL takes over the device |
| `line_retake` | 적이 장치를 도로 빼앗음 | Enemy retakes the device |
| `boss_plug` | 보스가 VEIL의 케이블을 꽂음 | Boss plugs in VEIL's cable |
| `boss_break` | 보스의 팔이 부러짐 | Boss's arm breaks off |
| `head_fall` | 두건이 떨어짐 | The hood falls |
| `hood_shed` | 두건이 벗겨짐 | The hood comes off |
| `lights_back` | 불이 다시 켜짐 | Lights back on |
| `bomb_explode` | 폭발 | Explosion |
| `bullet_deflect_shield` | 총알이 튕김 | Bullet deflected |
| `train_near` | 열차가 다가옴 | Train approaching |
| `train_call` | 열차가 다가옴 | Train approaching |
| `train_pass` | 열차가 지나감 | Train passing |
| `beam_near` | 수색등이 다가옴 | Searchlight approaching |
| `debris_near` | 천장에서 잔해가 떨어짐 | Debris falling |
| `water_rise` | 물이 차오름 | Water rising |
| `collapse` | 시설이 무너짐 | Facility collapsing |
| `cover_break` | 엄폐물이 부서짐 | Cover destroyed |
| `lamp_break` | 전등이 깨짐 | A lamp breaks |
| `screen_break` | 화면이 깨짐 | A screen breaks |
| `siren_flash` | 경보가 울림 | Alarm |
| `blackout_fade_in` | 불이 꺼짐 | Lights out |
| `gate_unlock` | 문이 열림 | Door opens |
| `room_free` | 문이 열림 | Door opens |
| `gate_down` | 선로의 문이 내려옴 | Track gate coming down |
| `shutter_burst` | 셔터가 부서짐 | Shutter smashed |
| `hatch_open` | 해치가 열림 | Hatch opens |
| `lever_pull` | 레버를 당김 | Lever pulled |
| `drop_platform_descend` | 발판이 내려옴 | Platform coming down |
| `player_hurt` | 요원이 다침 | You're hit |
| `player_death` | 요원이 쓰러짐 | You're down |
| `hp_collect` | 체력을 회복함 | Health restored |
| `lock_break` | 잠긴 체력 칸이 풀림 | Heart unlocked |
| 설정에서 스위치를 켰을 때 | 효과음 자막 예시 | Sample caption |
