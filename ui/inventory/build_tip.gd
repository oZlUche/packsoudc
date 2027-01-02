## P04（docs/collaboration/P04.md「发现与一次可选体验」第 4 条）：悬浮窗里的构筑三层说明 —— 永久词条、孤王行囊（包内）、大地守护（本局）。
## 判定全部读 [BuildLayers]（编译、试摆共用的那一份），这里只把结果写成字：
## - 短提示（正文里，[method short_lines]）：每层一行，写条件和差值；没生效的写「休眠 / 失效」和原因，失效时点名第二件物品或跨包。
## - 详情（固定悬浮窗后展开，[method detail]）：按「永久 / 包内 / 本局」分列生效的，最后一组「失效原因」。
## 中英文同义；颜色之外，状态都有字、差值都有箭头和单位。不自动腾格，只说明
class_name BuildTip
extends RefCounted

const PERM := "perm"
const BAG := "bag"
const RUN := "run"


## 这件道具在 [param board] 上的构筑层：[{layer, text, ok, why}]。[param fighters] 是参战件（空 = 按棋盘推：非包、没标不参战）；
## [param faith_id] 是有效信仰的神 ID（空 = 没有）。不在棋盘上（[param board] 空）只列词条和它的条件，没有状态
static func rows(inst: ItemInstance, board: GridInventory = null, fighters: Array[int] = [], faith_id: StringName = &"") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if inst == null or inst.def == null:
		return out
	var on_board := board != null and board.has_item(inst.uid)
	if on_board and fighters.is_empty():
		fighters = fighters_of(board)
	_affix_rows(inst, board if on_board else null, out, fighters)
	if on_board:
		_solo_rows(inst, board, fighters, out)
		_guard_rows(inst, board, fighters, faith_id, out)
	return out


## 棋盘上的参战件：不是包、没标不参战（和编译的口径一致；休眠的护符这类极少数差异不影响这三层）
static func fighters_of(board: GridInventory) -> Array[int]:
	var out: Array[int] = []
	for raw in board.items():
		var it := raw as ItemInstance
		if it != null and not board.acts_as_bag(it.def) and not it.is_benched():
			out.append(it.uid)
	return out


static func _stat_word(def: ItemDef) -> String:
	var stat := ItemAffixes.stat_of(def)
	return Glossary.stat_name(ItemAffixes.STATS.get(stat, stat))


#region 永久词条
## 每行带 affix = 这一行对应的词条 id（flat / pct / edge / room），界面不显示，按 id 对行用
static func _affix_rows(inst: ItemInstance, board: GridInventory, out: Array[Dictionary], fighters: Array[int] = []) -> void:
	var data := MovedAffix.live(inst, board)
	if data.is_empty():
		return
	var r := ItemAffixes.rules()
	var stat := ItemAffixes.stat_for(inst.def, String(data.get("src", "")), r)     # P05-3：按品类的来源用品类主属性
	var word := Glossary.stat_name(ItemAffixes.STATS.get(stat, stat))
	var deep := {}
	if board != null:
		deep = EarthHeaven.depths(board)
	var always: Variant = null     # 无条件的两种：在棋盘上记生效，不在棋盘上不写状态
	if board != null:
		always = true
	for raw in data.get("rolls", []):
		var row: Dictionary = raw
		var id := StringName(String(row.get("id", "")))
		var value := int(row.get("value", 0))
		var layer := RUN if row.has("moved") else PERM     # SCAV-MOVE-01：移来的只管这一局
		if value <= 0:
			continue
		match id:
			ItemAffixes.FLAT:
				out.append({"layer": layer, "affix": String(id), "text": UiText.t("build.flat") % [word, value], "ok": always, "why": ""})
			ItemAffixes.PCT:
				out.append({"layer": layer, "affix": String(id), "text": UiText.t("build.pct") % [word, value], "ok": always, "why": ""})
			ItemAffixes.EDGE:
				var text := UiText.t("build.edge") % [word, value]
				if board == null:
					out.append({"layer": layer, "affix": String(id), "text": text, "ok": null, "why": UiText.t("build.edge_need")})
				else:
					var ok := BuildLayers.touches_edge(inst, deep)
					out.append({"layer": layer, "affix": String(id), "text": text, "ok": ok, "why": "" if ok else UiText.t("build.edge_need")})
			ItemAffixes.ROOM:
				var need := int(((r.get("candidates", {}) as Dictionary).get(String(ItemAffixes.ROOM), {}) as Dictionary).get("min_free", 2))
				var text := UiText.t("build.room") % [word, value]
				if board == null:
					out.append({"layer": layer, "affix": String(id), "text": text, "ok": null, "why": UiText.t("build.room_need") % need})
					continue
				var bag := board.bag_of(inst.uid)
				if bag == GridInventory.EMPTY_UID:
					out.append({"layer": layer, "affix": String(id), "text": text, "ok": false, "why": UiText.t("build.room_no_bag") % need})
				else:
					var free := BuildLayers.free_cells(board, bag)
					var ok := free >= need
					out.append({"layer": layer, "affix": String(id), "text": text, "ok": ok,
						"why": "" if ok else UiText.t("build.room_short") % [free, need], "note": UiText.t("build.room_have") % [free, need] if ok else ""})
			_:
				if AffixKinds.ALL.has(id):
					out.append(_kind_row(inst, board, fighters, id, AffixKinds.text(id, inst.def, value, word, r), layer))


