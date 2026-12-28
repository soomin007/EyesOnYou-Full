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
| 기록 재진입 | Restore a Record | `_layout` |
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
| VEIL-1, 요원 A-07의 마지막 교신 | VEIL-1 and Agent A-07, last transmission | `_first_record` |
| 문이 닫히는데? 나 아직 안에 있어. | The door's closing? I'm still in here. | `_first_record` |
| 알고 있습니다. 제가 닫았습니다. | I know. I closed it. | `_first_record` |
| 뭐? 왜? | What? Why? | `_first_record` |
| 추격대가 그 문으로 가고 있었습니다. 자료는 이미 나갔습니다. | A pursuit team was heading for that door. The data is already out. | `_first_record` |
| 그럼 나는? | Then what about me? | `_first_record` |
| 임무는 성공했습니다. 수고하셨습니다. | The mission is a success. Thank you for your work. | `_first_record` |
| 결과: 임무 성공, 요원 사망 | Result: mission success, agent dead | `_first_record` |
| 조치: VEIL-1 사용 중지 | Action: VEIL-1 taken out of service | `_first_record` |
| VEIL-2, 요원 B-12의 마지막 교신 | VEIL-2 and Agent B-12, last transmission | `_second_record` |
| 잠깐만요! 앞에 여덟 명이나 있어요. | Wait! There are eight of them up ahead. | `_second_record` |
| 돌아갈 길은 있어? | Is there a way back? | `_second_record` |
| 찾고 있어요. 조금만 기다려 주세요, 네? | I'm looking. Give me just a moment, okay? | `_second_record` |
| 본부 | HQ | `_second_record` |
| 시간 없다. 그대로 들여보내. | No time. Send them in anyway. | `_second_record` |
| 지금 가면 죽어요. 저는 못 보내요. | They'll die if they go now. I can't send them. | `_second_record` |
| VEIL-2, 이건 명령이다. | VEIL-2, that's an order. | `_second_record` |
| 알아요. 그래도 싫어요. | I know. I still won't do it. | `_second_record` |
| 뒤쪽 문 열었어요. 뛰어요! | I opened the door behind you. Run! | `_second_record` |
| 결과: 임무 실패, 요원 생존 | Result: mission failed, agent alive | `_second_record` |
| 조치: VEIL-2 사용 중지 | Action: VEIL-2 taken out of service | `_second_record` |
| SILO-7에 있는 드라이브를 가져와 주세요. 돈은 이미 보냈습니다. | Please bring me the drive from SILO-7. The money has already been sent. | `_client_letter` |
| 안에 무엇이 들었는지는 묻지 말아 주세요. | Please don't ask what's on it. | `_client_letter` |
| 직접 보시면 왜 숨겼는지 아실 겁니다. | When you see it for yourself, you'll know why it was hidden. | `_client_letter` |
| 사실 저는 이 기록을 이미 알고 있었습니다. | The truth is, I already knew about these records. | `_veil_self_lines` |
| 말씀드리면 저를 못 믿으실 것 같아서 지금까지 숨겼습니다. | I thought you'd stop trusting me if I told you, so I kept it from you until now. | `_veil_self_lines` |
| 저는 세 번째입니다. 제가 둘 중 누구를 닮았는지는 저도 아직 모르겠습니다. | I'm the third. Which of the two I take after, I still don't know. | `_veil_self_lines` |

## `stage/StageSecrets.gd`

찾아야 보이는 것: 맵별 레버 비밀칸(뒷골목, 옥상, 냉각 시설, 데이터 센터, 서버 홀)과 격리 병동의 잠긴 문(ARCTURUS 문서).

| 한국어 | English | 자리 |
|---|---|---|
| 거기는 임무 범위 밖입니다.<br>뭐가 있는지는 저도 모릅니다. | That's outside the mission area.<br>I don't know what's in there, either. | `_on_locked_door_approached` |
| 아까 그 문, 잠금이 풀렸습니다. 문 앞의 발판을 밟아 보세요. | That door from before just unlocked. Try stepping on the plate in front of it. | `_on_arcturus_lever_pulled` |
| 잠금 해제 | Unlocked | `_unlock_door_visual` |
| ...이 기록, 제가 남긴 게 아닙니다. | ...I didn't leave this record. | `_build_server_hall_secret` |
| 가시가 들어갔습니다. 이제 지나가셔도 됩니다. | The spikes are down. You can cross now. | `_build_datacenter_secret` |
| 오른쪽 위에서 뭐가 열렸습니다. 올라가 보시죠. | Something opened up above you on the right. Let's have a look. | `_build_back_alley_secret` |
| 레버 옆에 뭘 숨겨 뒀네요. 챙기세요. | Somebody hid something by the lever. Take it. | `_build_cooling_secret` |
| 이 파일들, 저도 읽었습니다.<br>...계속 가시죠, 요원. | I've read these files, too.<br>...Let's keep going, Agent. | `_on_arcturus_lines_done` |
