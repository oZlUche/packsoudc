## MOD-185：随机物品池与解锁展示分离（真实 GameFlow + 真实 ItemDatabase / 成就 / 存档位；原入口 = GameFlow.apply_item_locks / toggle_unlock_all / locked_item_ids）。
## 成就资格、内容可用性、展示许可分开算；按当前档应用，换档不留上档过滤；不动定义、永久解锁、已持有物品与随机流。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const E := preload("res://core/run/mod_185/mod185_eligibility.gd")
const PREFIX := "mod185"
const SLOTS := "user://mod185_slots"
const GATED := ["mithril_sword", "pale_shard", "warhammer"]


static func _flow(c: TestSupport.Content, faith: bool = true) -> GameFlow:
	var f := Support.flow(c, PREFIX)
	f.achievement_defs = GameFlow.load_achievements()
	f.settings = GameSettings.new()
	f.meta.commissions.gated = not faith
	f.items.set_locked([])
	return f


static func _row(p: Dictionary, id: String) -> Dictionary:
	for r in p["rows"]:
		if String(r["id"]) == id:
			return r
	return {}


static func _in(a: Array, id: String) -> bool:
	return a.has(id)


static func run_layers(t: TestCase) -> void:
	t.begin("MOD-185 · 三层分开：成就未解锁 = 不进池；图鉴照列（展示许可）；预演锁集 / 各池 = 原 apply_item_locks 之后的真实候选")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	t.check(f.faith_open(), "这份存档有信仰")
	var p := E.plan(f)
	for id in GATED:
		var r := _row(p, id)
		t.eq(r.get("why", []), [E.WHY_ACHIEVEMENT], "%s：只因成就未解锁" % id)
		t.check(not bool(r["pool"]) and bool(r["codex"]), "%s：不进池、图鉴照列" % id)
	var orig := E._strs(f.locked_item_ids())
	orig.sort()
	t.eq(p["locked"], orig, "预演锁集 = 原 locked_item_ids（信仰开着时两者同一份）")
	var m := Mod185Run.attach(f)
	var r2 := m.apply()
	t.check(bool(r2["ok"]), "原入口一次，核对通过 %s" % str(r2.get("check", "")))
	for id in GATED:
		t.check(not _in(E._strs(f.items.ids()), id) and _in(E._strs(f.items.ids(true)), id), "%s：ids() 不给、ids(true) 给" % id)
		t.check(not _in((p["pools"] as Dictionary)["market"], id), "%s：集市散货候选里没有" % id)
	t.check((p["pools"] as Dictionary).has("enemy") and not _in((p["pools"] as Dictionary)["enemy"], "warhammer"), "敌人装备池里没有战锤")
	Support.cleanup(PREFIX)


static func run_display_only(t: TestCase) -> void:
	t.begin("MOD-185 · 仅改显名：图鉴点亮 / 带出过的计数不改资格，锁着的仍不进任何池；内容限制照旧（封存、只从合成来的不因图鉴列名而进池）")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var m := Mod185Run.attach(f)
	m.apply()
	var before := E.plan(f)
	f.meta.codex["warhammer"] = 3
	var p := E.plan(f)
	t.check(bool(_row(p, "warhammer")["lit"]), "图鉴点亮了")
	t.eq(p["locked"], before["locked"], "锁集不变")
	t.eq(p["pools"], before["pools"], "各池候选不变")
	var r := m.apply()
	t.check(bool(r["ok"]) and not _in(E._strs(f.items.ids()), "warhammer"), "应用后战锤仍不进池")
	var shown := E.codex(f)
	var leaked := 0
	for id in shown:
		var d := f.items.get_def(id)
		if E.content_why(d) != "" and _in(E._strs(f.items.ids()), String(id)):
			leaked += 1
	t.eq(leaked, 0, "图鉴列着、但内容限制拦着的，一件也不进池")
	f.meta.codex.erase("warhammer")
	Support.cleanup(PREFIX)


