## MOD-259 独一道具再次发放前的资格核对（[Mod259Config] [Mod259Unique] [Mod259Run]）：真实仓库（MetaState）+ 一局临时档（free_mode，种子 7），
## 真实独一道具刹那（chana）与普通长剑；待领转仓库、跨节点存放、开店前后（开着的棋盘与节点存档两种视图）、战利品暂存、待战那一场与地图敌人、
## 移走最后一件恢复资格、普通件多份、缺物品表与重读；领取前重查；查询不发物、不动随机流；关提示独一照限。
extends RefCounted

const CHANA := &"chana"


static func _run() -> RunState:
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	run.meta = MetaState.new()
	return run


static func _make(run: RunState, id: StringName = CHANA) -> ItemInstance:
	return ItemInstance.create(run.items.get_def(id))


static func _look(run: RunState, cfg: Mod259Config = null) -> Dictionary:
	return Mod259Unique.look(CHANA, run.meta, run, null, cfg)


static func _places(res: Dictionary) -> Array:
	return (res["pieces"] as Array).map(func(p: Dictionary) -> String: return "+".join(PackedStringArray(p["places"])))


static func _other_node(run: RunState, not_id: int = -1) -> MapNode:
	var here := run.current_node()
	var ks := run.map.nodes.keys()
	ks.sort()
	for k in ks:
		var n := run.map.nodes[k] as MapNode
		if n != null and n.id != not_id and (here == null or n.id != here.id):
			return n
	return null


static func run_config(t: TestCase) -> void:
	t.begin("MOD-259 · 开关：缺省开，关 / 非布尔只停来源提示，未知键留着，存读")
	t.eq(Mod259Config.from({}).why(), "", "缺省开")
	t.eq(Mod259Config.from({"unique.source_hint": false}).why(), "off", "关")
	t.eq(Mod259Config.from({"unique.source_hint": "no"}).why(), "invalid", "非布尔")
	t.eq(Mod259Config.from({"unique.source_hint": true, "k": 2}).unknown, {"k": 2}, "未知键留着")
	t.eq(Mod259Run.restore(Mod259Run.save(Mod259Config.from({"unique.source_hint": false}))).why(), "off", "存读")
	t.eq(Mod259Run.restore({}).why(), "", "旧档：开")


static func run_pending_to_warehouse(t: TestCase) -> void:
	t.begin("MOD-259 · 待领 → 仓库：哪儿都没有能给；进待领算一件；转进仓库还是同一件（UID 不变），位置跟着变；旧凭据重查是「位置变了」")
	var run := _run()
	var free := _look(run)
	t.eq([bool(free["ok"]), String(free["why"]), int(free["count"]), bool(free["original"])], [true, "free", 0, true], "哪儿都没有：能给，与原闸同")
	var red := _make(run)
	run.meta.reward_pending.append(red)
	var a := _look(run)
	t.eq([bool(a["ok"]), String(a["why"]), _places(a), bool(a["original"])], [false, "owned", ["reward_pending"], false], "待领里：已有，与原闸同")
	run.meta.reward_pending.erase(red)
	t.check(run.meta.warehouse.try_add(red, true), "转进仓库")
	var b := _look(run)
	t.eq([int(b["count"]), _places(b), String((b["pieces"] as Array)[0]["key"])], [1, ["warehouse"], "uid:%d" % red.uid], "仓库里：一件，同一 UID")
	var c := Mod259Unique.claim(a, run.meta, run)
	t.eq([bool(c["ok"]), String(c["why"]), bool(c["stale"])], [false, "owned", true], "旧凭据重查：位置变了，照旧不能给")
	t.eq(Mod259Unique.check(b), [], "对账无错")


static func run_taken_since(t: TestCase) -> void:
	t.begin("MOD-259 · 领取前重查：看的时候能给，发之前地上出了一件 —— 拒（taken_since）；拿走后再重查又能给")
	var run := _run()
	var ticket := _look(run)
	t.check(bool(ticket["ok"]), "看的时候能给")
	var red := _make(run)
	t.check(run.storage.insert(red), "地上出了一件")
	var c := Mod259Unique.claim(ticket, run.meta, run)
	t.eq([bool(c["ok"]), String(c["why"]), bool(c["stale"]), _places(c["now"])], [false, "taken_since", true, ["ground"]], "发之前重查：拒")
	run.storage.remove(red.uid)
	var c2 := Mod259Unique.claim(ticket, run.meta, run)
	t.eq([bool(c2["ok"]), String(c2["why"]), bool(c2["stale"])], [true, "free", false], "拿走了：能给，位置与凭据一致")


