## MOD-265 铸牌用于武器时的消耗与覆盖（[Mod265Config] [Mod265Enchant] [Mod265Run]）：真实匕首 / 长剑 / 兽皮与原 Forge.make_token 做的两枚铸牌，
## 原入口 InventoryService.enchant；空目标、已有附魔覆盖、移走牌、同名换件、来源拒绝移除、重发、非武器、关核对；成功只耗一张且深拷贝，失败两边不变。
## 另把原入口与原子性的两处差异隔离复现（不改宿主，交检验线）。
extends RefCounted


## 不放牌的原容器（「来源拒绝移除」的替身）
class Sticky extends GridInventory:
	func remove(_uid: int) -> ItemInstance:
		return null


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _inst(db: ItemDatabase, id: StringName) -> ItemInstance:
	return ItemInstance.create(db.get_def(id))


## {db, g（武器那块）, knife, hide, bag（放牌那块）, tok, tok2}
static func _setup(sticky: bool = false) -> Dictionary:
	var db := _db()
	ItemInstance.reset_uid_counter()
	var g := GridInventory.new(Vector2i(5, 3), 1, false)
	var knife := _inst(db, &"knife")
	g.place(knife, Vector2i(0, 0), 0)
	var hide := _inst(db, &"beast_hide")
	g.try_add(hide)
	var bag: GridInventory = Sticky.new(Vector2i(3, 3), 2, false) if sticky else GridInventory.new(Vector2i(3, 3), 2, false)
	var tok := Forge.make_token(db, _inst(db, &"knife"), _inst(db, &"antler"), _inst(db, &"knife"))
	var tok2 := Forge.make_token(db, _inst(db, &"knife"), _inst(db, &"leather_armor"), _inst(db, &"knife"))
	bag.try_add(tok)
	bag.try_add(tok2)
	return {"db": db, "g": g, "knife": knife, "hide": hide, "bag": bag, "tok": tok, "tok2": tok2}


static func _state(s: Dictionary) -> String:
	var g: GridInventory = s["g"]
	var bag: GridInventory = s["bag"]
	return JSON.stringify([g.to_dict(), bag.to_dict()], "", true)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-265 · 开关：缺省开，关 / 非布尔只停核对，未知键留着，存读")
	t.eq(Mod265Config.from({}).why(), "", "缺省开")
	t.eq(Mod265Config.from({"forge.enchant_check": false}).why(), "off", "关")
	t.eq(Mod265Config.from({"forge.enchant_check": []}).why(), "invalid", "非布尔")
	t.eq(Mod265Config.from({"forge.enchant_check": true, "w": 1}).unknown, {"w": 1}, "未知键留着")
	t.eq(Mod265Run.restore(Mod265Run.save(Mod265Config.from({"forge.enchant_check": false}))).why(), "off", "存读")
	t.eq(Mod265Run.restore({}).why(), "", "旧档：开")


static func run_empty_target(t: TestCase) -> void:
	t.begin("MOD-265 · 空目标：匕首没附魔 —— 凭据不覆盖；提交成功只耗一张，匕首附魔 = 牌那份的深拷贝（改牌不影响匕首）；另一枚牌还在")
	var s := _setup()
	var knife: ItemInstance = s["knife"]
	var tok: ItemInstance = s["tok"]
	var bag: GridInventory = s["bag"]
	var ticket := Mod265Enchant.look(tok, bag, s["g"], knife.uid)
	t.eq([bool(ticket["ok"]), bool(ticket["replaces"]), ticket["old"]], [true, false, {}], "能附，不覆盖")
	var res := Mod265Enchant.confirm(ticket, tok, bag, s["g"], knife.uid)
	t.eq([bool(res["ok"]), int(res["consumed"]), bool(res["deep"])], [true, 1, true], "成功、耗一张、深拷贝")
	t.eq(res["wrote"], ticket["new"], "写上的 = 牌那份")
	t.eq([bag.has_item(tok.uid), bag.has_item((s["tok2"] as ItemInstance).uid)], [false, true], "这张没了，另一张还在")
	(tok.state[Forge.KEY] as Dictionary)["poke"] = 1
	t.check(not (knife.state[Forge.KEY] as Dictionary).has("poke"), "改牌那份：匕首不跟着变")