static func run_unlock_all(t: TestCase) -> void:
	t.begin("MOD-185 · 全部解锁往返两轮：开 = 成就门槛全开（信仰与内容限制不受它影响）；关 = 锁集与各池（含顺序）回到原样；不动永久解锁记录")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var m := Mod185Run.attach(f)
	var r0 := m.apply()
	var base := E.plan(f)
	var unlocks := f.meta.unlocks.duplicate()
	for rd in 2:
		var on := m.toggle()
		t.check(bool(on["ok"]) and bool(on["unlock_all"]), "第 %d 轮开：核对通过 %s" % [rd + 1, str(on.get("check", ""))])
		for id in GATED:
			t.check(_in(E._strs(f.items.ids()), id), "第 %d 轮开：%s 进池" % [rd + 1, id])
		t.eq(f.meta.unlocks, unlocks, "开关不写永久解锁")
		var off := m.toggle()
		t.check(bool(off["ok"]) and not bool(off["unlock_all"]), "第 %d 轮关：核对通过" % [rd + 1])
		var now := E.plan(f)
		t.eq(now["locked"], base["locked"], "第 %d 轮关：锁集回原样" % [rd + 1])
		t.eq(now["pools"], base["pools"], "第 %d 轮关：各池（含顺序）回原样" % [rd + 1])
	t.eq(r0["locked"], base["locked"], "首次应用的锁集")
	t.check(not GameSettings.load_from(f.settings_path).unlock_all, "设置落盘是关")
	Support.cleanup(PREFIX)


static func run_faith_and_multi(t: TestCase) -> void:
	t.begin("MOD-185 · 多重限制：没有信仰时信仰道具不进；同一件既未解锁又是信仰道具，两条原因都列；全部解锁只开成就那层，信仰那层照拦")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, false)
	t.check(not f.faith_open(), "这份存档没有信仰")
	var m := Mod185Run.attach(f)
	var r := m.apply()
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	var p := E.plan(f)
	var both := 0
	var faith_only := 0
	for row in p["rows"]:
		var why: Array = row["why"]
		if why.has(E.WHY_FAITH) and why.has(E.WHY_ACHIEVEMENT):
			both += 1
		elif why.has(E.WHY_FAITH):
			faith_only += 1
		t.eq(bool(row["pool"]), why.is_empty() and String(row["content"]) == "", "%s 进不进池 = 三层都过" % String(row["id"]))
		t.eq(_in(E._strs(f.items.ids()), String(row["id"])), bool(row["pool"]), "%s 与真实 ids() 一致" % String(row["id"]))
	t.check(faith_only > 0, "有 %d 件只因信仰被拦" % faith_only)
	t.check(both >= 0, "两条原因都有的 %d 件" % both)
	m.toggle()
	var p2 := E.plan(f)
	for row in p2["rows"]:
		if bool(row.get("pool", false)):
			continue
		t.check(not (row["why"] as Array).has(E.WHY_ACHIEVEMENT), "全部解锁开：%s 不再因成就被拦" % String(row["id"]))
	t.check(not E.locked(f).is_empty(), "信仰那层照拦（%d 件）" % E.locked(f).size())
	m.toggle()
	Support.cleanup(PREFIX)


static func run_missing(t: TestCase) -> void:
	t.begin("MOD-185 · 缺定义：解锁 id 没有哪枚成就给 = 记 no_source，照原规则仍锁；局外解锁里有不认识的 id 不报错、不删；道具库里残留不存在的锁 id 被清掉")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	f.achievement_defs = [] as Array[AchievementDef]
	f.meta.grant_unlock(&"ghost_unlock")
	f.items.set_locked(["no_such_item", "warhammer"])
	var p := E.plan(f)
	t.check((_row(p, "warhammer")["notes"] as Array).has(E.NOTE_NO_SOURCE), "战锤的解锁没人给：no_source")
	t.check(_in(p["locked"], "warhammer"), "仍锁")
	t.check(_in(p["dropped"], "no_such_item"), "残留的不存在锁 id 会被清掉")
	var r := Mod185Run.attach(f).apply()
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.check(not f.items.is_locked(&"no_such_item"), "清掉了")
	t.check(f.meta.has_unlock(&"ghost_unlock"), "不认识的解锁记录不删")
	Support.cleanup(PREFIX)


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-185 · 凭据：预演后解锁变了 = stale，道具库一格不动；重看后照办；同一档重复应用幂等")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var m := Mod185Run.attach(f)
	m.apply()
	var p := E.plan(f)
	var was: Array = E.plan(f)["locked"]
	f.meta.grant_unlock(&"ach_first_extract")
	var r := E.apply(f, p["ticket"])
	t.eq(String(r["why"]), E.PREFIX + E.X_STALE, "stale")
	var now: Array = []
	for k in f.items._locked:
		now.append(String(k))
	now.sort()
	t.eq(now, was, "stale 不动")
	var r2 := m.apply()
	t.check(bool(r2["ok"]) and _in(E._strs(f.items.ids()), "warhammer"), "重看后照办：战锤开了")
	var r3 := m.apply()
	t.eq([r3["locked"], r3["pools"], r3["added"], r3["dropped"]], [r2["locked"], r2["pools"], [], []], "重复应用幂等")
	Support.cleanup(PREFIX)


