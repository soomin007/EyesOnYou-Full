class_name KeyNames
extends RefCounted

# 글쇠 이름. 게임은 글쇠를 놓인 자리(미국 자판 기준)로 받는다. 그래서 프랑스 자판에서는 왼쪽으로 가는 자리에
# A 가 아니라 Q 가 적혀 있다. 화면에는 지금 쓰는 자판에 적힌 글자를 보여 준다.
#   데스크톱: 엔진에 묻는다.
#   웹: 브라우저에 묻는다. 다른 사이트에 끼워진 화면에서는 브라우저가 알려 주지 않으므로, 눌린 글쇠를 보고 알아낸다(learn).
# 한글이나 키릴 문자 자판의 글쇠에는 라틴 글자도 함께 적혀 있으니 라틴 글자를 그대로 쓴다.

const AZERTY: Dictionary = {KEY_A: KEY_Q, KEY_Q: KEY_A, KEY_W: KEY_Z, KEY_Z: KEY_W}
const _ASK: String = "try{navigator.keyboard.getLayoutMap().then(function(m){var o={};m.forEach(function(v,k){o[k]=v});window.eoyKeys=JSON.stringify(o)},function(){})}catch(e){}"

static var _here: Dictionary = {}     # 자리 → 이 자판에 적힌 글자
static var _told: bool = false        # 브라우저의 답을 받았다

static func boot() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval(_ASK, true)

static func of(code: int) -> String:
	return OS.get_keycode_string(at(code))

static func at(code: int) -> int:
	if not _latin(code):
		return code
	if _here.has(code):
		return int(_here[code])
	if OS.has_feature("web"):
		_listen()
		return int(_here.get(code, code))
	if DisplayServer.get_name() == "headless":
		return code
	var k: int = DisplayServer.keyboard_get_keycode_from_physical(code as Key)
	return k if _latin(k) else code

# 눌린 글쇠가 아는 것과 다르면 배운다. 배운 것이 있으면 true 이고, 부르는 쪽이 안내를 다시 그리게 한다.
static func learn(ev: InputEventKey) -> bool:
	var spot: int = ev.physical_keycode
	var said: int = ev.keycode
	if not ev.pressed or not _latin(spot) or not _latin(said) or at(spot) == said:
		return false
	_here[spot] = said
	if int(AZERTY.get(spot, 0)) == said:      # 한 글자만 어긋나도 나머지 셋을 함께 안다
		_here.merge(AZERTY, true)
	return true

static func _latin(code: int) -> bool:
	return code >= KEY_A and code <= KEY_Z

static func _listen() -> void:
	if _told:
		return
	var raw: Variant = JavaScriptBridge.eval("window.eoyKeys||''", true)
	if not (raw is String) or str(raw) == "":
		return
	_told = true
	var map: Variant = JSON.parse_string(str(raw))
	if not (map is Dictionary):
		return
	for k in range(KEY_A, KEY_Z + 1):
		var v: String = str((map as Dictionary).get("Key" + char(k), "")).to_upper()
		if v.length() == 1 and _latin(v.unicode_at(0)):
			_here[k] = v.unicode_at(0)
