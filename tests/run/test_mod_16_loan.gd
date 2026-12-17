## MOD-16 A1：借包开关解析与开局页试摆 —— 原配置、开发覆盖（只能关）、角色与教程资格；不加覆盖时与原版 P07ExpeditionBags.on
## 逐格一致；开着三名角色摆借包、不发首赠；关着不生成借件、首赠按原逻辑只一次、自有包照用；换自有、卸下预览、确认、放回、
## 恢复推荐走原服务；关着每一步都拒绝且这一页一格不动；放不下整步拒绝；与普通额外背包掉落无依赖
extends RefCounted

const K := preload("res://core/run/mod_16/mod16_loan_keys.gd")
const R := preload("res://core/run/mod_16/mod16_loan_rules.gd")
const L := preload("res://core/run/faith/p07_loan_layout.gd")

const IDS: Array[StringName] = [&"andreus", &"marcus", &"brutus"]


static func _ch(c: TestSupport.Content, id: StringName) -> CharacterDef:
	for ch in c.characters:
		if ch.id == id:
			return ch
	return null


## 不在推荐表里的替身角色（同安德烈乌斯的棋盘，换个 id）
static func _stranger(c: TestSupport.Content) -> CharacterDef:
	var ch := _ch(c, &"andreus").duplicate() as CharacterDef
	ch.id = &"stranger"
	return ch


static func _eff(legacy: Variant, ch: CharacterDef, tutorial: bool = false, dev: Variant = {}) -> Dictionary:
	return K.effective(K.resolve(legacy, dev), ch, tutorial)


static func _page(c: TestSupport.Content, meta: MetaState, ch: CharacterDef, eff: Dictionary, off: Array) -> Dictionary:
	var b := GridInventory.new(ch.board_size, RunState.BOARD_ID, true)
	ch.shape_board(b, c.items, meta.allocate_uid, false)
	var res := R.prepare(eff, b, ch, meta, c.items, off)
	return {"board": b, "res": res}


static func _put(c: TestSupport.Content, meta: MetaState, b: GridInventory, id: StringName, at: Vector2i) -> ItemInstance:
	var inst := ItemInstance.create(c.items.get_def(id))
	inst.uid = meta.allocate_uid()
	return inst if b.place(inst, at, 0) else null


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-16 A1 · 开关解析：原配置真假、缺 = 关、坏值按原版关；开发覆盖只能关、覆盖坏值忽略；再叠角色与教程")
	t.eq([K.resolve(true)["final"], K.resolve(false)["final"], K.resolve(null)["final"]], [true, false, false], "原配置开 / 关 / 缺")
	var bad := K.resolve("yes")
	t.eq([bad["final"], bad["why"], bad["notes"]], [false, K.WHY_RULE_OFF, [K.NOTE_RULE_BAD]], "原配置坏值：按原版关并记下")
	var dev_off := K.resolve(true, {K.KEY: false})
	t.eq([dev_off["final"], dev_off["why"]], [false, K.WHY_DEV_OFF], "开发覆盖关：关")
	var dev_on := K.resolve(false, {K.KEY: true})
	t.eq([dev_on["final"], dev_on["why"]], [false, K.WHY_RULE_OFF], "开发覆盖开：不绕过原配置")
	var dev_bad := K.resolve(true, {K.KEY: 1})
	t.eq([dev_bad["final"], dev_bad["notes"]], [true, [K.NOTE_DEV_BAD]], "覆盖值不是真假：忽略")
	t.eq(K.resolve(true, "junk")["final"], true, "覆盖表不是字典：当没有")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var stranger := _stranger(c)
	t.eq(_eff(true, stranger)["why"], K.WHY_ROLE, "替身角色：不借")
	t.eq(_eff(true, null)["why"], K.WHY_ROLE, "没选角色：不借")
	t.eq(_eff(true, _ch(c, &"brutus"), true)["why"], K.WHY_TUTORIAL, "教程章：不借")
	t.eq(_eff(true, _ch(c, &"brutus"), true, {K.KEY: true})["on"], false, "开发覆盖开也不绕过教程")
	var diff: Array = []
	var chars: Array = [null, stranger]
	for id in IDS:
		chars.append(_ch(c, id))
	for legacy in [true, false]:
		for tut in [true, false]:
			for ch in chars:
				var mine := bool(_eff(legacy, ch, tut)["on"])
				if mine != K.legacy_on(legacy, ch, tut):
					diff.append([legacy, tut, String(ch.id) if ch != null else "-"])
	t.eq(diff, [], "不加覆盖：与原版 P07ExpeditionBags.on 逐格一致（2 × 2 × 5）")