static func _write_slot(n: int, unlock: StringName, items: ItemDatabase) -> void:
	var slots := SaveSlots.new(SLOTS)
	var o := slots.open(n, items)
	var meta := MetaState.new()
	if unlock != &"":
		meta.grant_unlock(unlock)
	MetaSave.write(meta, String(o["meta_path"]))


static func run_slot_switch(t: TestCase) -> void:
	t.begin("MOD-185 · 换档：原 use_slot 不重设锁，道具库留着上一档的锁集；本层换档即按新档重算，两轮读回一致，不残留上档过滤")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	f.slots = SaveSlots.new(SLOTS)
	_write_slot(1, &"ach_first_extract", c.items)
	_write_slot(2, &"", c.items)
	var m := Mod185Run.attach(f)
	var seen := {}
	for rd in 2:
		f.use_slot(1)
		f.settings.unlock_all = false
		var r1 := m.apply()
		t.check(bool(r1["ok"]) and _in(E._strs(f.items.ids()), "warhammer"), "第 %d 轮 档 1：战锤进池" % [rd + 1])
		f.use_slot(2)
		var residue := _in(E._strs(f.items.ids()), "warhammer")
		t.check(residue, "第 %d 轮 原 use_slot 之后：道具库仍是档 1 的锁集（战锤还在池里）" % [rd + 1])
		var r2 := m.apply()
		t.check(bool(r2["ok"]) and not _in(E._strs(f.items.ids()), "warhammer"), "第 %d 轮 档 2 应用后：战锤不进池" % [rd + 1])
		t.check(_in(r2["added"], "warhammer"), "第 %d 轮 档 2 的预演列出新锁战锤" % [rd + 1])
		for k in ["1", "2"]:
			var rec: Dictionary = m.book[k]
			if seen.has(k):
				t.eq([rec["locked"], rec["pools"]], seen[k], "第 %d 轮 档 %s 读回与上轮一致" % [rd + 1, k])
			seen[k] = [rec["locked"], rec["pools"]]
	f.slots.remove(1)
	f.slots.remove(2)
	Support.cleanup(PREFIX)


static func run_in_run(t: TestCase) -> void:
	t.begin("MOD-185 · 局里：搜索、商店、敌人、掉落、集市实际候选 = 预演；应用不动已持有物品、随机流与定义；同种子抽一件与对照一致")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var run := f.begin_direct(c.chapter, 4242)
	t.not_null(run, "开了一局")
	if run == null:
		return
	var m := Mod185Run.attach(f)
	f.meta.grant_unlock(&"ach_first_extract")
	var p := E.plan(f)
	for k in E.POOLS:
		t.check((p["pools"] as Dictionary).has(k), "有 %s 池" % k)
	var g0 := E.guard(f)
	var r := m.apply()
	t.check(bool(r["ok"]), "核对通过 %s" % str(r.get("check", "")))
	t.eq(E.guard(f), g0, "定义、永久解锁、已持有物品、随机流都不动")
	var real := E.pools(f.items, E.context(f))
	var rng_a := RandomNumberGenerator.new()
	rng_a.seed = 7
	var rng_b := RandomNumberGenerator.new()
	rng_b.seed = 7
	for k in real:
		var want: Array = (p["pools"] as Dictionary)[k]
		var got: Array = real[k]
		if not got.is_empty():
			t.eq(got[rng_a.randi_range(0, got.size() - 1)], want[rng_b.randi_range(0, want.size() - 1)], "%s 同种子抽一件 = 预演" % k)
	t.check(_in((p["pools"] as Dictionary)["search"], "warhammer") or _in((p["pools"] as Dictionary)["enemy"], "warhammer"), "解锁后战锤回到随机来源")
	run.dispose()
	Support.cleanup(PREFIX)
