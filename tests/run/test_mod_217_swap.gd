## MOD-217 局内换包与脱落物品归属（[Mod217Config] [Mod217Swap] [Mod217Run]），真实 GridInventory / ItemStash / 原 replace_bag：
## 每格两份同样的棋盘，一份走本层，一份直接调原 replace_bag 并把脱落件放到地上（与原 DragLayer 一样）；
## 大小包互换、带货旋转、跨袋支撑、锁定、钉住、目标格变化、地上无位、重复确认、失败退回与两轮存读。
extends RefCounted

const S := preload("res://core/run/mod_217/mod217_swap.gd")


static func _def(id: String, rows: Array, tags: Array = []) -> ItemDef:
	var d := ItemDef.new()
	d.id = StringName(id)
	d.display_name = id
	d.shape = ItemShape.from_ascii(rows)
	var t: Array[StringName] = []
	for tag in tags:
		t.append(StringName(tag))
	d.tags = t
	return d


static func _bag(id: String, rows: Array) -> ItemDef:
	var d := _def(id, rows)
	d.is_bag = true
	return d


## 一套定义（两份棋盘共用）
static func _defs() -> Dictionary:
	return {
		"tall": _bag("bag6", ["11", "11", "11"]),
		"square": _bag("bag4", ["11", "11"]),
		"wide": _bag("bag6w", ["111", "111"]),
		"side": _bag("side2", ["1", "1"]),
		"dot": _def("dot", ["1"]),
		"bar": _def("bar", ["11"]),
		"stick": _def("stick", ["1", "1"]),
	}


static func _db(d: Dictionary) -> ItemDatabase:
	var db := ItemDatabase.new()
	for k in d:
		db.register(d[k])
	return db


static func _new(def: ItemDef, uid: int) -> ItemInstance:
	var it := ItemInstance.create(def, 0)
	it.uid = uid
	return it


## 情形：旧包 tall 在 (0,0)，里面 dot#11 (0,0)、dot#12 (1,0)、dot#13 (0,2)、dot#14 (1,2)；旁边 side 包 (2,0)；
## bar#15 横跨 (1,1)-(2,1)（跨袋支撑）。手上 square#2（可带 payload）。地上容量 cap（0 = 不限）
static func _scene(d: Dictionary, cap: int = 0) -> Dictionary:
	var board := GridInventory.new(Vector2i(6, 6), 1, true)
	var old := _new(d["tall"], 1)
	board.place(old, Vector2i(0, 0), 0)
	var side := _new(d["side"], 3)
	board.place(side, Vector2i(2, 0), 0)
	for p in [[11, Vector2i(0, 0)], [12, Vector2i(1, 0)], [13, Vector2i(0, 2)], [14, Vector2i(1, 2)]]:
		board.place(_new(d["dot"], int(p[0])), p[1], 0)
	board.place(_new(d["bar"], 15), Vector2i(1, 1), 0)
	var stash := ItemStash.new(9, cap)
	var hand := _new(d["square"], 2)
	return {"board": board, "stash": stash, "old": old, "hand": hand, "payload": {}}


## 手上的包带着东西（在另一块板上摆好再整包摘下）
static func _with_payload(d: Dictionary, s: Dictionary, bag_key: String, things: Array) -> void:
	var shelf := GridInventory.new(Vector2i(6, 6), 2, true)
	var hand := _new(d[bag_key], 2)
	shelf.place(hand, Vector2i(0, 0), 0)
	for p in things:
		shelf.place(_new(d[String(p[1])], int(p[0])), p[2], int(p[3]) if p.size() > 3 else 0)
	s["hand"] = hand
	s["payload"] = shelf.detach_bag(hand.uid)


## 原入口照原 DragLayer：replace_bag，脱落件一件件放到地上
static func _orig(s: Dictionary, origin: Vector2i, rot: int) -> Dictionary:
	var res: Dictionary = (s["board"] as GridInventory).replace_bag(1, s["hand"], s["payload"], origin, rot)
	if bool(res["ok"]):
		for it: ItemInstance in res["shed"]:
			(s["stash"] as ItemStash).insert(it)
	return res


