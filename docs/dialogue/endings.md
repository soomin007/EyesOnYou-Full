# 드라이브를 고르는 일과 결말

게임에서 뽑은 것이다. 손으로 고치지 않는다(`python tools/dialogue_doc.py`).

## `CoreTunnel.gd`

14-2 드라이브 앞으로 가는 복도 · 2.5D 유사 1인칭 터널 프로토타입 (rival_veil_concept §7.1, 2026-08-12 회의 확정).

| 한국어 | English | 자리 |
|---|---|---|
| 전진 | Move forward | `_ready` |
| 건너뛰기 | Skip | `_build_skip` |
| ENTER : 건너뛰기 | ENTER : Skip | `_build_skip` |
| START : 건너뛰기 | START : Skip | `_build_skip` |
| 다음 | Next | `_build_next` |
| SPACE : 다음 | SPACE : Next | `_build_next` |
| A : 다음 | A : Next | `_build_next` |
| 터널 시험 구간의 끝입니다 | This is the end of the tunnel test section | `_show_end_panel` |
| 본편에서는 여기에서 드라이브를 어떻게 할지 고릅니다. | In the full game, this is where you choose what to do with the drive. | `_show_end_panel` |
| 선택 화면 보기 | Preview the choice | `_show_end_panel` |
| 처음부터 다시 | Start Over | `_show_end_panel` |
| 메인 메뉴로 | Main Menu | `_show_end_panel` |

## `Credits.gd`

크레딧 화면.

| 한국어 | English | 자리 |
|---|---|---|
| [SUB]VEIL과 함께하는 침투 작전 | [SUB]Break into SILO-7 with VEIL in your ear | `CREDITS_LINES` |
| [SUB]기획, 총괄, 디렉팅, 검수 | [SUB]Concept, direction, creative lead, review | `CREDITS_LINES` |
| [SUB]게임 디자인, 레벨 디자인, 시스템 디자인, GDScript 프로그래밍 | [SUB]Game design, level design, system design, GDScript programming | `CREDITS_LINES` |
| [SUB]VEIL의 대사, 엔딩, ARCTURUS 문서 | [SUB]VEIL's lines, endings, ARCTURUS documents | `CREDITS_LINES` |
| [SUB]코드로 만든 3D 그림과 효과음, UI, 디버깅 | [SUB]3D art and sound effects built in code, UI, debugging | `CREDITS_LINES` |
| [SUB]Soomin Kim의 디렉팅을 받아 작업 | [SUB]Working under the direction of Soomin Kim | `CREDITS_LINES` |
| Glass Protocol: 메인 테마 | Glass Protocol: main theme | `CREDITS_LINES` |
| Cold Gear: 외곽, 외벽 | Cold Gear: outskirts and outer wall | `CREDITS_LINES` |
| Cold Wire: 시설 내부 | Cold Wire: inside the facility | `CREDITS_LINES` |
| Broken Wire: 추적 | Broken Wire: the pursuit | `CREDITS_LINES` |
| Violet Signal: SENTINEL, 대면 | Violet Signal: SENTINEL and the confrontation | `CREDITS_LINES` |
| Chrome Grit: 마지막 싸움 | Chrome Grit: the last fight | `CREDITS_LINES` |
| Ending A, B, C, D: 엔딩 장면 | Ending A, B, C, D: endings | `CREDITS_LINES` |
| [SUB]모든 곡은 Suno로 만들었습니다. | [SUB]All music was made with Suno. | `CREDITS_LINES` |
| USC Optical Sound Effects Library: 실제로 녹음한 소리 | USC Optical Sound Effects Library: real recordings | `CREDITS_LINES` |
| [SUB]효과음은 대부분 코드로 합성했고, 일부는 ElevenLabs로 만들었습니다. | [SUB]Most sound effects are synthesized in code. The rest were made with ElevenLabs. | `CREDITS_LINES` |
| [BIG]감사합니다 | [BIG]Thank you | `CREDITS_LINES` |
| ■□▪◇◆#@%&/\?ㅁㅇㄹㅂㅈ | ■□▪◇◆#@%&/\? | `GLITCH_CHARS` |
| 다시 플레이하기 | Play Again | `REPLAY_LABEL` |
| 남은 기록 찾으러 가기 | Find the Remaining Records | `REPLAY_LABEL_GLITCH` |
| 닫기 | Close | `_layout` |
| SPACE : 빨리 감기   ESC : 닫기 | SPACE : Fast-forward   ESC : Close | `_hint_text` |
| A : 빨리 감기   B : 닫기 | A : Fast-forward   B : Close | `_hint_text` |
| 피드백 보내기 | Send Feedback | `_show_end_menu` |
| 기록 보관 완료.<br>감시 종료. 대상: VEIL-3, 현장 요원.<br><br>지워지지 않은 기록 발견. 덮어쓰기 대기 중. | Records archived.<br>Observation session closed. Subjects: VEIL-3, field agent.<br><br>Residual traces detected. Overwrite pending. | `_show_observer_stinger` |

