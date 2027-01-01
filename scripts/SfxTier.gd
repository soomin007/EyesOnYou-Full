extends RefCounted

# 효과음의 층(docs/design/sfx_map.md 의 "크기의 층"). 소리마다 게임에서 얼마나 크게 들려야 하는지를 여기 한 곳에서 정한다.
# 최종 보스의 소리가 다 작다는 지적을 받고 만들었다(2026-12-27). 그때까지는 소리마다 빌려 쓰던 예전 소리의 크기에 맞췄고,
# 그래서 집게가 바닥을 찍는 소리가 요원의 총보다 8phon 작았다. 이제는 무엇을 알리는 소리인지가 크기를 정한다.
#
# 묶음의 소리는 tools/sfx_day.py 가 이 크기에 맞춰 짓고, assets/sfx 의 소리는 SfxPlayer.VOLUME_OFFSETS 로 맞춘다. tools/sfx_level.py --check 가 둘 다 잰다.
# 부르는 자리에서 더하는 dB 는 그 층에서 일부러 벗어날 때만 쓴다. 크게 들려야 하는 소리라면 부르는 자리에서 키우지 말고 층을 옮긴다.

# 층마다 들릴 크기(phon, 귀를 어림한 값은 tools/ear.py). 10 이 늘면 두 배로 크게 들린다. 싸울 때의 음악은 84쯤이다.
const HEARD: Array[float] = [90.0, 86.0, 81.0, 74.0, 66.0]
# 멀어질 때 작아지는 정도(AudioStreamPlayer2D.attenuation). 큰 두 층은 화면 끝에서 나도 거의 그대로 들려야 한다. 보스는 늘 화면의 위쪽 끝에 있다.
const FADE: Array[float] = [0.5, 0.8, 1.2, 1.2, 1.2]
# 그 소리가 나는 동안 음악이 비켜 주는 만큼(dB). 소리를 끝없이 키우는 대신 음악이 물러나야 겹쳐도 찌그러지지 않는다.
const DIP: Array[float] = [4.0, 2.5, 0.0, 0.0, 0.0]
# 층은 높지만 총을 쏠 때마다 나는 것. 음악을 물러나게 하지 않고, 함께 난 다른 소리를 줄이지도 않는다.
const OFTEN: Array[String] = ["boss_weak"]

const LAYERS: Array = [
	# 1층. 곧 맞는다는 예고, 요원이 맞음, 보스의 약점과 끊긴 케이블, 쓰러짐
	["enemy_sniper_charge", "sniper_quick", "sniper_nest", "enemy_bomber_beep", "train_near", "beam_near", "debris_near", "cave_creak",
		"siren_flash", "boss_self_destruct_alarm", "boss_alert_text", "boss_windup", "boss_lock", "boss_sweep", "boss_dash", "turret_aim",
		"thread_tug", "thread_line", "thread_burn", "arm_run", "arm_sweep", "head_swoop", "eye_gaze", "ring_snap",
		"player_hurt", "player_death", "arc_hit", "steam_hit", "fire_hit", "rock_hit", "water_hit", "spike_hit",
		"boss_weak", "boss_phase_change", "boss_death", "hand_break", "mask_crack", "hood_shed", "head_fall", "eye_wake",
		"line_cut", "veil_cut", "thread_cut", "last_thread", "line_retake", "train_grab"],
	# 2층. 폭발과 무거운 장치
	["bomb_explode", "enemy_bomber_explode", "boss_slam", "hand_slam", "collapse", "blast_layer", "cave_fall", "ring_smash", "ring_land", "shutter_burst", "cover_break",
		"boss_missile_launch", "boss_stall", "boss_steam", "jet", "train_pass", "train_call", "train_go", "train_stop", "train_slam", "beam_knock",
		"shutter", "gate_up", "gate_down", "gate_land", "weight_hoist", "hatch_open", "gate_unlock", "drop_platform_descend", "water_rise", "power_cut", "blackout_fade_in",
		"light_clunk", "plug_in", "lock_break", "drive_out", "veil_take", "old_breath", "enemy_call", "station_wake", "station_rest"],
	# 3층. 요원의 총, 적의 총, 맞은 적과 쓰러진 적, 던지기, 판의 결과
	["bullet_fire", "mg_fire", "enemy_patrol_fire", "enemy_sniper_fire", "gun_ours", "bullet_impact_enemy", "enemy_hurt", "bullet_deflect_shield", "enemy_death", "boss_hurt",
		"enemy_notice", "lamp_break", "drip_hit", "box_knock", "box_loose", "thread_hit", "cloth_hit", "letter_pluck", "turret_turn", "panel_fall",
		"skill_active_use", "enemy_grenade_throw", "bomb_throw", "enemy_drone_drop", "near_dodge", "lever_pull", "plate_step_active", "takedown", "takedown_rush",
		"levelup", "stage_clear_chime", "challenge_clear", "challenge_fail", "eyes_stand", "robot_jump", "arms_pick", "arms_out"],
	# 4층. 이동, 줍기, 단추
	["player_jump", "player_jump_air", "player_dash", "xp_collect", "heal_shard", "hp_collect", "skill_pick", "lamp_lit", "field_off", "envelope",
		"plate_step_inactive", "torch_click", "drive_grip", "hook_catch", "bestiary_first_seen", "arcturus_enter", "arms_drop", "ui_confirm", "ui_cancel", "ui_pause_open"],
	# 5층. 발소리, 탄피와 잔해, 배경
	["player_step", "player_land", "bullet_impact_wall", "body_fall", "shell_fall", "box_lid", "box_drop", "veil_subtitle_in", "terminal_typewrite", "ui_focus", "ui_slider_tick", "enemy_drone_hover"],
]