static func run_prepare_on(t: TestCase) -> void:
	t.begin("MOD-16 A1 · 开着：三名角色各摆三只借包在推荐位，不发首赠、不动包架；容量同推荐表")
	var c := TestSupport.load_content("free_mode", ["characters"])
	for id in IDS:
		var ch := _ch(c, id)
		var meta := MetaState.new()
		var off: Array = []
		var p := _page(c, meta, ch, _eff(true, ch), off)
		var b: GridInventory = p["board"]
		var res: Dictionary = p["res"]
		t.eq([(res["loans"] as Array).size(), int(res["gifted"]), off.size()], [3, 0, 0], "%s：三只借包摆上，不发首赠" % id)
		t.eq([meta.bag_grants.has(id), meta.rack.item_count()], [false, 0], "%s：首赠资格没用掉，包架空" % id)
		var r := P07ExpeditionBags.room(b, ch, meta, c.items, off)
		t.eq(int(r["free"]), int(P07ExpeditionBags.plan_rows(ch)["cap"]), "%s：可用 %d" % [id, int(r["free"])])
		t.eq(R.snapshot(b, meta, off)["loans"].size(), 3, "%s：抄下三只借包" % id)


static func run_prepare_off(t: TestCase) -> void:
	t.begin("MOD-16 A1 · 关着：不生成借件；首赠按原逻辑只发一次，再开这一页从包架摆同一批包；先开后关也只发一次；开发覆盖关同原配置关")
	var c := TestSupport.load_content("free_mode", ["characters"])
	for id in IDS:
		var ch := _ch(c, id)
		for how in ["rule", "dev"]:
			var eff := _eff(false, ch) if how == "rule" else _eff(true, ch, false, {K.KEY: false})
			var meta := MetaState.new()
			var off: Array = []
			var p := _page(c, meta, ch, eff, off)
			var b: GridInventory = p["board"]
			var res: Dictionary = p["res"]
			var tag := "%s %s" % [id, how]
			t.eq([(res["loans"] as Array).size(), (R.snapshot(b, meta, off)["loans"] as Array).size()], [0, 0], "%s：没有借件" % tag)
			t.eq(int(res["gifted"]), ch.starting_bags.size(), "%s：首赠 %d 只" % [tag, ch.starting_bags.size()])
			var first: Array = (res["from_rack"] as Array).duplicate()
			t.eq(first.size(), ch.starting_bags.size(), "%s：首赠从包架摆上" % tag)
			# 这一页不要了：包回包架（原开局页 _return_bags），再开一页
			for uid in first:
				meta.put_bag(b.remove(int(uid)))
			var again := _page(c, meta, ch, eff, [])
			t.eq([int(again["res"]["gifted"]), (again["res"]["from_rack"] as Array)], [0, first], "%s：再开不再发，摆同一批" % tag)
		var meta2 := MetaState.new()
		_page(c, meta2, ch, _eff(true, ch), [])
		var later := _page(c, meta2, ch, _eff(false, ch), [])
		t.eq(int(later["res"]["gifted"]), ch.starting_bags.size(), "%s：开着时没发，关了第一次发" % id)
		t.eq(int(_page(c, meta2, ch, _eff(false, ch), [])["res"]["gifted"]), 0, "%s：之后不再发" % id)