static func run_nodes(t: TestCase) -> void:
	t.begin("MOD-259 · 跨节点存放：存在 A 点算一件；挪到 B 点还是一件、节点跟着变；原闸也认")
	var run := _run()
	var stored := run.modules.get(NodeStorageModule.ID) as NodeStorageModule
	t.not_null(stored, "有节点存放模块")
	var a := _other_node(run)
	var b := _other_node(run, a.id)
	var red := _make(run)
	stored.nodes[a.id] = [red]
	var r1 := _look(run)
	t.eq([int(r1["count"]), _places(r1), int(Mod259Unique.places(CHANA, run.meta, run)[0]["node"])], [1, ["node_store"], a.id], "A 点")
	stored.nodes.erase(a.id)
	stored.nodes[b.id] = [red]
	var rows := Mod259Unique.places(CHANA, run.meta, run)
	t.eq([rows.size(), int(rows[0]["node"]), bool(_look(run)["original"])], [1, b.id, false], "B 点：一件，原闸也算已有")


static func run_shop(t: TestCase) -> void:
	t.begin("MOD-259 · 开店前后：商人棋盘上一件刹那 —— 开着时（现场棋盘 + 节点存档两种视图）算一件；关店后只剩存档，还是一件；拿走存档里那件就能给")
	var run := _run()
	var node := _other_node(run)
	var econ := load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules
	var shop := ShopSession.new(node, econ, run.items, Wallet.new())
	for inst in shop.board.items():
		shop.board.remove((inst as ItemInstance).uid)
	var red := _make(run)
	t.check(shop.board.try_add(red, true), "刹那上货架")
	shop._persist()
	run.events.current_shop = shop
	var open := _look(run)
	t.eq([int(open["count"]), _places(open), bool(open["original"])], [1, ["shop_live+shop_save"], false], "开着：两种视图合成一件；原闸已有")
	t.eq(Mod259Unique.check(open), [], "不算两件")
	run.events.current_shop = null
	var shut := _look(run)
	t.eq([int(shut["count"]), _places(shut), bool(shut["original"])], [1, ["shop_save"], false], "关店：只剩存档，一件")
	node.content.erase("shop")
	t.eq([bool(_look(run)["ok"]), bool(_look(run)["original"])], [true, true], "存档也没了：能给")


static func run_loot_and_battle(t: TestCase) -> void:
	t.begin("MOD-259 · 战利品暂存与待战那一场：暂存里一件；地图敌人带着一件、待战那一场是同一个节点的同一件 —— 合成一件")
	var run := _run()
	run.pending_loot = GridInventory.new(Vector2i(6, 6), 0, false)
	var red := _make(run)
	t.check(run.pending_loot.try_add(red, true), "战利品暂存")
	var r1 := _look(run)
	t.eq([int(r1["count"]), _places(r1), bool(r1["original"])], [1, ["pending_loot"], false], "暂存：一件")
	run.pending_loot.remove(red.uid)
	var node := _other_node(run)
	node.content["items"] = [{"id": "longsword", "carried": true}, {"id": String(CHANA), "carried": true}]
	run.events.pending_battle = {"node": node.id, "type": "fight", "content": node.content.duplicate(true), "kind": "", "loss_cost": 0}
	var r2 := _look(run)
	t.eq([int(r2["count"]), _places(r2), String((r2["pieces"] as Array)[0]["key"]), bool(r2["original"])],
		[1, ["pending_battle+enemy"], "enemy:%d:1" % node.id, false], "待战 + 地图敌人：同一节点同一下标，一件")
	t.eq(Mod259Unique.check(r2), [], "不算两件")


static func run_last_removed(t: TestCase) -> void:
	t.begin("MOD-259 · 移走最后一件恢复资格：仓库一件 + 地上一件（坏档才会有两件）= 两件；拿走一件还是不能给；拿走最后一件能给")
	var run := _run()
	var a := _make(run)
	var b := _make(run)
	run.meta.warehouse.try_add(a, true)
	run.storage.insert(b)
	t.eq([int(_look(run)["count"]), bool(_look(run)["ok"])], [2, false], "两件：不能给")
	run.meta.warehouse.remove(a.uid)
	t.eq([int(_look(run)["count"]), bool(_look(run)["ok"])], [1, false], "剩一件：不能给")
	run.storage.remove(b.uid)
	var r := _look(run)
	t.eq([int(r["count"]), bool(r["ok"]), String(r["why"]), bool(r["original"])], [0, true, "free", true], "最后一件拿走：能给，与原闸同")


