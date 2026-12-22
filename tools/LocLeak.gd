extends RefCounted
# 화면에 보이는 글을 훑어 한국어가 남은 자리를 찾는다(EOY_LANG 으로 다른 언어를 켠 실행에서 쓴다).
# 직접 그리는 글(draw_string)은 여기서 볼 수 없으므로 그림으로 확인한다.

static func scan(n: Node, id: String, seen: Dictionary) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	var said: String = ""
	if n is Label:
		said = n.atr((n as Label).text)
	elif n is Button:
		said = n.atr((n as Button).text)
	elif n is RichTextLabel:
		said = (n as RichTextLabel).get_parsed_text()
	elif n is UiHint:
		said = Loc.t((n as UiHint).text)
	for ch in said:
		var u: int = ch.unicode_at(0)
		if u >= 0xAC00 and u <= 0xD7A3:
			var key: String = said.replace(char(0x2060), "").replace("\n", " / ")
			if not seen.has(key):
				seen[key] = id
				print("[LEAK] %s | %s | %s" % [id, str(n.get_path()).get_slice("/", 3) + "/.../" + str(n.name), key])
			break
	for c in n.get_children():
		scan(c, id, seen)