static func run_replace(t: TestCase) -> void:
	t.begin("MOD-265 · 已有附魔：先附第一枚，再拿第二枚 —— 凭据写明要覆盖、旧附魔是第一枚；提交后换成第二枚（原规则：后来者覆盖）")
	var s := _setup()
	var knife: ItemInstance = s["knife"]
	var bag: GridInventory = s["bag"]
	var first := Mod265Enchant.confirm(Mod265Enchant.look(s["tok"], bag, s["g"], knife.uid), s["tok"], bag, s["g"], knife.uid)
	t.check(bool(first["ok"]), "第一枚附上")
	var ticket := Mod265Enchant.look(s["tok2"], bag, s["g"], knife.uid)
	t.eq([bool(ticket["replaces"]), ticket["old"] == first["wrote"]], [true, true], "要覆盖，旧的是第一枚")
	var res := Mod265Enchant.confirm(ticket, s["tok2"], bag, s["g"], knife.uid)
	t.eq([bool(res["ok"]), res["wrote"] == ticket["new"], res["wrote"] != first["wrote"], bag.item_count()], [true, true, true, 0], "换成第二枚，两张都耗掉")


static func run_moved_and_resend(t: TestCase) -> void:
	t.begin("MOD-265 · 移走牌与重发：看完后牌被挪到别处 —— 重报 token_moved，两边不变；成功提交后拿同一张凭据重发 —— 拒，不重复附、不多耗")
	var s := _setup()
	var knife: ItemInstance = s["knife"]
	var tok: ItemInstance = s["tok"]
	var bag: GridInventory = s["bag"]
	var ticket := Mod265Enchant.look(tok, bag, s["g"], knife.uid)
	var other := ItemStash.new(9)
	other.insert(bag.remove(tok.uid))
	var before := _state(s)
	var res := Mod265Enchant.confirm(ticket, tok, bag, s["g"], knife.uid)
	t.eq([bool(res["ok"]), String(res["why"])], [false, "token_moved"], "牌挪走了：重报")
	t.eq([_state(s), other.has_item(tok.uid)], [before, true], "两边不变，牌还在挪去的地方")
	var s2 := _setup()
	var t2 := Mod265Enchant.look(s2["tok"], s2["bag"], s2["g"], (s2["knife"] as ItemInstance).uid)
	t.check(bool(Mod265Enchant.confirm(t2, s2["tok"], s2["bag"], s2["g"], (s2["knife"] as ItemInstance).uid)["ok"]), "第一次提交成功")
	var after := _state(s2)
	var again := Mod265Enchant.confirm(t2, s2["tok"], s2["bag"], s2["g"], (s2["knife"] as ItemInstance).uid)
	t.eq([bool(again["ok"]), String(again["why"]), _state(s2)], [false, "token_moved", after], "重发：拒，什么都没变")


static func run_same_name_swap(t: TestCase) -> void:
	t.begin("MOD-265 · 同名换件：看的是匕首 A，提交前 A 被换成同名的匕首 B（新 UID）—— 按 A 提交：目标没了；按 B 拿旧凭据：过时重报；两边不变")
	var s := _setup()
	var g: GridInventory = s["g"]
	var a: ItemInstance = s["knife"]
	var ticket := Mod265Enchant.look(s["tok"], s["bag"], g, a.uid)
	g.remove(a.uid)
	var b := _inst(s["db"], &"knife")
	g.place(b, Vector2i(0, 0), 0)
	var before := _state(s)
	t.eq(String(Mod265Enchant.confirm(ticket, s["tok"], s["bag"], g, a.uid)["why"]), "no_weapon", "按 A：目标没了")
	t.eq(String(Mod265Enchant.confirm(ticket, s["tok"], s["bag"], g, b.uid)["why"]), "stale", "按 B 拿旧凭据：过时")
	t.eq(_state(s), before, "两边不变")
	t.check(bool(Mod265Enchant.confirm(Mod265Enchant.look(s["tok"], s["bag"], g, b.uid), s["tok"], s["bag"], g, b.uid)["ok"]), "重新看过再交：成功")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-265 · 拒的情形两边都不变：压在兽皮上（not_weapon）、牌压自己（self）、空牌（empty_token）、不是牌（not_token）、旧附魔在看后被改（stale）")
	var s := _setup()
	var g: GridInventory = s["g"]
	var bag: GridInventory = s["bag"]
	var before := _state(s)
	t.eq(String(Mod265Enchant.look(s["tok"], bag, g, (s["hide"] as ItemInstance).uid)["why"]), "not_weapon", "兽皮")
	t.eq(String(Mod265Enchant.look(s["tok"], bag, bag, (s["tok"] as ItemInstance).uid)["why"]), "self", "压自己")
	t.eq(String(Mod265Enchant.look(s["knife"], g, g, (s["knife"] as ItemInstance).uid)["why"]), "not_token", "匕首不是牌")
	var blank := _inst(s["db"], Forge.TOKEN_ID)
	t.eq(String(Mod265Enchant.look(blank, null, g, (s["knife"] as ItemInstance).uid)["why"]), "empty_token", "空牌")
	var ticket := Mod265Enchant.look(s["tok"], bag, g, (s["knife"] as ItemInstance).uid)
	(s["knife"] as ItemInstance).state[Forge.KEY] = {"x": 1}
	before = _state(s)
	t.eq(String(Mod265Enchant.confirm(ticket, s["tok"], bag, g, (s["knife"] as ItemInstance).uid)["why"]), "stale", "旧附魔看后被改：过时")
	t.eq(_state(s), before, "两边不变")


