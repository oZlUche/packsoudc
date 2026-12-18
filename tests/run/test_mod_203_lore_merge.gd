extends RefCounted
## MOD-203：物品认知与配方知识跨局保留。真合成与实物放置；商店退回不算认识；同族异件；认识物品但没学配方；只在本局学会；
## 战败与撤离都并进局外；旧档缺字段与显式空表；反复读档、同局重报不重复加；换档不串；查询不改战利品、材料、图鉴。

const K := preload("res://core/run/mod_203/mod203_keys.gd")
const M := preload("res://core/run/mod_203/mod203_lore.gd")


static func _put(board: GridInventory, items: ItemDatabase, id: StringName, at: Vector2i) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(id), 0)
	return inst if board.place(inst, at, 0) else null


## 开局自带的棋盘（摆上去就认识）+ 一个包；带神表（赐福家族）
static func _run(meta: MetaState = null) -> RunState:
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs, [] as Array[StringName], null,
		[{"id": "war_pack", "origin": [0, 0], "rot": 0}])
	s.meta = meta if meta != null else MetaState.new()
	s.faith_defs = FaithDef.load_all()
	CraftingModule.of(s).recipes = RecipeDef.load_all()
	return s


static func _free(s: RunState) -> Array:
	var out: Array = []
	for y in s.board.size.y:
		for x in s.board.size.x:
			out.append(Vector2i(x, y))
	return out


static func _place(s: RunState, id: StringName) -> ItemInstance:
	for at in _free(s):
		var inst := _put(s.board, s.items, id, at)
		if inst != null:
			return inst
	return null


static func run_craft_and_place(t: TestCase) -> void:
	t.begin("MOD-203 · 真合成与实物放置：本局新识、历史已知、待合并差额分开；合起来同原版 has_met / knows_recipe；查询只读")
	var meta := MetaState.new()
	meta.lore.meet(&"knife")
	var s := _run(meta)
	var k1 := _place(s, &"knife")
	var k2 := _place(s, &"knife")
	t.check(k1 != null and k2 != null, "两把刀摆进背包")
	var d := CraftingModule.of(s).fuse(k1.uid, k2.uid)
	t.check(bool(d["ok"]), "真合成：双刀")
	var before_run := JSON.stringify(s.to_dict())
	var before_meta := JSON.stringify(meta.to_dict())
	var sp := M.split(s)
	t.eq(sp["known_items"], ["knife"], "刀：局外早认识")
	t.check((sp["new_items"] as Array).has("twin_blades"), "双刀：本局新识")
	t.eq(sp["new_recipes"], [String(d["recipe"])], "配方：本局新学")
	t.check(not (sp["pending"]["items"] as Array).has("knife"), "刀不在差额里")
	for id in [&"knife", &"twin_blades", &"bandage"]:
		t.eq(bool(M.query(s, id, "item")["any"]), s.has_met(id), "%s：同原版 has_met" % id)
	t.eq(bool(M.query(s, StringName(d["recipe"]), "recipe")["any"]), s.knows_recipe(StringName(d["recipe"])), "配方：同原版 knows_recipe")
	t.eq(JSON.stringify(s.to_dict()), before_run, "查询不改这一局（战利品、材料）")
	t.eq(JSON.stringify(meta.to_dict()), before_meta, "查询不改局外（图鉴、知识）")


static func run_family(t: TestCase) -> void:
	t.begin("MOD-203 · 同族异件：局外认识普通刀，本局摆赐福刀 —— 按家族算历史已知，但原始 id 进差额；认识道具不等于会配方")
	var meta := MetaState.new()
	meta.lore.meet(&"knife")
	var s := _run(meta)
	t.check(s.items.get_def(&"knife_brute") != null, "有赐福刀")
	t.not_null(_place(s, &"knife_brute"), "摆赐福刀")
	var sp := M.split(s)
	t.eq([sp["new_items"], sp["known_items"]], [[], ["knife_brute"]], "按家族：历史已知")
	t.eq(sp["pending"]["items"], ["knife_brute"], "原始 id 进差额（局外存真 id）")
	t.check(bool(M.query(s, &"knife_sun", "item")["meta"]), "同族的太阳刀也算局外认识（同原版）")
	t.check(s.has_met(&"twin_blades") == false and not bool(M.query(s, &"fuse_twin_blades", "recipe")["any"]), "认识刀不等于会双刀配方")


static func run_shop_return(t: TestCase) -> void:
	t.begin("MOD-203 · 商店退回：退回中摆上棋盘不算认识（同原版 _placed）；之后真摆才认识")
	var s := _run()
	s.events.current_shop = ShopSession.new(null, null, s.items, null)
	s.events.current_shop.returning = true
	_place(s, &"bandage")
	t.check(not bool(M.query(s, &"bandage", "item")["run"]), "退回中摆上：不认识")
	t.eq(M.split(s)["new_items"], [], "差额里没有")
	s.events.current_shop = null
	_place(s, &"bandage")
	t.eq(M.split(s)["new_items"], ["bandage"], "退回结束后真摆：认识")


