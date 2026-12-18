## MOD-265：铸牌用于武器的对照表（真实匕首 / 兽皮 / 两枚原 Forge.make_token 铸牌；每组只改一项）。
##
##     godot --headless --path . --script res://tools/mod_265_enchant_transfer.gd -- --out [out.md]
extends SceneTree


class Sticky extends GridInventory:
	func remove(_uid: int) -> ItemInstance:
		return null


var db: ItemDatabase


func _inst(id: StringName) -> ItemInstance:
	return ItemInstance.create(db.get_def(id))


func _setup(sticky: bool) -> Dictionary:
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(5, 3), 1, false)
	var knife := _inst(&"knife")
	g.place(knife, Vector2i(0, 0), 0)
	var hide := _inst(&"beast_hide")
	g.try_add(hide)
	var bag: GridInventory = Sticky.new(Vector2i(3, 3), 2, false) if sticky else GridInventory.new(Vector2i(3, 3), 2, false)
	var tok := Forge.make_token(db, _inst(&"knife"), _inst(&"antler"), _inst(&"knife"))
	var tok2 := Forge.make_token(db, _inst(&"knife"), _inst(&"leather_armor"), _inst(&"knife"))
	bag.try_add(tok)
	bag.try_add(tok2)
	return {"g": g, "knife": knife, "hide": hide, "bag": bag, "tok": tok, "tok2": tok2}


func _n(bag: GridInventory) -> int:
	return bag.items().size()


func _row(name: String, s: Dictionary, look: Dictionary, res: Dictionary, orig: String) -> String:
	var knife: ItemInstance = s["knife"]
	return "| %s | %s | %s | %s | %s | %d | %s | %s |" % [name, "能" if bool(look["ok"]) else String(look["why"]), "覆盖" if bool(look.get("replaces", false)) else "空",
		String(res.get("why", "")) if not bool(res.get("ok", false)) else "成功", "有" if knife.state.has(Forge.KEY) else "无",
		_n(s["bag"]), "是" if bool(res.get("deep", true)) else "否", orig]


func _init() -> void:
	db = ItemDatabase.new()
	db.load_dir()
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-265 铸牌消耗与附魔覆盖", "", "原入口 InventoryService.enchant；牌包起始 2 张。工具：`tools/mod_265_enchant_transfer.gd`。", "",
		"| 组 | 查看 | 目标 | 提交 | 匕首附魔 | 牌包剩 | 深拷贝 | 原入口同情形 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
	var off := Mod265Config.from({"forge.enchant_check": false})
	# A 空目标
	var s := _setup(false)
	var k: ItemInstance = s["knife"]
	var lk := Mod265Enchant.look(s["tok"], s["bag"], s["g"], k.uid)
	lines.append(_row("A 空目标", s, lk, Mod265Enchant.confirm(lk, s["tok"], s["bag"], s["g"], k.uid), "同"))
	# B 覆盖
	s = _setup(false)
	k = s["knife"]
	Mod265Enchant.confirm(Mod265Enchant.look(s["tok"], s["bag"], s["g"], k.uid), s["tok"], s["bag"], s["g"], k.uid)
	lk = Mod265Enchant.look(s["tok2"], s["bag"], s["g"], k.uid)
	lines.append(_row("B 已有附魔再用第二张", s, lk, Mod265Enchant.confirm(lk, s["tok2"], s["bag"], s["g"], k.uid), "同"))
	# C 看过后牌被移走
	s = _setup(false)
	k = s["knife"]
	lk = Mod265Enchant.look(s["tok"], s["bag"], s["g"], k.uid)
	var moved: ItemInstance = (s["bag"] as GridInventory).remove((s["tok"] as ItemInstance).uid)
	(s["bag"] as GridInventory).try_add(moved)
	lines.append(_row("C 看过后牌取出又放回同格", s, lk, Mod265Enchant.confirm(lk, s["tok"], s["bag"], s["g"], k.uid), "同"))
	# D 重发
	s = _setup(false)
	k = s["knife"]
	lk = Mod265Enchant.look(s["tok"], s["bag"], s["g"], k.uid)
	Mod265Enchant.confirm(lk, s["tok"], s["bag"], s["g"], k.uid)
	lines.append(_row("D 同一凭据重发", s, lk, Mod265Enchant.confirm(lk, s["tok"], s["bag"], s["g"], k.uid), "牌已无"))
	# E 非武器
	s = _setup(false)
	k = s["knife"]
	lk = Mod265Enchant.look(s["tok"], s["bag"], s["g"], (s["hide"] as ItemInstance).uid)
	lines.append(_row("E 目标是兽皮", s, lk, Mod265Enchant.confirm(lk, s["tok"], s["bag"], s["g"], (s["hide"] as ItemInstance).uid), "拒"))
	# F 来源拒绝移除
	s = _setup(true)
	k = s["knife"]
	lk = Mod265Enchant.look(s["tok"], s["bag"], s["g"], k.uid)
	lines.append(_row("F 来源不放牌", s, lk, Mod265Enchant.confirm(lk, s["tok"], s["bag"], s["g"], k.uid), "照写、牌还在（差异一）"))
	# G 关
	s = _setup(false)
	k = s["knife"]
	lk = Mod265Enchant.look(s["tok"], s["bag"], s["g"], k.uid)
	lines.append(_row("G 开关关", s, lk, Mod265Enchant.confirm(lk, s["tok"], s["bag"], s["g"], k.uid, off), "同"))
	# H 传错来源（原入口）
	s = _setup(false)
	k = s["knife"]
	var wrong := GridInventory.new(Vector2i(2, 2), 7, false)
	lk = Mod265Enchant.look(s["tok"], wrong, s["g"], k.uid)
	lines.append(_row("H 来源传错（本卡）", s, lk, Mod265Enchant.confirm(lk, s["tok"], wrong, s["g"], k.uid), "照写、牌没耗（差异二）"))
	var text := "\n".join(lines) + "\n"
	if path == "":
		print(text)
	else:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("写入 ", path)
	quit(0)