## AFFIX-01 八条的一行：代价条常在；联动条写挨着谁、差什么
static func _kind_row(inst: ItemInstance, board: GridInventory, fighters: Array[int], id: StringName, text: String, layer: String = PERM) -> Dictionary:
	var row := {"layer": layer, "affix": String(id), "text": text, "ok": null, "why": ""}
	if not AffixKinds.LINKED.has(id):
		if board != null:
			row["ok"] = true
		return row
	if board == null:
		row["why"] = AffixKinds.need(id)
		return row
	var got := AffixKinds.link(board, inst.uid, id, fighters)
	row["ok"] = got["ok"]
	row["why"] = AffixKinds.why(board, id, got)
	if bool(got["ok"]):
		row["note"] = UiText.t("affix.with") % Names.of_item(board.get_item(int(got["with"])))
		if id == AffixKinds.ABREAST and not top_block(board, inst.uid):
			row["note"] += UiText.t("affix.not_top")
			row["hint"] = UiText.t("affix.not_top").trim_prefix("；").trim_prefix("; ")     # 词条栏里单写这一句
	return row


## 这面盾的格挡现在是不是最高的（格挡只算最高的一面）
static func top_block(board: GridInventory, uid: int) -> bool:
	var inp := CompileInput.new()
	var spec := BattleCompiler.compile(board, inp)
	var mine := 0
	var most := 0
	for it in spec.items:
		var v := it.stats.total_of(BattleStats.BLOCK)
		most = maxi(most, v)
		if it.source_uid == uid:
			mine = v
	return mine >= most
#endregion


#region 孤王行囊
## 这件挨着的孤王行囊（整件在里面的那只；跨在上面的列出它碰到的每一只）
static func _solo_bags_of(inst: ItemInstance, board: GridInventory) -> Array[int]:
	var out: Array[int] = []
	for raw in board.items():
		var bag := raw as ItemInstance
		if bag == null or bag.def == null or bag.def.bag_solo.is_empty() or not board.acts_as_bag(bag.def):
			continue
		if board.contents_of(bag.uid).has(inst.uid) or board.straddlers_of(bag.uid).has(inst.uid):
			out.append(bag.uid)
	return out