static func run_steps_on(t: TestCase) -> void:
	t.begin("MOD-16 A1 · 开着走原服务：同款自有替换（东西不动）、卸下先预览不动、确认、放回、恢复推荐；放不下整步拒绝、这一页一格不动")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"andreus")
	var meta := MetaState.new()
	var off: Array = []
	var eff := _eff(true, ch)
	var b: GridInventory = _page(c, meta, ch, eff, off)["board"]
	var knife := _put(c, meta, b, &"knife", Vector2i(0, 1))
	var own := ItemInstance.create(c.items.get_def(&"bag_leather"))
	own.uid = meta.allocate_uid()
	meta.put_bag(own)
	t.eq([R.can_swap(eff, meta, b, "A"), R.can_swap(eff, meta, b, "B")], [true, false], "皮革槽能换，小包槽没有同款")
	var sw := R.step(eff, b, ch, meta, c.items, off, "swap", ["A", own.uid])
	t.check(bool(sw["ok"]) and own.origin == Vector2i(0, 1) and knife.origin == Vector2i(0, 1), "自有皮革包原位换上，小刀不动")
	t.eq([meta.rack.get_item(own.uid), off.size()], [null, 1], "离开包架；借包 A 留在这一页")
	var snap := R.snapshot(b, meta, off)
	var pv := R.step(eff, b, ch, meta, c.items, off, "preview", ["C"])
	t.eq([bool(pv["ok"]), R.snapshot(b, meta, off)], [true, snap], "卸下预览：不动")
	t.check(bool(R.step(eff, b, ch, meta, c.items, off, "unload", ["C"])["ok"]) and off.size() == 2, "确认卸下 C")
	t.check(bool(R.step(eff, b, ch, meta, c.items, off, "put_back", ["C"])["ok"]) and off.size() == 1, "放回 C（等于取消）")
	t.check(bool(R.step(eff, b, ch, meta, c.items, off, "restore")["ok"]), "恢复推荐")
	t.eq([meta.rack.get_item(own.uid) != null, off.is_empty(), (R.snapshot(b, meta, off)["loans"] as Array).size()], [true, true, 3],
		"自有包回包架、三只借包回推荐位")
	t.eq(R.step(eff, b, ch, meta, c.items, off, "burn")["why"], L.WHY_NOTHING, "不认识的步骤拒绝")
	var g := MetaState.new()
	var off2: Array = []
	var full: GridInventory = _page(c, g, ch, eff, off2)["board"]
	for y in full.size.y:
		for x in full.size.x:
			_put(c, g, full, &"ale", Vector2i(x, y))
	var before := R.snapshot(full, g, off2)
	var no := R.step(eff, full, ch, g, c.items, off2, "unload", ["B"])
	t.eq([bool(no["ok"]), String(no["why"]), R.snapshot(full, g, off2)], [false, L.WHY_NO_ROOM, before], "塞满：卸下拒绝，一格不动")


static func run_steps_off(t: TestCase) -> void:
	t.begin("MOD-16 A1 · 关着：每一步都拒绝（mod16:off），这一页、包架、卸下的都不动；换自有按不了")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"marcus")
	var meta := MetaState.new()
	var off: Array = []
	var on := _eff(true, ch)
	var b: GridInventory = _page(c, meta, ch, on, off)["board"]
	var own := ItemInstance.create(c.items.get_def(&"bag_leather"))
	own.uid = meta.allocate_uid()
	meta.put_bag(own)
	var off_eff := _eff(true, ch, false, {K.KEY: false})
	var before := R.snapshot(b, meta, off)
	var whys: Array = []
	for op in R.OPS:
		var args: Array = ["A", own.uid] if op == "swap" else (["A"] if op != "restore" else [])
		whys.append(String(R.step(off_eff, b, ch, meta, c.items, off, op, args)["why"]))
	t.eq(whys, [R.WHY_OFF, R.WHY_OFF, R.WHY_OFF, R.WHY_OFF, R.WHY_OFF], "五种步骤都拒绝")
	t.eq(R.snapshot(b, meta, off), before, "一格不动")
	t.eq(R.can_swap(off_eff, meta, b, "A"), false, "换自有按不了")


static func run_independent(t: TestCase) -> void:
	t.begin("MOD-16 A1 · 与普通额外背包掉落无依赖：解析与试摆不读掉落的包池；进阶角色说明行照原版")
	for path in ["res://core/run/mod_16/mod16_loan_keys.gd", "res://core/run/mod_16/mod16_loan_rules.gd"]:
		var src := FileAccess.get_file_as_string(path)
		t.check(not src.contains("BagPool") and not src.contains("extra_bag") and not src.contains("DropResolver"), "%s 不读掉落包池" % path.get_file())
		t.check(not src.contains("flow.") and not src.contains("DevSettings"), "%s 不读宿主和开发设置（由宿主传入）" % path.get_file())
	var c := TestSupport.load_content("free_mode", ["characters"])
	t.check(not P07ExpeditionBags.advanced_lines(_ch(c, &"andreus")).is_empty(), "安德烈乌斯的进阶说明照原版")
	t.eq(P07ExpeditionBags.advanced_lines(_ch(c, &"brutus")), [] as Array[String], "其他角色没有")
