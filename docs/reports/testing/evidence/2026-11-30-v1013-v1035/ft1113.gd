extends SceneTree
## v10.35 字体重裁：五位说话者的全部短句（中英）+ 名字，逐字查各字体有没有这个字；再查 charset.txt 的每个字
func _init() -> void:
	var fonts := {}
	for f in DirAccess.get_files_at("res://assets/fonts"):
		if f.ends_with(".otf") or f.ends_with(".ttf"):
			fonts[f] = load("res://assets/fonts/" + f) as FontFile
	var text := ""
	for id in ["hunter_1", "hunter_2", "core_guardian", "grand_magus", "great_clock"]:
		var d := BarkDef.get_def(StringName(id))
		if d == null: print("FT1113 没有 ", id); continue
		for l in d.lines:
			text += l.text + String(l.texts.get("en", ""))
	var chars := {}
	for ch in text: chars[ch] = true
	print("FT1113 短句共 %d 个不同的字" % chars.size())
	for fn in fonts:
		var miss := []
		for ch in chars:
			if ch.unicode_at(0) < 33: continue
			if not (fonts[fn] as FontFile).has_char(ch.unicode_at(0)): miss.append(ch)
		print("FT1113 %s：短句缺 %d 字 %s" % [fn, miss.size(), "".join(miss.slice(0, 60))])
	var cs := FileAccess.get_file_as_string("res://assets/fonts/charset.txt")
	for fn in fonts:
		var miss2 := []
		for ch in cs:
			var u := ch.unicode_at(0)
			if u < 0x3000: continue
			if fn != "zz" and u >= 0x3000 and u < 0x4E00 and fn == "cinzel_bold.ttf": continue
			if not (fonts[fn] as FontFile).has_char(u): miss2.append(ch)
		var han := miss2.filter(func(c): return c.unicode_at(0) >= 0x4E00 and c.unicode_at(0) < 0xA000)
		print("FT1113 %s：charset.txt 里 U+3000 以上缺 %d 字（其中汉字 %d：%s）" % [fn, miss2.size(), han.size(), "".join(han.slice(0, 40))])
	quit(0)