static func _solo_rows(inst: ItemInstance, board: GridInventory, fighters: Array[int], out: Array[Dictionary]) -> void:
	if inst.def.bag_solo.is_empty():
		for bag_uid in _solo_bags_of(inst, board):
			var bag := board.get_item(bag_uid)
			var res := BuildLayers.solo_of(board, bag_uid, fighters)
			var bag_name := Names.of_item(bag)
			if res.has("amount"):
				out.append({"layer": BAG, "text": UiText.t("build.solo") % [bag_name, int(res["free"]), _stat_word(inst.def), int(res["amount"])], "ok": true, "why": ""})
			else:
				out.append({"layer": BAG, "text": bag_name, "ok": false, "why": solo_reason(board, bag_uid, res, inst.uid)})
		return
	# 孤王行囊自己：规则一行 + 现在的状态
	var parts: Array[String] = []
	for stat in ItemAffixes.STATS:
		var per := int(inst.def.bag_solo.get(String(stat), 0))
		if per > 0:
			parts.append("%s +%d" % [Glossary.stat_name(ItemAffixes.STATS[stat]), per])
	var rule := UiText.t("build.solo_rule") % UiText.t("tip.list_sep").join(parts)
	var got := BuildLayers.solo_of(board, inst.uid, fighters)
	if got.has("amount"):
		var who := board.get_item(int(got["uid"]))
		out.append({"layer": BAG, "text": rule, "ok": true, "why": "",
			"note": UiText.t("build.solo_now") % [Names.of_item(who), int(got["free"]), _stat_word(who.def), int(got["amount"])]})
	elif String(got.get("why", "")) == "empty":
		out.append({"layer": BAG, "text": rule, "ok": null, "why": UiText.t("build.why_empty")})
	else:
		out.append({"layer": BAG, "text": rule, "ok": false, "why": solo_reason(board, inst.uid, got, -1)})


## 孤王行囊为什么没给：点名第二件、跨包那件、没参战那件……（[param me] = 正在看的那件，点名时先说别人）
static func solo_reason(board: GridInventory, bag_uid: int, got: Dictionary, me: int) -> String:
	var why := String(got.get("why", ""))
	match why:
		"crowded":
			var names: Array[String] = []
			var touching: Array[int] = []
			touching.append_array(board.contents_of(bag_uid))
			for u in board.straddlers_of(bag_uid):
				if not touching.has(u):
					touching.append(u)
			for u in touching:
				if u != me:
					names.append(Names.of_item(board.get_item(u)))
			if me >= 0:
				return UiText.t("build.why_crowded") % UiText.t("tip.list_sep").join(names)
			return UiText.t("build.why_crowded_n") % [touching.size(), UiText.t("tip.list_sep").join(names)]
		"straddle":
			return UiText.t("build.why_straddle") % Names.of_item(board.get_item(int(got.get("uid", 0))))
		"benched":
			return UiText.t("build.why_benched") % Names.of_item(board.get_item(int(got.get("uid", 0))))
		"no_stat":
			return UiText.t("build.why_no_stat") % Names.of_item(board.get_item(int(got.get("uid", 0))))
		"no_room":
			return UiText.t("build.why_no_room")
		"empty":
			return UiText.t("build.why_empty")
	return why
#endregion