# 같은 층에서 조금 벗어나게 둔 것(phon). 3 을 넘지 않는다. 까닭을 함께 적는다.
const NUDGE: Dictionary = {
	"boss_weak": -2.0,            # 약점을 맞히는 동안 총을 쏠 때마다 난다
	"player_death": 1.5,          # 한 판에 한 번, 모든 것이 멎는 순간이다
	"arc_hit": -2.0, "steam_hit": -2.0, "fire_hit": -2.0, "rock_hit": -2.0, "water_hit": -2.0, "spike_hit": -2.0,      # 요원이 맞는 소리와 함께 난다. 무엇에 맞았는지는 그 밑에 깔리면 된다
	"head_fall": -2.0,            # 천 뭉치다. 쇠가 떨어지는 소리들보다 둔하다
	"arcturus_enter": -2.5,       # 봉우리가 높아 더 키우면 겹칠 때 깨진다
	"eye_gaze": -2.0,             # 좁은 음 하나라 같은 크기면 귀를 찌른다
	"sniper_quick": -1.5, "sniper_nest": -1.5, "enemy_sniper_charge": -1.5, "turret_aim": -1.5,      # 위와 같다
	"bomb_explode": 1.5,          # 이 게임에서 가장 요란해도 되는 폭발이다(2026-12-27 사용자)
	"enemy_bomber_explode": 2.5,  # 자폭이 여느 폭탄보다 작으면 하찮게 들린다
	"train_call": -2.0,           # 음이 고른 나팔이라 귀를 찌른다
	"robot_jump": -3.0,           # 로봇이 여럿인 방에서는 자주 난다. 총소리보다 작아야 한다
	"hatch_open": -2.0, "light_clunk": -2.5, "jet": -2.0,      # 위험하지 않은 장치이고 한 방에서 여러 번 난다
	"enemy_sniper_fire": 3.0,     # 가장 위험한 총이 총 가운데 가장 커야 한다
	"enemy_death": 1.5,           # 쓰러뜨린 한 발이 그냥 맞힌 한 발보다 또렷해야 한다
	"enemy_notice": 1.5,          # 알아챈 것을 모르면 피할 수 없다
	"thread_cut": -3.0, "last_thread": -3.0,      # 케이블이 끊기는 소리가 조금 크다는 말을 들었다(2026-12-31)
	"box_loose": 1.0, "box_knock": -1.0,      # 한 발 남은 배전함이 더 또렷해야 한다
	"thread_hit": 1.0,
	"mg_fire": -2.0,              # 1초에 열 번 난다
	"gun_ours": -3.0,             # 우리 편의 총은 위험하지 않다. 적의 총보다 먼저 귀에 들어오면 안 된다
	"bullet_deflect_shield": -2.0,      # 연달아 쏘는 동안 계속 난다
	"letter_pluck": -2.0, "eyes_stand": -3.0,      # 곡이 꺼진 화면에서도 난다. 놀라게 하지 않는다
	"skill_active_use": -2.5,     # 던지는 소리가 터지는 소리와 다투면 안 된다
	"player_dash": 3.0,           # 가끔 하는 큰 몸짓이다. 늘 하는 뛰기보다 뚜렷하게 크다
	"player_jump": -2.0, "player_jump_air": -2.0,      # 한 판에 수백 번 뛴다
	"ui_focus": -3.0, "ui_slider_tick": -3.0, "terminal_typewrite": -3.0,      # 잇달아 난다
	"player_step": -1.5,
}
