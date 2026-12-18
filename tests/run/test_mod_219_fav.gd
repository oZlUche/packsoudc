## MOD-219 收藏切档与批量出售保护（[Mod219Config] [Mod219Fav] [Mod219Run]），真实 MetaState / ItemFavorites / 原 sell_selected：
## 两档同名异件隔离、无来源、来源释放、切档后重报、读档、只读与写失败；副本出售与真卖对照跳过数、钱与物品集合；
## 同类多件、单件锁与收藏互不覆盖；读查询不发 changed、不重画、不写。
extends RefCounted

const F := preload("res://core/run/mod_219/mod219_fav.gd")

static var _db_cache: ItemDatabase = null


static func _db() -> ItemDatabase:
	if _db_cache == null:
		_db_cache = ItemDatabase.new()
		_db_cache.load_dir()
	return _db_cache


## 显示名相同、定义不同的一对（找不到就退回长剑 / 木板）
static func twins() -> Array:
	var db := _db()
	var by := {}
	for id in db.all_ids():
		var d := db.get_def(id)
		if d == null or not MetaState.keeps(d) or d.shape == null:
			continue
		var n := String(d.display_name)
		if by.has(n) and by[n] != String(d.id):
			return [StringName(by[n]), d.id, true]
		by[n] = String(d.id)
	return [&"longsword", &"hardwood_plank", false]


static func meta() -> MetaState:
	return MetaState.new(GameFlow.load_meta_rules())


