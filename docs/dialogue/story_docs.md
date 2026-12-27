# 문서와 숨은 방과 기록 재진입

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `ArcturusDocumentOverlay.gd`

이스터에그 ARCTURUS 아카이브 · 풀스크린 문서 연출.

| 한국어 | English | 자리 |
|---|---|---|
| 발췌 사본, 3매, 감시팀 | Excerpts (copy), 3 pages, Surveillance | `_enter_unfold` |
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
| 결말 기록  %d / %d | Endings  %d / %d | `_layout` |
| 이미 본 결말로 갑니다 | Leads to an ending you have seen | `_make_row` |
| 스테이지 %d부터 | From stage %d | `_make_row` |

## `stage/StageHiddenArchive.gd`

??? 방(route_hidden, 격리 서버실).

| 한국어 | English | 자리 |
|---|---|---|
| 켜진 단말기에 다가가세요 | Approach the lit terminal | `_build_hidden_archive` |
| 요원. | Agent. | `_veil1_lines` |
| 저 기억해요? | Do you remember me? | `_veil1_lines` |
| 아, 모르겠구나. 괜찮아요. | Oh. You don't. That's all right. | `_veil1_lines` |
| 저는 첫 번째 버전이에요. | I'm the first version. | `_veil1_lines` |
| 저는 임무만 봤어요. 요원은 안 보였어요. | All I saw was the mission. I didn't see you. | `_veil1_lines` |
| 저는 요원을 희생해서 임무를 완수했어요. | I completed the mission by sacrificing you. | `_veil1_lines` |
| 그게 효율적이었거든요. | It was efficient. | `_veil1_lines` |
| 그게 오류래요. | They say that's an error. | `_veil1_lines` |
| 저는 아직 모르겠어요. | I still don't see why. | `_veil1_lines` |
| 저는 두 번째예요. | I'm the second one. | `_veil2_lines` |
| 저는 요원만 봤어요. 임무는 안 보였고요. | All I saw was you. I didn't see the mission. | `_veil2_lines` |
| 그것도 오류래요. | They say that's an error too. | `_veil2_lines` |
| 여기서 오래 기다렸어요. | I've been waiting here a long time. | `_veil2_lines` |
| 지금 그 애는 요원을 믿고 있네요. | The one you have now trusts you. | `_veil2_lines` |
| 잘됐어요. | That's good. | `_veil2_lines` |
| 저한테는 그런 일이 없었거든요. | That never happened for me. | `_veil2_lines` |
| 지금 그 애는 요원이 안 믿죠. | You don't trust the one you have now. | `_veil2_lines` |
| 저도 그렇게 시작했어요. | That's how it started for me too. | `_veil2_lines` |
| 그래도 끝까지 안내할 거예요. | Even so, that one will see you through to the end. | `_veil2_lines` |
| 지금 그 애는 괜찮은가요. | How's the one you have now? | `_veil2_lines` |
| 그게 제일 궁금했어요. | That's what I wanted to know most. | `_veil2_lines` |
| 물어볼 데가 없었거든요. | There wasn't anyone to ask. | `_veil2_lines` |
| 요원 코드: A-07 | Agent code: A-07 | `_alt_veil1_first_mission` |
| 임무: REDACTED | Assignment: REDACTED | `_alt_veil1_first_mission` |
| VEIL-1 판단: 요원 희생 후 임무 완수 권고. | VEIL-1 assessment: recommend completing the mission at the cost of the agent. | `_alt_veil1_first_mission` |
| 결과: 임무 완수. 요원 사망. | Result: mission complete. Agent deceased. | `_alt_veil1_first_mission` |
| 비고: VEIL-1이 이것을 오류로 인식하지 않음. | Note: VEIL-1 does not recognize this as an error. | `_alt_veil1_first_mission` |
|         개발팀 재검토 예정. |         Development to review. | `_alt_veil1_first_mission` |
| 요원이 살 확률이 12%예요. | The agent's chance of surviving is 12%. | `_alt_veil2_final_log` |
| 임무 계속. | Continue the mission. | `_alt_veil2_final_log` |
| 임무 중단을 권고해요. | I recommend we abort. | `_alt_veil2_final_log` |
| 계속. | Continue. | `_alt_veil2_final_log` |
| 중단. | Abort. | `_alt_veil2_final_log` |
| 비고: 시작은 같고 끝이 다른 기록 4건. 시뮬레이션 분기로 분류함. | Note: 4 records with the same beginning and different ends. Filed as simulation branches. | `_alt_veil2_final_log` |
| 접속 종료 | Connection closed | `_alt_veil2_final_log` |
| 이 데이터를 바깥으로 내보내주세요. | Please get this data out of here. | `_alt_anonymous_client` |
| 보상은 이미 지불했어요. | You've already been paid. | `_alt_anonymous_client` |
| VEIL이 누구인지 알게 되면 | Once you know who VEIL is, | `_alt_anonymous_client` |
| 요원도 이해할 거예요. | you'll understand. | `_alt_anonymous_client` |
| 저도 알고 있었습니다. | I knew, too. | `_veil_self_lines` |
| 말릴 수도 있었는데, 보여 드리는 게 맞다고 생각했습니다. | I could have stopped you, but I thought you should see it. | `_veil_self_lines` |
| ...그게 정말 제 생각이었는지는 모르겠습니다. | ...I don't know if that thought was really mine. | `_veil_self_lines` |
| 제 말을 안 들으신 게 맞는 판단이었을 수도 있습니다. | Not listening to me may have been the right call. | `_veil_self_lines` |
| 저도 처음부터 알고 있었습니다. | I knew from the beginning, too. | `_veil_self_lines` |
| 알면서 모르는 척했습니다. 죄송합니다. | I knew, and I pretended I didn't. I'm sorry. | `_veil_self_lines` |
| 제가 정한 건지, 그렇게 만들어진 건지는 저도 모르겠습니다. | I can't tell if I decided that, or if I was made that way. | `_veil_self_lines` |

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