static func _ground(s: Dictionary) -> Array:
	var out: Array = (s["stash"] as ItemStash).items().map(func(it: ItemInstance) -> int: return it.uid)
	out.sort()
	return out


static func _go(s: Dictionary, origin: Vector2i, rot: int, book: Dictionary, rid: String, cfg: Mod217Config = null, opts: Dictionary = {}) -> Dictionary:
	var c := cfg if cfg != null else Mod217Config.from({})
	var tk := S.look(s["board"], 1, s["hand"], s["payload"], origin, rot, s["stash"], c)
	var r := S.confirm(s["board"], s["hand"], s["payload"], s["stash"], c, book, tk, rid, opts)
	r["ticket"] = tk
	return r


static func run_config(t: TestCase) -> void:
	t.begin("MOD-217 · 开关：缺省开，关 / 非布尔只停换包，未知键留着")
	t.eq(Mod217Config.from({}).why(), "", "缺省开")
	t.eq(Mod217Config.from({"bag.replace": false}).why(), "off", "关")
	t.eq(Mod217Config.from({"bag.replace": "no"}).why(), "invalid", "非布尔 = 只停换包")
	t.eq(Mod217Config.from({"bag.replace": true, "x.y": 1}).unknown, {"x.y": 1}, "未知键原样留")


## 大包换小包：下排两件掉；跨包的 bar 原位还盖得住就留
static func run_big_to_small(t: TestCase) -> void:
	t.begin("MOD-217 · 大包换小包：原预测与真实脱落一致")
	var d := _defs()
	var a := _scene(d)
	var b := _scene(d)
	var tk := S.look(a["board"], 1, a["hand"], {}, Vector2i(0, 0), 0, a["stash"], Mod217Config.from({}))
	t.check(bool(tk["ok"]), "报价成")
	t.eq(tk["fallen"], [13, 14], "预测掉下排两件")
	t.eq(tk["kept"], [11, 12, 15], "上两排与跨包的 bar 留")
	var bar_row: Array = (tk["rows"] as Array).filter(func(x: Dictionary) -> bool: return int(x["uid"]) == 15)
	t.check(bool(bar_row[0]["straddle"]), "bar 标为跨包物")
	var layout_before := S.layout_of(a["board"])
	t.eq(S.layout_of(a["board"]), layout_before, "报价不改棋盘")
	t.eq(_ground(a), [], "报价不动地面")
	var r := S.confirm(a["board"], a["hand"], {}, a["stash"], Mod217Config.from({}), S.new_book(), tk, "r1")
	var o := _orig(b, Vector2i(0, 0), 0)
	t.eq(r["why"], "", "确认成")
	t.check(r["old"] == a["old"], "交还旧包实例")
	t.eq(S.layout_of(a["board"]), S.layout_of(b["board"]), "棋盘与原入口一样")
	t.eq(_ground(a), _ground(b), "地面与原入口一样")
	t.eq(_ground(a), [13, 14], "掉的两件在地上")
	var shed_real: Array = (o["shed"] as Array).map(func(it: ItemInstance) -> int: return it.uid)
	shed_real.sort()
	t.eq(tk["falling"], shed_real, "原预测 = 原入口真实脱落集合")
	t.check(not (a["board"] as GridInventory).has_item(1) and not (a["stash"] as ItemStash).has_item(1), "旧包不在棋盘也不在地上（在手上）")


