# 문서 안내

물음이 생겼을 때 어느 문서를 열면 되는지 적었다. 아래 표는 이 저장소의 "단일 소스 지도"이기도 하다.
한 주제는 표에 적힌 문서에서만 고치고, 다른 문서는 같은 내용을 되풀이하지 않고 그 문서를 가리킨다.
문서와 코드가 다르게 말하면 코드가 맞다. 그때는 문서를 고친다.

| 갈래 | 이런 물음이 생기면 | 여는 문서 |
|---|---|---|
| 처음 | 무슨 게임이고 어떻게 조작하는가 | [`README.md`](../README.md) |
| | 코드가 어떻게 나뉘어 있고, 규칙과 숫자는 어느 파일에 있는가 | [`SPEC.md`](SPEC.md) |
| | 다음에 무엇을 하면 되는가 | [`design/backlog.md`](design/backlog.md) |
| | 고치기 전에 조심할 함정이 있는가 | [`design/known_issues.md`](design/known_issues.md) |
| | 고친 것을 어떻게 검사하고 화면은 어떻게 찍는가 | [`tools/README.md`](../tools/README.md) |
| | 커밋과 대사 검수와 세션 시작은 어떤 순서로 하는가 | [`CLAUDE.md`](../CLAUDE.md) |
| 싸움과 방 | 적은 언제 알아채고 어떻게 맞서는가. 회복 조각은 어떻게 얻는가. 재미는 무엇으로 재는가 | [`design/fun_pass.md`](design/fun_pass.md) |
| | 이 방은 무엇을 묻고, 적과 보상은 어디에 두는가 | [`design/encounters.md`](design/encounters.md) |
| | 발판과 벽을 놓을 때 무엇을 지켜야 하는가 | [`design/level_design_principles.md`](design/level_design_principles.md) |
| | 방마다 어떤 장치가 있고 왜 넣었는가 | [`design/map_identity_rework.md`](design/map_identity_rework.md) |
| | 막마다 무엇이 달라야 하는가 | [`design/act_identity.md`](design/act_identity.md) |
| | 맵 하나를 여러 방으로 잇고 한 판의 길이를 맞추려면 어떻게 하는가 | [`design/room_chain_expansion.md`](design/room_chain_expansion.md), [`design/pacing_expansion.md`](design/pacing_expansion.md) |
| | 레버와 압력판과 비밀칸은 어느 방에 있는가 | [`design/puzzle_ideas.md`](design/puzzle_ideas.md) |
| | 맵의 네 가지 꼴은 무엇이고, 숨은 문서 방과 도전 방은 어떻게 짜여 있는가 | [`design/world_layout.md`](design/world_layout.md) |
| 성장과 난이도 | 스킬은 어떻게 이어지고 어떤 적에게 강한가 | [`design/growth_system.md`](design/growth_system.md) |
| | 위험한 길을 고르면 무엇을 받는가 | [`design/reward_redesign.md`](design/reward_redesign.md) |
| | 체력과 회복을 왜 이렇게 정했는가 | [`design/hp_survival_economy.md`](design/hp_survival_economy.md) |
| | 요원과 적의 세기는 어떤 기준으로 맞췄는가 | [`design/balance_framework.md`](design/balance_framework.md) |
| | 적의 총을 주워 쓰는 방식을 왜, 어떻게 넣으려 하는가(아직 만들지 않은 제안) | [`design/weapon_pickups.md`](design/weapon_pickups.md) |
| 보스와 라이벌 | SENTINEL 과의 싸움은 어떻게 짜여 있는가 | [`design/sentinel_rework.md`](design/sentinel_rework.md) 9절 |
| | 마지막 보스전은 어떻게 짜여 있는가 | [`design/final_boss_rework.md`](design/final_boss_rework.md) 11절 |
| | 라이벌은 누구이고 무엇을 속이는가 | [`design/rival_veil_concept.md`](design/rival_veil_concept.md) |
| 이야기와 글 | 세계관과 줄거리에서 정해진 것은 무엇인가 | [`STORY.md`](STORY.md) |
| | 왜 같은 임무를 되풀이하고, 왜 VEIL 은 잊는데 라이벌은 기억하는가 | [`design/lore_expansion.md`](design/lore_expansion.md) |
| | 두 번째 판부터 무엇이 달라지는가 | [`design/replay_support_plan.md`](design/replay_support_plan.md), 대사는 [`design/veil_replay_dialogue.md`](design/veil_replay_dialogue.md) |
| | 게임에 나오는 말은 어디에 모여 있는가 | [`dialogue/INDEX.md`](dialogue/INDEX.md) |
| | VEIL 과 라이벌과 문서는 어떤 말투로 쓰는가 | [`design/dialogue_voice.md`](design/dialogue_voice.md), 고쳐 온 기록은 [`design/dialogue_review.md`](design/dialogue_review.md) |
| | 메뉴와 스킬 설명과 소리 자막은 어떤 말투와 낱말로 쓰는가 | [`design/ui_text.md`](design/ui_text.md) |
| | VEIL 은 언제 마음을 열고 그때 말이 어떻게 달라지는가 | [`design/veil_trust_arc.md`](design/veil_trust_arc.md), [`design/veil_pool_remap.md`](design/veil_pool_remap.md) |
| | 글로 알려 줄 것인가, 겪어서 알게 할 것인가 | [`design/show_dont_tell.md`](design/show_dont_tell.md) |
| | 다른 언어로는 어떻게 옮기는가 | [`localization/guide.md`](localization/guide.md) |
| 그림과 소리 | 방과 인물과 화면을 어떤 색과 빛으로 그리는가 | [`design/art_direction.md`](design/art_direction.md) |
| | 그 그림을 코드로 어떻게 그리는가 | [`design/gfx_guide.md`](design/gfx_guide.md) |
| | 인물의 초상을 그려 달라고 할 때 무엇을 건네는가 | [`design/gpt_art_handoff.md`](design/gpt_art_handoff.md) |
| | 효과음은 무엇이 있고 어떻게 만들어 다듬는가 | [`design/sfx_list.md`](design/sfx_list.md), [`design/sfx_trim_guide.md`](design/sfx_trim_guide.md) |
| | 글꼴은 무엇을 쓰고 사용 조건은 무엇인가 | [`assets/fonts/FONTS.md`](../assets/fonts/FONTS.md) |
| | 포스터는 어떤 인상으로 만드는가 | [`poster_brief.md`](poster_brief.md) |
| 내보내기 | 웹에는 어떻게 올리는가 | [`DEPLOY.md`](../DEPLOY.md) |
| | itch.io 페이지에는 무엇을 적는가 | [`release/itch_page.md`](release/itch_page.md) |
| | 사람과 AI 는 무엇을 나눠 맡았는가 | [`contributions.md`](contributions.md) |
| 지난 기록 | 언제 무엇을 왜 바꿨는가 | [`session_logs/`](../session_logs/) |
| | 끝난 계획과 옛 문서는 어디에 있는가 | [`archive/README.md`](archive/README.md) |
| | 보스전을 그렇게 정하기까지 어떤 초안이 있었는가 | [`design/drafts/README.md`](design/drafts/README.md) |
| | 본편을 처음 키울 때 무엇을 생각했는가 | [`design/expansion_plan.md`](design/expansion_plan.md) |
| | 대사집과 지난 문서 정리는 어떤 지시로 했는가 | [`archive/dialogue_collection_workorder.md`](archive/dialogue_collection_workorder.md), [`archive/doc_cleanup_workorder.md`](archive/doc_cleanup_workorder.md), [`archive/doc_cleanup_report.md`](archive/doc_cleanup_report.md) |

문서를 만들거나 옮기면 이 표도 함께 고친다. 새 설계 문서는 `docs/design/` 에 영어 소문자와 밑줄로 된 이름으로 만든다.
할 일이 끝난 계획은 `git mv` 로 `archive/` 에 옮기고, 옮긴 이유를 `archive/README.md` 에 적고, 옛 이름을 가리키던 곳을 저장소 전체에서 찾아 고친다.