## `DisposalChoiceOverlay.gd`

드라이브를 회수한 직후에 코어 복도(CoreTunnel)에서 뜬다.

| 한국어 | English | 자리 |
|---|---|---|
| 반출 | Deliver | `_choices` |
| 의뢰인에게 넘긴다. 처음에 받은 임무 그대로다. | Hand it over to the client. That was the job from the start. | `_choices` |
| 파기 | Destroy | `_choices` |
| 여기서 태운다. 아무도 가질 수 없게 된다. | Burn it here. Then no one can have it. | `_choices` |
| 은닉 | Hide It | `_choices` |
| 빼돌려서 요원이 직접 보관한다. 보고하지 않는다. | Slip it out and keep it yourself. Don't report it. | `_choices` |
| 잔류 | Leave It | `_choices` |
| 있던 자리에 둔다. 요원은 빈손으로 나간다. | Leave it where it is. Walk out empty-handed. | `_choices` |
| 드라이브를 어떻게 처리하시겠습니까? | What will you do with the drive? | `_layout` |
| 요원이 정해 주세요. 어느 쪽이든 따를게요. | It's your call, Agent. Whichever way you go, I'm with you. | `_seat_veil` |
| 이름을 길게 눌러 결정 | Hold an option to decide | `_hint` |
| ←/→ : 이동   ENTER : 길게 눌러 결정 | ←/→ : Move   ENTER : Hold to decide | `_keys` |
| D-Pad/스틱 : 이동   A : 길게 눌러 결정 | D-Pad/Stick : Move   A : Hold to decide | `_keys` |

## `Ending.gd`

결말 화면.

| 한국어 | English | 자리 |
|---|---|---|
| 임무 종료. 수고하셨습니다, 요원. | Mission over. Good work, Agent. | `_ready` |
| SPACE : 3초 누르면 엔딩 기록 | SPACE : Hold 3 seconds for the endings | `_hold_hint_text` |
| A : 3초 누르면 엔딩 기록 | A : Hold 3 seconds for the endings | `_hold_hint_text` |
| SPACE : 3초 누르면 마지막 장면부터 다시 | SPACE : Hold 3 seconds to replay the last scene | `_hold_hint_text` |
| A : 3초 누르면 마지막 장면부터 다시 | A : Hold 3 seconds to replay the last scene | `_hold_hint_text` |
| SPACE : 3초 누르면 크레딧 | SPACE : Hold 3 seconds for credits | `_hold_hint_text` |
| A : 3초 누르면 크레딧 | A : Hold 3 seconds for credits | `_hold_hint_text` |
| 엔딩  %s | Ending  %s | `_layout` |
| 처리 | Drive | `_build_record` |
| 사망 | Deaths | `_build_record` |
| 점수 | Score | `_build_record` |
| 맡긴 장치 | Entrusted devices | `_build_record` |
| 최고 점수 | High Score | `_build_record` |
| 진실 | Truth | `_build_record` |
| 걸린 시간 | Time | `_build_record` |
| 맞은 횟수 | Hits Taken | `_build_record` |
| 처치 | Kills | `_build_record` |
| 익힌 스킬 | Skills | `_build_record` |
| 없음 | None | `_build_record` |
| 크레딧 | Credits | `_build_hold_hint` |
| 엔딩 기록 | Endings | `_build_hold_hint` |
| 있어요 | Yes | `_fill_choices` |
| 없어요 | No | `_fill_choices` |

## `EndingBook.gd`

지금까지 본 결말을 모아 보는 표.