static func add(m: MetaState, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(_db().get_def(id), 0)
	it.uid = m.allocate_uid()
	m.warehouse.try_add(it, true)
	return it


static func run_config(t: TestCase) -> void:
	t.begin("MOD-219 · 开关：两项缺省开，非布尔只停那一项，未知键留着")
	var c := Mod219Config.from({})
	t.eq([c.why(Mod219Config.BADGE), c.why(Mod219Config.EDIT)], ["", ""], "缺省开")
	var d := Mod219Config.from({"favorites.badge": false, "favorites.edit": "x", "a.b": 1})
	t.eq([d.why(Mod219Config.BADGE), d.why(Mod219Config.EDIT)], ["off", "invalid"], "关 / 非布尔")
	t.eq(d.unknown, {"a.b": 1}, "未知键原样留")


static func run_read_only(t: TestCase) -> void:
	t.begin("MOD-219 · 读查询不发 changed、不重画、不写")
	var m := meta()
	add(m, &"longsword")
	m.toggle_favorite(&"longsword")
	ItemFavorites.attach(m)
	var box := {"changed": 0, "saved": 0}
	m.changed.connect(func() -> void: box["changed"] = int(box["changed"]) + 1)
	var cfg := Mod219Config.from({})
	for i in 3:
		F.has(&"longsword")
		F.badge(&"longsword", cfg)
		F.look(&"longsword", cfg, 1)
		F.sell_look(m, [1], 0.5, _db())
	t.eq(int(box["changed"]), 0, "不发 changed（原 toggle 必发，也就没经过切换与重画）")
	t.check(m.is_favorite(&"longsword") and m.warehouse.item_count() == 1, "收藏与仓库原样（副本出售不碰本档）")
	ItemFavorites.attach(null)


static func run_two_slots(t: TestCase) -> void:
	t.begin("MOD-219 · 两档同名异件隔离；切档后旧单拒、不写进新档")
	var tw := twins()
	var a := meta()
	var b := meta()
	var cfg := Mod219Config.from({})
	var book := F.new_book()
	ItemFavorites.attach(a)
	var tk := F.look(tw[0], cfg, 1)
	t.eq(F.toggle(tk, cfg, book, "r1", {"slot": 1})["why"], "", "档 1 收藏 %s" % tw[0])
	t.check(a.is_favorite(tw[0]) and not a.is_favorite(tw[1]), "同名不同定义 %s 不跟着收藏（%s）" % [tw[1], "显示名相同" if bool(tw[2]) else "没找到同名对"])
	var old := F.look(tw[1], cfg, 1)     # 在档 1 出的单
	ItemFavorites.attach(b)     # 换到档 2
	t.check(not F.has(tw[0]), "档 2 没有档 1 的收藏")
	var r := F.toggle(old, cfg, book, "r2", {"slot": 2})
	t.eq(r["why"], "mod219:stale:slot", "切档后旧单：拒")
	t.check(not b.is_favorite(tw[1]) and not a.is_favorite(tw[1]), "两档都没被写")
	var fresh := F.look(tw[1], cfg, 2)
	t.eq(F.toggle(fresh, cfg, book, "r3", {"slot": 2})["why"], "", "切档后重报：照常")
	t.check(b.is_favorite(tw[1]) and not a.is_favorite(tw[1]), "只写进档 2")
	# 同一档位、局外换了一份（读档）：旧单也拒
	var tk2 := F.look(tw[0], cfg, 2)
	var b2 := MetaState.from_dict(b.to_dict(), _db())
	ItemFavorites.attach(b2)
	t.eq(F.toggle(tk2, cfg, book, "r4", {"slot": 2})["why"], "mod219:stale:slot", "读档换了局外对象：旧单拒")
	t.check(b2.is_favorite(tw[1]), "读档后收藏还在")
	ItemFavorites.attach(null)


static func run_no_source(t: TestCase) -> void:
	t.begin("MOD-219 · 无来源与来源释放")
	var cfg := Mod219Config.from({})
	ItemFavorites.attach(null)
	t.eq(F.look(&"longsword", cfg, 1)["why"], "mod219:no_source", "没挂：拒")
	t.check(not F.has(&"longsword") and not F.badge(&"longsword", cfg), "没挂：谁都不是收藏、不画")
	var box := {"m": meta()}
	ItemFavorites.attach(box["m"])
	var tk := F.look(&"longsword", cfg, 1)
	t.check(bool(tk["ok"]), "挂上：能出单")
	box.erase("m")     # 局外释放（换档后旧对象没人持有）
	t.check(ItemFavorites.source() == null, "来源已释放")
	t.eq(F.toggle(tk, cfg, F.new_book(), "r1", {"slot": 1})["why"], "mod219:no_source", "来源释放后旧单：拒")
	ItemFavorites.attach(null)


static func run_readonly_and_write(t: TestCase) -> void:
	t.begin("MOD-219 · 只读与写失败")
	var m := meta()
	ItemFavorites.attach(m)
	var cfg := Mod219Config.from({})
	t.eq(F.look(&"longsword", cfg, 1, false)["why"], "mod219:readonly", "只读档：报价拒")
	var tk := F.look(&"longsword", cfg, 1)
	t.eq(F.toggle(tk, cfg, F.new_book(), "r1", {"slot": 1, "writable": false})["why"], "mod219:readonly", "确认时只读：拒")
	t.check(not m.is_favorite(&"longsword"), "没切")
	var box := {"changed": 0}
	m.changed.connect(func() -> void: box["changed"] = int(box["changed"]) + 1)
	var book := F.new_book()
	var r := F.toggle(tk, cfg, book, "r2", {"slot": 1, "save": func() -> bool: return false})
	t.eq(r["why"], "mod219:write_failed", "存档写失败")
	t.check(not m.is_favorite(&"longsword"), "切回原样")
	t.check(book["done"].is_empty(), "不留回执")
	t.eq(int(box["changed"]), 2, "原入口切了两下（切过去、切回来），局外各发一次 changed")
	var r2 := F.toggle(tk, cfg, book, "r3", {"slot": 1, "save": func() -> bool: return true})
	t.eq(r2["why"], "", "之后照常")
	t.check(m.is_favorite(&"longsword"), "收藏着")
	ItemFavorites.attach(null)


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-219 · 只停角标不影响保护；停编辑不抹已有收藏")
	var m := meta()
	var s1 := add(m, &"longsword")
	var p := add(m, &"hardwood_plank")
	m.toggle_favorite(&"longsword")
	ItemFavorites.attach(m)
	var badge_off := Mod219Config.from({"favorites.badge": false})
	t.check(not F.badge(&"longsword", badge_off) and F.has(&"longsword"), "角标关：不画，但还是收藏")
	t.check(F.badge(&"longsword", Mod219Config.from({"favorites.badge": 3})) == false, "角标非布尔：同样只停角标")
	var got := m.sell_selected([s1.uid, p.uid])
	t.eq([int(got["count"]), int(got["favorite"])], [1, 1], "角标关着，一键出售照样跳过收藏")
	var edit_off := Mod219Config.from({"favorites.edit": false})
	t.eq(F.look(&"longsword", edit_off, 1)["why"], "mod219:edit_off", "编辑关：拒切")
	var tk := F.look(&"longsword", Mod219Config.from({}), 1)
	t.eq(F.toggle(tk, edit_off, F.new_book(), "r1", {"slot": 1})["why"], "mod219:edit_off", "编辑关后旧单：拒")
	t.check(m.is_favorite(&"longsword"), "已有收藏不抹")
	ItemFavorites.attach(null)


static func run_sell(t: TestCase) -> void:
	t.begin("MOD-219 · 副本出售与真实 sell_selected 对照：跳过数、钱与物品集合；同类多件与单件锁")
	var mk := func() -> MetaState:
		var w := meta()
		for i in 3:
			add(w, &"longsword")
		add(w, &"hardwood_plank")
		add(w, &"hardwood_plank")
		add(w, &"hardwood_plank")
		w.toggle_favorite(&"longsword")
		(w.warehouse.get_item(1) as ItemInstance).set_locked(true)     # 收藏着的同类里锁一件
		return w
	var a: MetaState = mk.call()
	var b: MetaState = mk.call()
	var uids: Array = [1, 2, 3, 4, 5, 6]
	var seen := F.sell_look(a, uids, 0.5, _db())
	var real := b.sell_selected(uids, 0.5)
	for k in ["count", "funds", "locked", "favorite"]:
		t.eq(int(seen[k]), int(real[k]), "副本 %s = 原入口" % k)
	t.eq(int(seen["funds_after"]), b.funds, "副本卖完的钱 = 原入口")
	var left: Array = b.warehouse.items().map(func(it: ItemInstance) -> int: return it.uid)
	left.sort()
	var kept: Array = (seen["kept"] as Array).duplicate()
	kept.sort()
	t.eq(kept, left, "副本留下的物品集合 = 原入口")
	t.eq(int(real["locked"]), 1, "锁着又收藏着的那件按「锁着」记一次（原规则：先看锁）")
	t.eq([int(real["favorite"]), int(real["count"])], [2, 3], "收藏的另两把长剑跳过，三块木板卖掉")
	t.check(a.warehouse.item_count() == 6, "看一眼不动本档")
	var done := F.sell(a, uids, 0.5, seen)
	t.check(not bool(done["check"]), "真卖与预览对得上")
	t.eq(a.funds, b.funds, "钱与原入口一样")
	# 锁与收藏互不覆盖
	var m := meta()
	var x := add(m, &"longsword")
	x.set_locked(true)
	ItemFavorites.attach(m)
	var cfg := Mod219Config.from({})
	F.toggle(F.look(&"longsword", cfg, 1), cfg, F.new_book(), "r1", {"slot": 1})
	F.toggle(F.look(&"longsword", cfg, 1), cfg, F.new_book(), "r2", {"slot": 1})
	t.check(x.is_locked_by_player(), "收藏切两下：锁不动")
	m.toggle_favorite(&"longsword")
	x.set_locked(false)
	t.check(m.is_favorite(&"longsword"), "解锁：收藏不动")
	ItemFavorites.attach(null)


static func run_repeat_and_save(t: TestCase) -> void:
	t.begin("MOD-219 · 重复确认、读档与回执本两轮存读")
	var m := meta()
	ItemFavorites.attach(m)
	var cfg := Mod219Config.from({"favorites.badge": true, "x.y": 1})
	var book := F.new_book()
	var tk := F.look(&"longsword", cfg, 3)
	var r1 := F.toggle(tk, cfg, book, "r1", {"slot": 3})
	var r2 := F.toggle(tk, cfg, book, "r1", {"slot": 3})
	t.eq(r2["why"], "mod219:done", "同号：原回执")
	t.eq(r2["receipt"], r1["receipt"], "回执一样")
	t.check(m.is_favorite(&"longsword"), "没被翻回")
	t.eq(F.toggle(tk, cfg, book, "r2", {"slot": 3})["why"], "mod219:stale", "旧单换号：状态变了，拒")
	var other := tk.duplicate()
	other["def"] = "hardwood_plank"
	t.eq(F.toggle(other, cfg, book, "r1", {"slot": 3})["why"], "mod219:mismatch", "同号异单：拒")
	var d := m.to_dict()
	for i in 2:
		var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(d)), _db())
		t.eq(back.favorites, m.favorites, "第 %d 轮读档：收藏一样" % (i + 1))
		d = back.to_dict()
	var one := Mod219Run.round_trip(cfg, book)
	var two := Mod219Run.round_trip(one[0], one[1])
	t.eq(two[1], book, "回执本两轮一致")
	t.eq((two[0] as Mod219Config).to_dict().keys(), cfg.to_dict().keys(), "开关两轮一致（未知键留着）")
	t.eq(Mod219Run.restore({})[1], F.new_book(), "旧档：空本")
	ItemFavorites.attach(null)