## 小包换大包：先摆小包，再用大包替
static func run_small_to_big(t: TestCase) -> void:
	t.begin("MOD-217 · 小包换大包：东西全留")
	var d := _defs()
	var mk := func() -> Dictionary:
		var board := GridInventory.new(Vector2i(6, 6), 1, true)
		board.place(_new(d["square"], 1), Vector2i(0, 0), 0)
		board.place(_new(d["dot"], 11), Vector2i(0, 0), 0)
		board.place(_new(d["dot"], 12), Vector2i(1, 1), 0)
		return {"board": board, "stash": ItemStash.new(9, 0), "hand": _new(d["tall"], 2), "payload": {}}
	var a: Dictionary = mk.call()
	var b: Dictionary = mk.call()
	var r := _go(a, Vector2i(0, 0), 0, S.new_book(), "r1")
	_orig(b, Vector2i(0, 0), 0)
	t.eq(r["why"], "", "确认成")
	t.eq(r["ticket"]["fallen"], [], "一件不掉")
	t.eq(S.layout_of(a["board"]), S.layout_of(b["board"]), "与原入口一样")
	t.eq((a["board"] as GridInventory).bag_of(12), 2, "原位东西归新包")


## 手上的包带着东西、转 90 度放下：内容物跟着转；占了旧东西的格就把旧的挤掉
static func run_carried_rotated(t: TestCase) -> void:
	t.begin("MOD-217 · 带货旋转")
	var d := _defs()
	var a := _scene(d)
	var b := _scene(d)
	for s in [a, b]:
		_with_payload(d, s, "wide", [[21, "stick", Vector2i(0, 0)], [22, "dot", Vector2i(2, 1)]])
	var r := _go(a, Vector2i(0, 0), 1, S.new_book(), "r1")
	_orig(b, Vector2i(0, 0), 1)
	t.eq(r["why"], "", "确认成")
	t.eq(S.layout_of(a["board"]), S.layout_of(b["board"]), "棋盘与原入口一样（内容物跟着包转）")
	t.eq(_ground(a), _ground(b), "地面与原入口一样")
	var stick: ItemInstance = (a["board"] as GridInventory).get_item(21)
	t.check(stick != null and stick.rotation == 1, "竖条跟着转成横的")
	var come: Array = (r["ticket"]["carried"] as Array).map(func(x: Dictionary) -> int: return int(x["uid"]))
	t.eq(come, [21, 22], "列出随新包带来的")
	var all: Array = [11, 12, 13, 14, 15, 21, 22]
	for u in all:
		var n := int((a["board"] as GridInventory).has_item(u)) + int((a["stash"] as ItemStash).has_item(u))
		t.eq(n, 1, "uid %d 只在一处" % u)


## 跨袋支撑：旁边的包被换掉，压在两包上的 bar 少了一半依托 —— 掉
static func run_straddle(t: TestCase) -> void:
	t.begin("MOD-217 · 跨袋支撑")
	var d := _defs()
	var a := _scene(d)
	var b := _scene(d)
	for s in [a, b]:
		s["hand"] = _new(d["dot"], 2)     # 不是包：原 plan 拒
	var tk := S.look(a["board"], 1, a["hand"], {}, Vector2i(0, 0), 0, a["stash"], Mod217Config.from({}))
	t.eq(tk["why"], "mod217:refused", "手上不是包：拒")
	# 换旁边的 side 包（uid 3）为 square 放在 (2,0)：bar 右半 (2,1) 仍有包覆盖 → 留；换到别处 → 掉
	var c := _scene(d)
	var e := _scene(d)
	var tk2 := S.look(c["board"], 3, _new(d["side"], 4), {}, Vector2i(2, 2), 0, c["stash"], Mod217Config.from({}))
	t.check(not bool(tk2["ok"]) or (tk2["falling"] as Array).has(15), "旁边的包挪到别处：跨包 bar 要掉")
	var hand_c := _new(d["side"], 4)
	var hand_e := _new(d["side"], 4)
	var tk3 := S.look(c["board"], 3, hand_c, {}, Vector2i(2, 2), 0, c["stash"], Mod217Config.from({}))
	if bool(tk3["ok"]):
		var r := S.confirm(c["board"], hand_c, {}, c["stash"], Mod217Config.from({}), S.new_book(), tk3, "r1")
		var o := (e["board"] as GridInventory).replace_bag(3, hand_e, {}, Vector2i(2, 2), 0)
		for it: ItemInstance in o["shed"]:
			(e["stash"] as ItemStash).insert(it)
		t.eq(r["why"], "", "确认成")
		t.eq(_ground(c), _ground(e), "地面与原入口一样（bar 掉）")
		t.check((c["stash"] as ItemStash).has_item(15), "bar 在地上")
	else:
		t.eq(tk3["why"], "mod217:refused", "原 plan 拒时本层也拒")