static func run_source_refused(t: TestCase) -> void:
	t.begin("MOD-265 · 来源拒绝移除：原容器不放牌 —— 本卡先摘牌摘不下就停（source_refused），两边不变；隔离复现原入口：照样写上附魔、牌还在（一张牌附了，没耗）")
	var s := _setup(true)
	var g: GridInventory = s["g"]
	var bag: GridInventory = s["bag"]
	var knife: ItemInstance = s["knife"]
	var before := _state(s)
	var res := Mod265Enchant.confirm(Mod265Enchant.look(s["tok"], bag, g, knife.uid), s["tok"], bag, g, knife.uid)
	t.eq([bool(res["ok"]), String(res["why"]), _state(s)], [false, "source_refused", before], "本卡：停下，两边不变")
	t.check(InventoryService.enchant(s["tok"], bag, g, knife.uid), "原入口：返回成功")
	t.eq([knife.state.has(Forge.KEY), bag.has_item((s["tok"] as ItemInstance).uid)], [true, true], "原入口：武器附上了、牌还在（差异一，交检验线）")


static func run_wrong_from(t: TestCase) -> void:
	t.begin("MOD-265 · 原入口传错来源：牌其实在别处、token_from 给的是不装它的容器 —— 原入口照样附上、牌在真位置上没耗（差异二，交检验线）；本卡按 token_moved 拒")
	var s := _setup()
	var g: GridInventory = s["g"]
	var bag: GridInventory = s["bag"]
	var knife: ItemInstance = s["knife"]
	var wrong := GridInventory.new(Vector2i(2, 2), 7, false)
	t.eq(String(Mod265Enchant.look(s["tok"], wrong, g, knife.uid)["why"]), "token_moved", "本卡：拒")
	t.check(InventoryService.enchant(s["tok"], wrong, g, knife.uid), "原入口：返回成功")
	t.eq([knife.state.has(Forge.KEY), bag.has_item((s["tok"] as ItemInstance).uid)], [true, true], "原入口：附上了、牌还在原处")


static func run_ground_source(t: TestCase) -> void:
	t.begin("MOD-265 · 牌在地上（ItemStash）：一样只耗一张；地上别的件的落点不动")
	var s := _setup()
	var ground := ItemStash.new(3)
	var tok: ItemInstance = s["bag"].remove((s["tok"] as ItemInstance).uid)
	ground.insert(tok, -1, Vector2(0.3, 0.6))
	var keep := _inst(s["db"], &"longsword")
	ground.insert(keep, -1, Vector2(0.6, 0.6))
	var res := Mod265Enchant.confirm(Mod265Enchant.look(tok, ground, s["g"], (s["knife"] as ItemInstance).uid), tok, ground, s["g"], (s["knife"] as ItemInstance).uid)
	t.eq([bool(res["ok"]), ground.has_item(tok.uid), ground.spot_of(keep.uid)], [true, false, Vector2(0.6, 0.6)], "成功、牌没了、长剑落点不动")


static func run_off(t: TestCase) -> void:
	t.begin("MOD-265 · 关 / 非布尔：照原入口直走（不加核对）—— 正常情形结果与开着一样")
	for v in [false, 5]:
		var s := _setup()
		var knife: ItemInstance = s["knife"]
		var res := Mod265Enchant.confirm({}, s["tok"], s["bag"], s["g"], knife.uid, Mod265Config.from({"forge.enchant_check": v}))
		t.eq([bool(res["ok"]), int(res["consumed"]), String(res["why"]).begins_with("plain:")], [true, 1, true], "%s：原入口直走，耗一张" % str(v))
		var on := _setup()
		var r2 := Mod265Enchant.confirm(Mod265Enchant.look(on["tok"], on["bag"], on["g"], (on["knife"] as ItemInstance).uid), on["tok"], on["bag"], on["g"], (on["knife"] as ItemInstance).uid)
		t.eq(res["wrote"], r2["wrote"], "%s：写上的附魔与开着一样" % str(v))