#region 大地守护
static func _guard_rows(inst: ItemInstance, board: GridInventory, fighters: Array[int], faith_id: StringName, out: Array[Dictionary]) -> void:
	var name_text := UiText.t("build.guard")
	var mine := StringName(String(TempLayers.of(inst).get("kind", ""))) == TempLayers.EARTH_GUARD
	if faith_id != TempLayers.EARTH:
		if mine:
			out.append({"layer": RUN, "text": name_text, "ok": false, "why": UiText.t("build.guard_sleep")})
		return
	var grants := BuildLayers.earth_guard_grants(board, fighters)
	if mine:
		var role := StringName(String(EarthHeaven.roles(board, true).get(inst.uid, &"")))
		var role_word := UiText.t("tip.role_%s" % role) if role != &"" else ""
		var self_amount := 0
		var gave := {}
		for g in grants:
			if int(g["from"]) == inst.uid and int(g["to"]) == inst.uid:
				self_amount = int(g["amount"])
			elif int(g["from"]) == inst.uid:
				gave = g
		if self_amount > 0:
			var text := UiText.t("build.guard_self") % [name_text, role_word, self_amount]
			var note := ""
			if role == EarthHeaven.PILLAR:
				note = UiText.t("build.guard_give") % [Names.of_item(board.get_item(int(gave["to"]))), int(gave["amount"])] if not gave.is_empty() else UiText.t("build.guard_none")
			out.append({"layer": RUN, "text": text, "ok": true, "why": "", "note": note})
		else:
			out.append({"layer": RUN, "text": name_text, "ok": false,
				"why": UiText.t("build.guard_dome") % role_word if role != &"" else UiText.t("build.guard_off_board")})
	for g in grants:
		if int(g["to"]) == inst.uid and int(g["from"]) != inst.uid:
			out.append({"layer": RUN, "text": UiText.t("build.guard_get") % [name_text, Names.of_item(board.get_item(int(g["from"]))), UiText.t("tip.role_%s" % g["role"]), int(g["amount"])], "ok": true, "why": ""})
#endregion


#region 成文
static func _layer_word(layer: String) -> String:
	return UiText.t("build." + layer)


## 一行：「永久 · 贴边：格挡 +1」+ 状态（休眠 / 失效 + 原因；生效写 ✓ 和补充）
static func line_of(row: Dictionary) -> String:
	var head := "%s · %s" % [_layer_word(String(row["layer"])), String(row["text"])]
	var ok: Variant = row.get("ok")
	var note := String(row.get("note", ""))
	if ok == null:     # 不在棋盘上：无条件的照常色写，有条件的灰字写条件
		var cond := String(row.get("why", ""))
		if cond == "":
			return "[color=@grant]%s[/color]" % head
		return "[color=@grant]%s%s[/color]" % [head, UiText.t("build.cond") % cond]
	if bool(ok):
		return "[color=@grant]%s ✓[/color]%s" % [head, ("  " + note) if note != "" else ""]
	var key := "build.dormant" if String(row["layer"]) == PERM or String(row["layer"]) == RUN else "build.off"
	return "[color=@dim]%s  %s[/color]" % [head, UiText.t(key) % String(row.get("why", ""))]


static func short_lines(list: Array[Dictionary]) -> Array[String]:
	var out: Array[String] = []
	for row in list:
		out.append(line_of(row))
	return out


## 详情：「永久 / 包内 / 本局」分列生效的，最后「失效原因」。没有构筑层返回空串
static func detail(list: Array[Dictionary]) -> String:
	if list.is_empty():
		return ""
	var lines: Array[String] = ["[b]%s[/b]" % UiText.t("build.detail")]
	var reasons: Array[String] = []
	for layer in [PERM, BAG, RUN]:
		var group: Array[String] = []
		for row in list:
			if String(row["layer"]) != layer:
				continue
			var ok: Variant = row.get("ok")
			if ok == null:
				group.append("  %s%s" % [String(row["text"]), (UiText.t("build.cond") % String(row["why"])) if String(row["why"]) != "" else ""])
			elif bool(ok):
				var note := String(row.get("note", ""))
				group.append("  %s ✓%s" % [String(row["text"]), ("  " + note) if note != "" else ""])
			else:
				group.append("  [color=@dim]%s ✗[/color]" % String(row["text"]))
				reasons.append("  %s · %s：%s" % [_layer_word(layer), String(row["text"]), String(row["why"])] if UiText.lang == "zh" else "  %s · %s: %s" % [_layer_word(layer), String(row["text"]), String(row["why"])])
		if not group.is_empty():
			lines.append(_layer_word(layer))
			lines.append_array(group)
	if not reasons.is_empty():
		lines.append(UiText.t("build.lost"))
		lines.append_array(reasons)
	return "\n".join(lines)
#endregion