static func run_merge_outcomes(t: TestCase) -> void:
	t.begin("MOD-203 · 战败与撤离都并进局外；同局重报、反复合并不重复加；与原版 absorb 并出来的知识表一样")
	for outcome in [&"defeated", &"extracted"]:
		var meta := MetaState.new()
		var s := _run(meta)
		var k1 := _place(s, &"knife")
		var k2 := _place(s, &"knife")
		CraftingModule.of(s).fuse(k1.uid, k2.uid)
		var sp := M.split(s)
		var r := M.merge(meta, s.lore, sp)
		t.check(bool(r["ok"]) and int(r["recipes"]) == 1 and int(r["items"]) == (sp["pending"]["items"] as Array).size(), "%s：差额全加" % outcome)
		t.eq([int(M.merge(meta, s.lore, sp)["items"]), String(M.merge(meta, s.lore, sp)["why"])], [0, "changed"], "%s：旧凭据再合 changed，加 0" % outcome)
		var again := M.split(s)
		t.eq([again["pending"]["items"], again["pending"]["recipes"], again["new_items"]], [[], [], []], "%s：重报没有新增" % outcome)
		t.eq(int(M.merge(meta, s.lore, again)["items"]), 0, "%s：新凭据合一次也加 0" % outcome)
		var orig := MetaState.new()
		var res := RunResult.new()
		res.outcome = outcome
		res.lore = s.lore
		orig.absorb(res)
		t.eq(meta.lore.to_dict(), orig.lore.to_dict(), "%s：与原版 absorb 并出来的一样" % outcome)
		t.eq(meta.codex, {}, "%s：图鉴不动" % outcome)


static func run_old_saves(t: TestCase) -> void:
	t.begin("MOD-203 · 旧档缺字段 / 显式空表：缺字段按图鉴补认识、不反推配方；显式空表就是不认识；两次存读同一份知识")
	var meta := MetaState.new()
	var s0 := _run(meta)
	var d: Dictionary = JSON.parse_string(JSON.stringify(meta.to_dict()))
	d.erase("seen_item_ids")
	d.erase("discovered_fusion_recipes")
	d["codex"] = {"knife": 2}
	var old := MetaState.from_dict(d, s0.items)
	var s := _run(old)
	_place(s, &"knife")
	t.eq(M.split(s)["known_items"], ["knife"], "缺字段：图鉴点亮的刀算历史已知")
	t.eq(M.split(s)["new_recipes"], [], "不反推配方")
	d["seen_item_ids"] = []
	d["discovered_fusion_recipes"] = []
	var empty := MetaState.from_dict(d, s0.items)
	var e := _run(empty)
	_place(e, &"knife")
	t.eq(M.split(e)["new_items"], ["knife"], "显式空表：刀是本局新识（图鉴点亮不补）")
	var m := old
	for turn in 2:
		var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), s0.items)
		t.eq(back.lore.to_dict(), m.lore.to_dict(), "第 %d 次存读：知识不变" % (turn + 1))
		m = back


static func run_switch_save(t: TestCase) -> void:
	t.begin("MOD-203 · 换档不串：凭据在 A 档开的，拿去合 B 档 changed；B 档按自己的知识重拆")
	var a := MetaState.new()
	var b := MetaState.new()
	b.lore.meet(&"bandage")
	var s := _run(a)
	_place(s, &"bandage")
	var sp := M.split(s)
	t.eq(sp["new_items"], ["bandage"], "A 档：新识")
	t.eq(String(M.merge(b, s.lore, sp)["why"]), "changed", "拿去合 B 档：changed")
	t.check(not b.lore.recipes.size() and b.lore.items.size() == 1, "B 档没被改")
	s.meta = b
	t.eq(M.split(s)["known_items"], ["bandage"], "换到 B 档重拆：历史已知")
	t.check(a.lore.is_empty(), "A 档没被改")


static func run_notice_switch(t: TestCase) -> void:
	t.begin("MOD-203 · 新识提示开关：关 / 坏值只去提示；拆账、差额、合并结果都不变")
	var s := _run()
	_place(s, &"bandage")
	var on := M.split(s)
	var off := M.split(s, {K.KEY: false})
	var bad := M.split(s, {K.KEY: 3})
	t.eq((on["notice"] as Array).size(), 1, "开：一条提示")
	t.eq([off["notice"], off["pending"], off["stamp"]], [[], on["pending"], on["stamp"]], "关：没提示，差额与凭据不变")
	t.eq([bad["assist"], bad["assist_why"]], [false, "bad_value"], "坏值：只停提示")
	t.check(bool(M.merge(s.meta, s.lore, off)["ok"]) and s.meta.lore.has_met(&"bandage"), "关着也照样并进局外")