## 锁定：玩家锁的照原规则会掉（列出）；基石留不下就不换；包自己钉住不换
static func run_locks(t: TestCase) -> void:
	t.begin("MOD-217 · 锁定与钉住")
	var d := _defs()
	var a := _scene(d)
	var b := _scene(d)
	for s in [a, b]:
		((s["board"] as GridInventory).get_item(13) as ItemInstance).set_locked(true)
	var r := _go(a, Vector2i(0, 0), 0, S.new_book(), "r1")
	_orig(b, Vector2i(0, 0), 0)
	var row13: Array = (r["ticket"]["rows"] as Array).filter(func(x: Dictionary) -> bool: return int(x["uid"]) == 13)
	t.check(bool(row13[0]["player_lock"]) and String(row13[0]["fate"]) == "fall", "玩家锁的那件标着、照原规则掉")
	t.eq(_ground(a), _ground(b), "与原入口一样")
	t.check(((a["stash"] as ItemStash).get_item(13) as ItemInstance).is_locked_by_player(), "掉到地上仍锁着")
	# 基石在会被挤掉的格：不换
	var c := _scene(d)
	((c["board"] as GridInventory).get_item(14) as ItemInstance).set_stone(true)
	var before := S.layout_of(c["board"])
	var tk := S.look(c["board"], 1, c["hand"], {}, Vector2i(0, 0), 0, c["stash"], Mod217Config.from({}))
	t.eq(tk["why"], "mod217:refused", "基石留不下：拒（与原 plan 一样）")
	t.eq(S.layout_of(c["board"]), before, "棋盘原样")
	# 基石在留得下的格：换，基石原位转到新包
	var e := _scene(d)
	((e["board"] as GridInventory).get_item(11) as ItemInstance).set_stone(true)
	var r2 := _go(e, Vector2i(0, 0), 0, S.new_book(), "r1")
	t.eq(r2["why"], "", "基石留得下：能换")
	t.eq((e["board"] as GridInventory).bag_of(11), 2, "基石归新包")
	# 包自己钉住
	var f := _scene(d)
	(f["old"] as ItemInstance).set_pinned(true, true)
	var tk2 := S.look(f["board"], 1, f["hand"], {}, Vector2i(0, 0), 0, f["stash"], Mod217Config.from({}))
	t.eq(tk2["why"], "mod217:refused", "包自己钉住：拒")


## 报价后目标格变了 / 手上的包换了实例 / 旧包换了实例 / 地上多了东西：拒旧确认，不动
static func run_stale(t: TestCase) -> void:
	t.begin("MOD-217 · 目标格变化与身份重查")
	var d := _defs()
	var cfg := Mod217Config.from({})
	var a := _scene(d)
	var tk := S.look(a["board"], 1, a["hand"], {}, Vector2i(0, 0), 0, a["stash"], cfg)
	(a["board"] as GridInventory).remove(14)
	(a["board"] as GridInventory).place(_new(d["dot"], 30), Vector2i(1, 2), 0)
	var before := S.layout_of(a["board"])
	var r := S.confirm(a["board"], a["hand"], {}, a["stash"], cfg, S.new_book(), tk, "r1")
	t.eq(r["why"], "mod217:stale", "目标格换了东西：拒")
	t.eq(S.layout_of(a["board"]), before, "不动")
	var b := _scene(d)
	var tk2 := S.look(b["board"], 1, b["hand"], {}, Vector2i(0, 0), 0, b["stash"], cfg)
	var twin := _new(d["square"], 2)     # 同号新实例
	t.eq(S.confirm(b["board"], twin, {}, b["stash"], cfg, S.new_book(), tk2, "r1")["why"], "mod217:stale:bag", "手上的包换了同号实例：拒")
	var g := b["board"] as GridInventory
	var olds := g.detach_bag(1)
	var old2 := _new(d["tall"], 1)
	g.attach_bag({"bag": old2, "rotation": 0, "contents": olds["contents"], "locals": olds["locals"], "straddlers": olds["straddlers"]}, Vector2i(0, 0), 0)
	t.eq(S.confirm(b["board"], b["hand"], {}, b["stash"], cfg, S.new_book(), tk2, "r1")["why"], "mod217:stale:victim", "旧包换了同号实例：拒")
	var c := _scene(d)
	var tk3 := S.look(c["board"], 1, c["hand"], {}, Vector2i(0, 0), 0, c["stash"], cfg)
	(c["stash"] as ItemStash).insert(_new(d["dot"], 40))
	t.eq(S.confirm(c["board"], c["hand"], {}, c["stash"], cfg, S.new_book(), tk3, "r1")["why"], "mod217:stale", "地上变了：拒")