static func run_common(t: TestCase) -> void:
	t.begin("MOD-259 · 普通件多份：长剑仓库三把 —— 不是独一，总能给，照列三件")
	var run := _run()
	var kit := int(Mod259Unique.look(&"longsword", run.meta, run)["count"])
	for i in 3:
		run.meta.warehouse.try_add(_make(run, &"longsword"), true)
	var r := Mod259Unique.look(&"longsword", run.meta, run)
	t.eq([bool(r["ok"]), String(r["why"]), int(r["count"]) - kit, bool(r["original"])], [true, "not_unique", 3, true], "能给，比开局多三件（开局带了 %d 把）" % kit)


static func run_no_table(t: TestCase) -> void:
	t.begin("MOD-259 · 缺物品表：只有仓库（MetaState），市场货架上一件刹那（只记 id）—— 本卡按 id 照数，算已有；原闸缺表时看不见它（单列 suspect）；连定义都没有 = no_def，不声称没有")
	var items := ItemDatabase.new()
	items.load_dir()
	var meta := MetaState.new()
	meta.market_stock.append({"id": String(CHANA)})
	var def := items.get_def(CHANA)
	var r := Mod259Unique.look(CHANA, meta, null, null, null, def)
	t.eq([bool(r["ok"]), String(r["why"]), _places(r), bool(r["original"]), String(r["suspect"])], [false, "owned", ["market"], true, "original_skips_id_only"], "缺表：本卡已有，原闸说能给")
	t.eq(Mod259Unique.check(r), [], "缺表的差异单列，不算对账错")
	var with_table := Mod259Unique.look(CHANA, meta, null, items)
	t.eq([bool(with_table["ok"]), bool(with_table["original"]), String(with_table["suspect"])], [false, false, ""], "有表：两边一致")
	var blind := Mod259Unique.look(CHANA, meta, null, null)
	t.eq([bool(blind["ok"]), String(blind["why"]), blind["original"]], [false, "no_def", null], "连定义都没有：不给，原闸结论空着")
	var inst_only := MetaState.new()
	var red := ItemInstance.create(def)
	inst_only.warehouse.try_add(red, true)
	var r2 := Mod259Unique.look(CHANA, inst_only, null, null)
	t.eq([bool(r2["def_known"]), bool(r2["ok"]), String(r2["why"])], [true, false, "owned"], "没表但实物带着定义：认得出，已有")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-259 · 重读：仓库与待领各一件不同独一，存成 JSON 再读回 —— 件数、位置、UID、凭据都一样；读回后旧凭据重查不算变")
	var items := ItemDatabase.new()
	items.load_dir()
	var meta := MetaState.new()
	var red := ItemInstance.create(items.get_def(CHANA))
	meta.warehouse.try_add(red, true)
	meta.reward_pending.append(ItemInstance.create(items.get_def(&"duanshui")))
	var before := Mod259Unique.look(CHANA, meta, null, items)
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), items)
	var after := Mod259Unique.look(CHANA, back, null, items)
	t.eq([str(after["pieces"]), String(after["stamp"])], [str(before["pieces"]), String(before["stamp"])], "件与凭据一致")
	t.eq(bool(Mod259Unique.claim(before, back, null, items)["stale"]), false, "旧凭据重查：没变")
	t.eq(_places(Mod259Unique.look(&"duanshui", back, null, items)), ["reward_pending"], "待领那件也读回来了")


static func run_read_only(t: TestCase) -> void:
	t.begin("MOD-259 · 只读：查询与重查不发物、不动随机流、不改任何一处；关 / 非布尔只停来源提示，资格照旧")
	var run := _run()
	run.meta.warehouse.try_add(_make(run), true)
	var rng := str(run.rng.to_dict())
	var wh := run.meta.warehouse.items().size()
	var ground := run.storage.items().size()
	var on := _look(run)
	Mod259Unique.claim(on, run.meta, run)
	Mod259Unique.look(&"duanshui", run.meta, run)
	t.eq([str(run.rng.to_dict()), run.meta.warehouse.items().size(), run.storage.items().size()], [rng, wh, ground], "随机流、仓库、地上都没动")
	for v in [false, 1]:
		var off := _look(run, Mod259Config.from({"unique.source_hint": v}))
		t.eq([bool(off["ok"]), String(off["why"]), int(off["count"]), off["pieces"], bool(off["hint"])], [bool(on["ok"]), String(on["why"]), int(on["count"]), [], false], "%s：照样不能给，只是不列来源" % str(v))
