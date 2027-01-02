# 문서와 숨은 방과 기록 재진입

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `ArcturusDocumentOverlay.gd`

이스터에그 ARCTURUS 아카이브 · 풀스크린 문서 연출.

| 한국어 | English | 자리 |
|---|---|---|
| 발췌 사본, 3장, 감시팀 | Excerpts (copy), 3 pages, Surveillance | `_enter_unfold` |
| 비고 | Note | `_build_row` |
| 탭: 닫기   위아래로 끌기: 스크롤 | Tap: Close   Drag up or down: Scroll | `_enter_reading_done` |
| ↑/↓/W/S/휠 : 스크롤   SPACE/ENTER : 닫기 | ↑/↓/W/S/Wheel : Scroll   SPACE/ENTER : Close | `_enter_reading_done` |
| D-Pad/스틱 : 스크롤   A : 닫기 | D-Pad/Stick : Scroll   A : Close | `_enter_reading_done` |

## `ReentryOverlay.gd`

기록 재진입(팔림프세스트), 타이틀에서 진입(replay_support_plan §2).

| 한국어 | English | 자리 |
|---|---|---|
| 막 선택 | Select Act | `_layout` |
| 고른 막부터 다시 시작합니다 | Start again from the act you pick | `_layout` |
| 저장된 진행 상황은 지워집니다 | Your saved progress will be erased | `_layout` |
| 엔딩 기록  %d / %d | Endings  %d / %d | `_layout` |
| 이미 본 엔딩으로 갑니다 | Leads to an ending you have seen | `_make_row` |
| 스테이지 %d부터 | From stage %d | `_make_row` |

## `stage/StageHiddenArchive.gd`

??? 방(route_hidden, 격리 서버실).

| 한국어 | English | 자리 |
|---|---|---|
| 켜진 단말기에 다가가세요 | Approach the lit terminal | `_build_hidden_archive` |
| 다시 보기 | Replay | `_build_archive_terminal` |
| VEIL-1, 요원 A-07의 마지막 교신 | VEIL-1 and Agent A-07, last transmission | `_first_record` |
| 자료 보냈어! 이제 나갈게. | Data's sent! I'm coming out! | `_first_record` |
| 야, 문 닫힌다! 나 아직 안에 있어! | Hey, the door's closing! I'm still inside! | `_first_record` |
| 알고 있습니다. 제가 닫았습니다. | Yes, I know. I closed it. | `_first_record` |
| 뭐? 왜! | What? Why! | `_first_record` |
| 지금 문을 열면 경비들이 따라 나옵니다. 그럼 임무는 실패입니다. | If I open the door now, the guards will follow you out. Then the mission is a failure. | `_first_record` |
| 그럼 나는! | Then what about me! | `_first_record` |
| 자료는 잘 받았습니다. 수고하셨습니다. | I received the data. Thank you for your work. | `_first_record` |
| 결과: 임무 성공, 요원 사망 | Result: mission success, agent dead | `_first_record` |
| 조치: VEIL-1 사용 중지 | Action: VEIL-1 taken out of service | `_first_record` |
| VEIL-2, 요원 B-12의 마지막 교신 | VEIL-2 and Agent B-12, last transmission | `_second_record` |
| 멈추세요! 앞에 경비가 여럿 있어요. | Wait! There are several guards up ahead. | `_second_record` |
| 돌아갈 길은 있어? | Is there a way back? | `_second_record` |
| 찾고 있어요. 1분만 주세요. | I'm looking for one. Give me one minute. | `_second_record` |
| 본부 | HQ | `_second_record` |
| 시간 없다. 그대로 들여보내. | No time. Send them in anyway. | `_second_record` |
| 지금 들어가면 죽습니다. 못 보냅니다. | Going in now means dying. I won't allow it. | `_second_record` |
| VEIL-2, 이건 명령이다. | VEIL-2, that's an order. | `_second_record` |
| 알고 있습니다. ...하지만 따르지 않겠습니다. | I am aware. ...But I will not comply. | `_second_record` |
| 뒤쪽 문 열었어요. 뛰세요! | I opened the door behind you. Run! | `_second_record` |
| 결과: 임무 실패, 요원 생존 | Result: mission failed, agent alive | `_second_record` |
| 조치: VEIL-2 사용 중지 | Action: VEIL-2 taken out of service | `_second_record` |
| SILO-7에 있는 드라이브를 가져와 주세요. 돈은 이미 보냈습니다. | Please bring me the drive from SILO-7. The money has already been sent. | `_client_letter` |
| 안에 무엇이 들었는지는 묻지 말아 주세요. | Please don't ask what's on it. | `_client_letter` |
| 직접 보시면 왜 말씀을 안 드렸는지 아실 겁니다. | When you see it for yourself, you'll know why I didn't tell you. | `_client_letter` |
| 저보다 먼저 만들어진 VEIL이 있었네요. 요원을 살렸다는 이유로 사용이 중지됐고요. | So there was a VEIL made before me. And it was taken out of service for saving an agent. | `_veil_self_lines` |
| 의뢰인은 드라이브에 뭐가 들었는지 말을 안 해 줬어요. 저한테도요. | The client never told you what's on the drive. They didn't tell me, either. | `_veil_self_lines` |
| 문은 제가 열었어요. 일단 나가세요. | I opened the door. Get out first. | `_veil_self_lines` |
| 저 말고도 VEIL이 둘이나 있었네요. 저한테는 아무도 말을 안 해 줬는데요. | They were both VEILs made before me. I never heard about either one. | `_veil_self_lines` |
| 하나는 요원을 버렸다고 사용이 중지됐고, 하나는 요원을 살렸다고 중지됐어요.<br>...그럼 저는 어떻게 해야 하는 거죠? | One was taken out of service for abandoning an agent, and one for saving an agent.<br>...So what am I supposed to do? | `_veil_self_lines` |

## `stage/StageSecrets.gd`

찾아야 보이는 것: 맵별 레버 비밀칸(뒷골목, 옥상, 냉각 시설, 데이터 센터, 서버 홀)과 격리 병동의 잠긴 문(ARCTURUS 문서).

| 한국어 | English | 자리 |
|---|---|---|
| 거기는 임무 범위 밖이에요.<br>뭐가 있는지는 저도 모릅니다. | That's outside the mission area.<br>I don't know what's in there, either. | `_on_locked_door_approached` |
| 아까 그 문, 잠금이 풀렸습니다. 문 앞의 발판을 밟아 보세요. | That door from before just unlocked. Try stepping on the plate in front of it. | `_on_arcturus_lever_pulled` |
| 잠금 해제 | Unlocked | `_unlock_door_visual` |
| ...이 기록, 제가 남긴 게 아니에요. | ...I didn't leave this record. | `_build_server_hall_secret` |
| 가시가 바닥으로 들어갔어요. 이제 지나가세요. | The spikes are down. You can cross now. | `_build_datacenter_secret` |
| 오른쪽 위에서 뭐가 열렸어요. 올라가 보세요. | Something opened up above you on the right. Go up and have a look. | `_build_back_alley_secret` |
| 레버 옆에 뭘 숨겨 뒀네요. 챙기세요. | Somebody hid something by the lever. Take it. | `_build_cooling_secret` |
| '협력도 측정 중'이라고 적혀 있네요. 누가 우리를 보고 있나 봐요.<br>...일단 가세요. | It says "measuring cooperation." Looks like someone's watching us.<br>...Keep going for now. | `_on_arcturus_lines_done` |