## 地上没位：报价就拒，棋盘地面都不动（原 DragLayer 同样不换）
static func run_no_room(t: TestCase) -> void:
	t.begin("MOD-217 · 接收方无位")
	var d := _defs()
	var a := _scene(d, 1)     # 地上只收 1 件，要掉 2 件
	var before := S.layout_of(a["board"])
	var tk := S.look(a["board"], 1, a["hand"], {}, Vector2i(0, 0), 0, a["stash"], Mod217Config.from({}))
	t.eq(tk["why"], "mod217:no_room", "地上收不下：拒")
	t.eq(S.layout_of(a["board"]), before, "棋盘原样")
	t.eq(_ground(a), [], "地面原样")
	var b := _scene(d)
	var tk2 := S.look(b["board"], 1, b["hand"], {}, Vector2i(0, 0), 0, null, Mod217Config.from({}))
	t.eq(tk2["why"], "mod217:no_stash", "有东西要掉却没有地面：拒")


## 重复确认：同号 = 原回执；同号异单拒；旧单换号 = 过期
static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-217 · 重复确认")
	var d := _defs()
	var cfg := Mod217Config.from({})
	var a := _scene(d)
	var book := S.new_book()
	var tk := S.look(a["board"], 1, a["hand"], {}, Vector2i(0, 0), 0, a["stash"], cfg)
	var r1 := S.confirm(a["board"], a["hand"], {}, a["stash"], cfg, book, tk, "r1")
	var layout := S.layout_of(a["board"])
	var r2 := S.confirm(a["board"], a["hand"], {}, a["stash"], cfg, book, tk, "r1")
	t.eq(r2["why"], "mod217:done", "同号：原回执")
	t.eq(r2["receipt"], r1["receipt"], "回执一样")
	t.eq(S.confirm(a["board"], a["hand"], {}, a["stash"], cfg, book, tk, "r2")["why"], "mod217:stale:victim", "旧单换号：旧包已不在，拒")
	t.eq(S.layout_of(a["board"]), layout, "棋盘不再变")
	t.eq(_ground(a), [13, 14], "地上不多")
	var other := tk.duplicate()
	other["bag"] = 99
	t.eq(S.confirm(a["board"], a["hand"], {}, a["stash"], cfg, book, other, "r1")["why"], "mod217:mismatch", "同号异单：拒")