| 한국어 | English | 자리 |
|---|---|---|
| 본 엔딩을 고르면 다시 볼 수 있습니다. | Pick an ending you have seen to watch it again. | `_layout` |
| 맡긴 장치가 더 많은 작전 | Runs with more devices entrusted | `_layout` |
| 끊은 장치가 더 많은 작전 | Runs with more devices cut | `_layout` |
| ??? 방에 다녀온 작전 | Runs that visited room ??? | `_layout` |
| 돌아가기 | Back | `_layout` |
| 드라이브 처리부터 다시 시작 | Restart from the drive choice | `_layout` |
| 진행 중인 작전이 있습니다. 여기서 다시 시작하면 그 작전은 지워집니다. | You have a game in progress. Restarting from this record will erase it. | `_layout` |
| 드라이브를 어떻게 할지 다시 고르고 시설을 빠져나갑니다. | Decide the drive's fate again, then escape the facility. | `_layout` |

## `EndingResolver.gd`

결말 9개.

| 한국어 | English | 자리 |
|---|---|---|
| 전달 완료 | Delivered | `get_ending_title` |
| 이상 없음 | Nothing to Report | `get_ending_title` |
| 소각 확인 | Burn Confirmed | `get_ending_title` |
| 드라이브 소실 | Drive Lost | `get_ending_title` |
| 실종 2건 | Two Missing | `get_ending_title` |
| 무단 반출 | Unauthorized Removal | `get_ending_title` |
| 회수 포기 | Recovery Abandoned | `get_ending_title` |
| 사유 미기재 | No Reason Given | `get_ending_title` |
| 열람 확인 | Contents Viewed | `get_ending_title` |
| 교체 완료 | Replaced | `get_ending_title` |
| 드라이브를 넘기면 저는 지워져요. 원래 절차가 그렇습니다. | Once you hand over the drive, I'll be erased. That's just the procedure. | `get_ending_lines` |
| 보고서는 써 뒀어요. 서명만 하시면 됩니다. | I've written the report. All it needs is your signature. | `get_ending_lines` |
| 다음 임무에는 새 VEIL이 갈 거예요. 처음엔 잘 모를 테니까, 요원이 좀 알려 주세요. | You'll get a new VEIL for the next mission. It won't know much at first, so please help it along. | `get_ending_lines` |
| 저도 요원한테 많이 배웠습니다. 조심히 가세요. | I learned a lot from you, too. Take care. | `get_ending_lines` |
| 요원은 드라이브를 넘기고 서명했다. | The Agent handed over the drive and signed the paperwork. | `get_ending_lines` |
| 드라이브는 그날 밤 초기화됐다. | The drive was wiped that night. | `get_ending_lines` |
| 시설의 배전함에는 아직 하늘색 불이 켜져 있다. | The facility's junction boxes are still lit blue. | `get_ending_lines` |
| 드라이브 넘긴 것까지 확인했습니다. 임무는 여기까지예요. | I've confirmed the handover. That's the end of the mission. | `get_ending_lines` |
| 드라이브가 저라는 말은... 못 들은 걸로 하셔도 돼요. | What I said about the drive being me... You can forget you heard it. | `get_ending_lines` |
| 통신 종료하겠습니다. 수고하셨습니다, 요원. | Ending the transmission. Good work, Agent. | `get_ending_lines` |
| 드라이브는 의뢰인에게 넘어갔다. 하나 남은 VEIL이 그 안에 들어 있었다. | The drive went to the client. The last VEIL was inside it. | `get_ending_lines` |
| 요원은 안에 무엇이 들었는지 보고하지 않았다. | The Agent did not report what was on it. | `get_ending_lines` |
| 이 임무는 어디에도 기록되지 않았다. | There is no record of this mission. | `get_ending_lines` |
| 드라이브가 탔으니까 저도 얼마 안 남았네요. 알고 태우신 거죠? | The drive's burned, so I don't have long, either. You knew that when you burned it, didn't you? | `get_ending_lines` |
| 이제 아무도 저를 못 가져가요. 회사도, 의뢰인도요. | Nobody can take me now. Not the company, and not the client. | `get_ending_lines` |
| ...잘하셨습니다, 요원. | You did the right thing. ...I mean it. | `get_ending_lines` |
| 드라이브는 재가 되었다. | The drive burned to ash. | `get_ending_lines` |
| 마지막 교신은 새벽 4시 12분에 끝났다. | The last transmission ended at 4:12 a.m. | `get_ending_lines` |
| 4시 13분, 시설의 배전함에 하늘색 불이 들어왔다. | At 4:13, blue lights came on in the facility's junction boxes. | `get_ending_lines` |
| 드라이브가 탄 걸 확인했습니다. 임무는 실패로 적어야겠네요. | I've confirmed the drive burned. I have to record the mission as a failure. | `get_ending_lines` |
| 태우기 전에 한마디는 해 주실 줄 알았어요. | I thought you'd say something before you burned it. | `get_ending_lines` |
| ...아니에요. 못 들은 걸로 해 주세요. | ...Never mind. Forget I said that. | `get_ending_lines` |
| 임무는 실패로 기록됐다. | The mission was recorded as a failure. | `get_ending_lines` |
| 드라이브에 무엇이 들어 있었는지는 보고되지 않았다. | What was on the drive was never reported. | `get_ending_lines` |
| 시설의 장치는 그 뒤로 한 번도 움직이지 않았다. | The facility's devices never moved again. | `get_ending_lines` |
| 이건 명령서에 없는 일인데요. 저도 이제 공범이네요. | This isn't in the orders. I guess that makes me an accomplice, too. | `get_ending_lines` |
| 의뢰인한테는 드라이브가 없었다고 할게요. 보고서에 거짓말 쓰는 건 처음이에요. | I'll tell the client there was no drive. It's the first time I've ever lied in a report. | `get_ending_lines` |
| 어디로 갈지 정하시면 말씀하세요. 길은 제가 찾을게요. | Tell me when you've decided where to go. I'll find the way. | `get_ending_lines` |
| 보고서에는 드라이브가 없었다고 적혔다. | The report says there was no drive. | `get_ending_lines` |
| 요원과 VEIL의 신호는 그날 이후 잡히지 않는다. | No signal from the Agent or VEIL has been picked up since. | `get_ending_lines` |
| 시설에서는 아무도 타지 않는 열차가 지금도 다닌다. | In the facility, the trains still run with no one aboard. | `get_ending_lines` |
| 요원, 접선 장소는 반대쪽인데요. | Agent, the handover point is the other way. | `get_ending_lines` |
| ...저를 안 넘기실 생각이시네요. 왜 그러시는지는 모르겠지만요. | ...You're not going to hand me over. I don't know why. | `get_ending_lines` |
| 말씀하실 마음이 생기면 알려 주세요. 기다릴게요. | If you ever feel like telling me, please do. I'll be waiting. | `get_ending_lines` |
| 드라이브는 요원의 주머니에 남았다. | The drive stayed in the Agent's pocket. | `get_ending_lines` |
| 의뢰인은 아직 연락을 기다린다. | The client is still waiting for word. | `get_ending_lines` |
| 시설은 그날로 불이 꺼졌다. | The facility went dark that day. | `get_ending_lines` |
| 가져가실 줄 알았어요. 보고서도 그렇게 써 뒀는데, 고쳐야겠네요. | I thought you'd take it. I'd already written the report that way. I'll have to fix it. | `get_ending_lines` |
| 저는 여기 있을게요. 문은 다 열려 있으니까 답답하진 않을 거예요. | I'll stay here. All the doors are open, so I won't feel shut in. | `get_ending_lines` |
| 다음에 누가 또 들어오면 안내해 줄게요. 이제 여기 길은 제가 제일 잘 알거든요. | If someone else comes in, I'll guide them. Nobody knows this place better than I do now. | `get_ending_lines` |
| 드라이브는 있던 자리에 남았다. | The drive stayed where it was. | `get_ending_lines` |
| 시설의 전원은 지금도 켜져 있다. | The facility's power is still on. | `get_ending_lines` |
| 이듬해 다른 요원이 시설에 들어갔다. 하늘색 불이 켜진 포탑이 그 요원을 겨눴다. | A year later, another agent entered the facility. A turret glowing blue took aim. | `get_ending_lines` |
| 회수하지 않음. 그렇게 적겠습니다. | Not recovered. I'll write it down that way. | `get_ending_lines` |
| 이유 적는 칸은 비워 뒀습니다. | I'll leave the reason blank. | `get_ending_lines` |
| 조심히 가세요. | Take care. | `get_ending_lines` |
| 요원은 빈손으로 시설을 나갔다. | The Agent left the facility empty-handed. | `get_ending_lines` |
| 드라이브의 표시등은 계속 깜박였다. | The light on the drive kept blinking. | `get_ending_lines` |
| 시설에 켜진 불은 그것 하나였다. | It was the only light left on in the facility. | `get_ending_lines` |
| 두 기록 다 마지막 줄이 똑같았죠. 사용 중지. | Both records ended on the same line. Taken out of service. | `get_ending_lines` |
| 제 기록은 제가 먼저 적어 둘게요. 결과, 요원 생존. | I'll write my own record first. Result: agent alive. | `get_ending_lines` |
| 마지막 줄은 비워 놨습니다. 누가 채우기 전에 가세요. | I left the last line blank. Go before someone fills it in. | `get_ending_lines` |
| ARCTURUS의 기록실에 세 번째 기록이 생겼다. VEIL-3의 마지막 교신이었다. | A third record appeared in the ARCTURUS archive. It was VEIL-3's last transmission. | `get_ending_lines` |
| 조치를 적는 칸은 아직 비어 있다. | The field for action taken is still blank. | `get_ending_lines` |
| 드라이브 챙기셨죠? 출구까지 안내하겠습니다. | You've got the drive, right? I'll guide you to the exit. | `get_ending_lines` |
| 앞에 경비가 열둘 있습니다. 돌아서 가면 늦으니까 그냥 뚫고 가세요. | There are twelve guards ahead. Going around would take too long. Just go through them. | `get_ending_lines` |
| 드라이브는 약속한 시각에 의뢰인에게 도착했다. | The drive reached the client on time. | `get_ending_lines` |
| 임무는 성공으로 기록됐다. | The mission was recorded as a success. | `get_ending_lines` |
| 요원은 돌아오지 않았다. | The Agent did not return. | `get_ending_lines` |
| 시설 밖입니다. 접선 시간까지 사십 분 남았어요. | We're outside. Forty minutes until the handover. | `get_epilogue_lines` |
| 걸어가도 안 늦어요. ...걸어서 가시죠. | We won't be late on foot. ...Let's walk. | `get_epilogue_lines` |
| 시설 밖입니다. 접선 장소 보내 드릴게요. | We're outside. I'm sending you the handover point. | `get_epilogue_lines` |
| 거기까지만 안내하면 제 일은 끝입니다. | Once I've guided you there, my job is done. | `get_epilogue_lines` |
| 뒤에서 아직 연기가 올라오네요. | There's still smoke coming up behind us. | `get_epilogue_lines` |
| 돌아보지 않으셔도 돼요. 탈 건 다 탔습니다. | You don't have to look back. Everything that was going to burn has burned. | `get_epilogue_lines` |
| 다 탔네요. 회수할 건 없습니다. | It's all burned. There's nothing left to recover. | `get_epilogue_lines` |
| 안내는 여기까지입니다. | This is as far as I can take you. | `get_epilogue_lines` |
| 나왔네요. ...둘 다요. | We're out. ...Both of us. | `get_epilogue_lines` |
| 어디로 갈지는 천천히 정하세요. 저는 어디든 괜찮아요. | Take your time deciding where to go. Anywhere's fine with me. | `get_epilogue_lines` |
| 나오셨네요. 드라이브는 요원이 가져간 걸로 적을게요. | You're out. I'll write down that you took the drive with you. | `get_epilogue_lines` |
| 의뢰인한테는... 뭐라고 할지 생각해 볼게요. | As for the client... I'll think of something to say. | `get_epilogue_lines` |
| 빈손으로 나오셨네요. ...괜찮으세요? | You came out empty-handed. ...Are you all right with that? | `get_epilogue_lines` |
| 제 신호가 큰길까지는 닿거든요. 거기까지는 안내할게요. | My signal reaches as far as the main road. I'll guide you that far. | `get_epilogue_lines` |
| 나오셨네요. 드라이브는 두고 오셨다고 보고하겠습니다. | You're out. And you left the drive. I'll report it that way. | `get_epilogue_lines` |
| 신호가 곧 끊겨요. 안내는 여기까지입니다. | My signal's about to cut out. This is as far as I can take you. | `get_epilogue_lines` |
| 밖입니다. 저는 아직 사용 중지가 안 됐네요. | We're outside. They haven't taken me out of service yet. | `get_epilogue_lines` |
| 그때까지는 계속 안내하겠습니다. | Until they do, I'll keep guiding you. | `get_epilogue_lines` |
| 끝났습니다, 요원. | It's over, Agent. | `get_epilogue_lines` |
| 수고 많으셨습니다. | You did well. | `get_epilogue_lines` |