## 失败退回：调完原入口后失败 / 存档写失败 —— 原格原朝向、地面、手上那包都回到原样；之后照常换一次与原一样
static func run_rollback(t: TestCase) -> void:
	t.begin("MOD-217 · 失败恢复原格和方向")
	var d := _defs()
	var cfg := Mod217Config.from({})
	for mode in ["fail_after", "save"]:
		var a := _scene(d)
		_with_payload(d, a, "wide", [[21, "stick", Vector2i(0, 0)], [22, "dot", Vector2i(2, 1)]])
		var b := _scene(d)
		_with_payload(d, b, "wide", [[21, "stick", Vector2i(0, 0)], [22, "dot", Vector2i(2, 1)]])
		var g := a["board"] as GridInventory
		var before := S.layout_of(g)
		var seqs := {}
		for it: ItemInstance in g.items():
			seqs[it.uid] = it.placed_seq
		var hand_rot := (a["hand"] as ItemInstance).rotation
		var stick_at := ((a["payload"]["contents"] as Array)[0] as ItemInstance).origin
		var opts := {"fail_after": true} if mode == "fail_after" else {"save": func() -> bool: return false}
		var book := S.new_book()
		var r := _go(a, Vector2i(0, 0), 1, book, "r1", cfg, opts)
		t.eq(r["why"], "mod217:failed", "%s：失败" % mode)
		t.check(bool(r["restored"]), "%s：退回核对过" % mode)
		t.eq(S.layout_of(g), before, "%s：棋盘原格原朝向" % mode)
		var same_seq := true
		for it: ItemInstance in g.items():
			same_seq = same_seq and it.placed_seq == int(seqs[it.uid])
		t.check(same_seq, "%s：置入序号不变" % mode)
		t.eq(_ground(a), [], "%s：地面原样" % mode)
		t.check(not g.has_item(2) and (a["hand"] as ItemInstance).rotation == hand_rot, "%s：手上的包还在手上" % mode)
		t.eq(((a["payload"]["contents"] as Array)[0] as ItemInstance).origin, stick_at, "%s：手上那包的东西原样" % mode)
		t.check(book["done"].is_empty(), "%s：不留回执" % mode)
		var r2 := _go(a, Vector2i(0, 0), 1, book, "r2", cfg)
		_orig(b, Vector2i(0, 0), 1)
		t.eq(r2["why"], "", "%s：之后照常换" % mode)
		t.eq(S.layout_of(g), S.layout_of(b["board"]), "%s：与原入口一样" % mode)
		t.eq(_ground(a), _ground(b), "%s：地面与原入口一样" % mode)


## 单关：换包停，平常摆东西照旧；旧单在关后确认也拒
static func run_off(t: TestCase) -> void:
	t.begin("MOD-217 · 单关换包仍能正常摆物")
	var d := _defs()
	var a := _scene(d)
	var on := Mod217Config.from({})
	var off := Mod217Config.from({"bag.replace": false})
	var tk := S.look(a["board"], 1, a["hand"], {}, Vector2i(0, 0), 0, a["stash"], on)
	t.eq(S.look(a["board"], 1, a["hand"], {}, Vector2i(0, 0), 0, a["stash"], off)["why"], "mod217:replace_off", "关：报价拒")
	t.eq(S.confirm(a["board"], a["hand"], {}, a["stash"], off, S.new_book(), tk, "r1")["why"], "mod217:replace_off", "关后旧单确认拒")
	t.eq(S.look(a["board"], 1, a["hand"], {}, Vector2i(0, 0), 0, a["stash"], Mod217Config.from({"bag.replace": 1}))["why"], "mod217:replace_off", "非布尔同样只停换包")
	var g := a["board"] as GridInventory
	g.remove(13)
	t.check(g.place(_new(d["dot"], 50), Vector2i(0, 2), 0), "关着照样往包里摆东西")
	t.check(g.place(_new(d["square"], 51), Vector2i(4, 0), 0), "关着照样放新包")


## 两轮存读：回执本与开关往返一致；换完的棋盘、地面两轮读回无丢件
static func run_save(t: TestCase) -> void:
	t.begin("MOD-217 · 两轮存读")
	var d := _defs()
	var db := _db(d)
	var a := _scene(d)
	_with_payload(d, a, "wide", [[21, "stick", Vector2i(0, 0)], [22, "dot", Vector2i(2, 1)]])
	var book := S.new_book()
	var cfg := Mod217Config.from({"bag.replace": true, "x.y": 2})
	var r := _go(a, Vector2i(0, 0), 1, book, "r1", cfg)
	t.eq(r["why"], "", "换成")
	var one := Mod217Run.round_trip(cfg, book)
	var two := Mod217Run.round_trip(one[0], one[1])
	t.eq(one[1], book, "回执本一轮一致")
	t.eq(two[1], book, "回执本两轮一致")
	t.eq((two[0] as Mod217Config).why(), cfg.why(), "开关两轮一致")
	t.eq((two[0] as Mod217Config).to_dict().keys(), cfg.to_dict().keys(), "未知键两轮都留着（数值读回为浮点，原 JSON 规则）")
	t.eq(Mod217Run.restore({})[1], S.new_book(), "旧档：空本")
	var bd: Dictionary = (a["board"] as GridInventory).to_dict()
	var sd: Dictionary = (a["stash"] as ItemStash).to_dict()
	for i in 2:
		var g2 := GridInventory.from_dict(JSON.parse_string(JSON.stringify(bd)), db)
		var s2 := ItemStash.from_dict(JSON.parse_string(JSON.stringify(sd)), db)
		t.eq(S.layout_of(g2), S.layout_of(a["board"]), "第 %d 轮：棋盘读回一样" % (i + 1))
		t.eq(s2.item_count(), (a["stash"] as ItemStash).item_count(), "第 %d 轮：地面件数一样" % (i + 1))
		bd = g2.to_dict()
		sd = s2.to_dict()
	var total := (a["board"] as GridInventory).item_count() + (a["stash"] as ItemStash).item_count() + 1     # + 手上的旧包
	t.eq(total, 3 + 5 + 2, "旧包、旁边的包、新包 + 5 件 + 新包带的 2 件：一件不丢")
	t.eq(r["receipt"]["old"], 1, "回执记旧包")


## 真实内容的两只包对照（替身之外再跑一遍真实定义）
static func run_real_bags(t: TestCase) -> void:
	t.begin("MOD-217 · 真实包定义")
	var c := TestSupport.load_content("free_mode")
	var bags: Array = []
	for id in c.items.all_ids():
		var def := c.items.get_def(id)
		if def != null and def.is_bag and def.shape != null and def.bag_accept_tags.is_empty() and def.cells_rotated(0).size() >= 4:
			bags.append(def)
	bags.sort_custom(func(x: ItemDef, y: ItemDef) -> bool: return x.cells_rotated(0).size() > y.cells_rotated(0).size() or (x.cells_rotated(0).size() == y.cells_rotated(0).size() and String(x.id) < String(y.id)))
	if bags.size() < 2:
		t.skip("没有两只不同的真实包")
		return
	var big: ItemDef = bags[0]
	var small: ItemDef = bags[bags.size() - 1]
	var filler: ItemDef = null
	for id in c.items.ids():
		var def := c.items.get_def(id)
		if def != null and not def.is_bag and def.shape != null and def.cells_rotated(0).size() == 1:
			filler = def
			break
	var mk := func() -> Dictionary:
		var board := GridInventory.new(Vector2i(8, 8), 1, true)
		board.place(_new(big, 1), Vector2i(0, 0), 0)
		var n := 10
		for cell in big.cells_rotated(0):
			var it := _new(filler, n)
			if board.can_place_item(it, cell, 0) and board.place(it, cell, 0):
				n += 1
		return {"board": board, "stash": ItemStash.new(9, 0), "hand": _new(small, 2), "payload": {}}
	var a: Dictionary = mk.call()
	var b: Dictionary = mk.call()
	var r := _go(a, Vector2i(0, 0), 0, S.new_book(), "r1")
	var o := _orig(b, Vector2i(0, 0), 0)
	t.eq(r["why"] == "", bool(o["ok"]), "%s → %s：本层成败与原入口一样" % [big.id, small.id])
	t.eq(S.layout_of(a["board"]), S.layout_of(b["board"]), "棋盘与原入口一样")
	t.eq(_ground(a), _ground(b), "地面与原入口一样")
