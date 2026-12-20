## MOD-514：v1 局档的保险箱、按点暂存、携入价值、地图增益迁进模块（RunMigrations._v1_to_v2）。
## 底档 = 自由模式种子 5 真实开局（RunState.start）的当前版本局档；保险箱 / 暂存里的东西、携入价值、地图增益是【构造】（直接写进模块）。
## v1 副本由 Mod514LegacyMove.to_v1 手工降版；v2 对照由 to_v2 手工造（不走迁移代码）。冲突样例单列，不定覆盖规则。
extends RefCounted

const M := preload("res://core/run/mod_514/mod514_legacy_move.gd")
const SEED := 5
const NODE_A := 3
const NODE_B := 7


static func ctx() -> Dictionary:
	var c := TestSupport.content()
	return {"c": c, "chapter": load(ContentPaths.asset_file("chapters", "free_mode"))}


## 当前版本底档：保险箱放短剑 + 口粮（可选锁上）、两个点各放一把短剑、携入价值 345、一条地图增益
static func base(x: Dictionary, locked: bool = true) -> Dictionary:
	var c: Dictionary = x["c"]
	var items: ItemDatabase = c["items"]
	var run := RunState.start(x["chapter"], SEED, items, c["enemies"], c["sets"])
	var safe := SafeModule.of(run)
	if safe != null and safe.inventory != null:
		safe.inventory.try_add(ItemInstance.create(items.get_def(&"shortsword")), true)
		safe.inventory.try_add(ItemInstance.create(items.get_def(&"ration")), true)
		safe.locked = locked
	var ns := NodeStorageModule.of(run)
	if ns != null:
		ns.nodes[NODE_A] = [ItemInstance.create(items.get_def(&"shortsword"))]
		ns.nodes[NODE_B] = [ItemInstance.create(items.get_def(&"shortsword"))]
	var cd := CountdownModule.of(run)
	if cd != null:
		cd.carry_value = 345
	var bm := BuffModule.of(run)
	if bm != null:
		bm.entries.append({"id": "bleed", "left": 3})
	return run.to_dict()


static func load_of(x: Dictionary, d: Dictionary) -> Dictionary:
	var c: Dictionary = x["c"]
	return M.load_of(d, x["chapter"], c["items"], c["enemies"], c["sets"])


static func run_full(t: TestCase) -> void:
	t.begin("MOD-514 全量 v1 副本 vs 手工 v2 对照 vs 当前版本原档：升级、加载后可取物品与锁定一致")
	var x := ctx()
	var cur := base(x)
	var v1 := M.to_v1(cur)
	var v1_json := JSON.stringify(v1)
	var v2 := M.to_v2(v1)
	t.check(M.old_left(v1).size() >= 4 and M.old_left(v2).is_empty(), "v1 有旧键 %s，v2 对照没有" % str(M.old_left(v1)))
	var a := load_of(x, v1)
	var b := load_of(x, v2)
	var o := load_of(x, cur)
	t.check(JSON.stringify(v1) == v1_json, "upgrade 不动原字典（深层）")
	t.check(int(a["up"]["version"]) == RunState.SAVE_VERSION and a["run"] != null, "v1 升到 v%d 并加载成功" % RunState.SAVE_VERSION)
	t.check(M.old_left(a["up"]).is_empty(), "升完旧键全消去（%s）" % str(M.old_left(a["up"])))
	var la: Dictionary = a["look"]
	t.check(M.diff(la, b["look"]).is_empty(), "v1 升级 = v2 对照升级（%s）" % str(M.diff(la, b["look"])))
	t.check(M.diff(la, o["look"]).is_empty(), "= 原当前版本档（%s）" % str(M.diff(la, o["look"])))
	t.check((la["safe"] as Array).size() == 2 and not bool(la["locked"]) and (la["sealed"] as Array).size() == 2, "保险箱 2 件；旧锁读档时折成 2 件封存、整箱不再锁（287）（%s / 封存 %s）" % [str(la["safe"]), str(la["sealed"])])
	t.check(int(la["carry"]) == 345, "携入价值 345")
	t.check((la["nodes"] as Dictionary).size() == 2, "两个点各一把短剑，同类物各保各的 uid（%s）" % str(la["nodes"]))
	var na: Array = la["nodes"][str(NODE_A)]
	var nb: Array = la["nodes"][str(NODE_B)]
	t.check(na.size() == 1 and nb.size() == 1 and na[0][0] != nb[0][0] and na[0][1] == nb[0][1], "不同节点同类物 uid 不同（%d / %d）" % [int(na[0][0]), int(nb[0][0])])
	t.check((la["map"] as Array).size() == 1 and String(la["map"][0]["id"]) == "bleed", "地图增益搬进 buff 模块")
	var again := RunMigrations.upgrade(a["up"])
	t.check(JSON.stringify(again) == JSON.stringify(a["up"]), "再升一次不变")
	var saved: Dictionary = (a["run"] as RunState).to_dict()
	var re := load_of(x, saved)
	t.check(M.diff(re["look"], la).is_empty(), "另存读回一致（%s）" % str(M.diff(re["look"], la)))


static func run_partial(t: TestCase) -> void:
	t.begin("MOD-514 只给锁定 / 只给库存 / 空模块 / 未知字段")
	var x := ctx()
	var cur := base(x)
	var only_lock := M.to_v1(cur)
	only_lock.erase("safe")     # v1 里只有 safe_locked
	var a := load_of(x, only_lock)
	var b := load_of(x, M.to_v2(only_lock))
	t.check(a["run"] != null and (a["look"]["safe"] as Array).is_empty() and not bool(a["look"]["locked"]) and (a["look"]["sealed"] as Array).is_empty(), "只给锁定：箱子空；空箱的锁读档后不留痕（没有可封存的件）")
	t.check(M.diff(a["look"], b["look"]).is_empty(), "只给锁定：迁移 = 对照（%s）" % str(M.diff(a["look"], b["look"])))
	t.check(a["up"]["modules"]["safe"].has("inventory") and a["up"]["modules"]["safe"]["inventory"] == null, "迁移写了 inventory = null（对照不写，加载结果一样）")
	var only_inv := M.to_v1(cur)
	only_inv.erase("safe_locked")
	var c1 := load_of(x, only_inv)
	var c2 := load_of(x, M.to_v2(only_inv))
	t.check((c1["look"]["safe"] as Array).size() == 2 and not bool(c1["look"]["locked"]), "只给库存：2 件、不锁")
	t.check((c1["look"]["sealed"] as Array).is_empty(), "只给库存：不封存（%s）" % str(c1["look"]["sealed"]))
	t.check(M.diff(c1["look"], c2["look"]).is_empty(), "只给库存：迁移 = 对照")
	var empty := M.to_v1(cur, [])
	empty["modules"] = {}
	var e1 := load_of(x, empty)
	t.check(e1["run"] != null and (e1["look"]["safe"] as Array).is_empty() and (e1["look"]["nodes"] as Dictionary).is_empty() and int(e1["look"]["carry"]) == 0, "空模块：加载成功，箱子 / 暂存空，携入 0")
	var unk := M.to_v1(cur)
	unk["x_unknown"] = {"deep": [1, {"k": "v"}]}
	unk["modules"]["safe"] = {"x_extra": 7}
	var u := load_of(x, unk)
	t.check(u["up"]["x_unknown"] == {"deep": [1, {"k": "v"}]}, "顶层未知字段原样保留")
	t.check(int(u["up"]["modules"]["safe"].get("x_extra", -1)) == 7, "modules.safe 里的未知字段保留")
	t.check(M.diff(u["look"], load_of(x, M.to_v1(cur))["look"]).is_empty(), "未知字段不影响加载结果")


static func run_conflict(t: TestCase) -> void:
	t.begin("MOD-514 冲突样例（只列结果，不定规则）：新旧键并存")
	var x := ctx()
	var cur := base(x)
	var other := base(x, false)     # 另一份：保险箱同样两件但 uid 不同、不锁；暂存 / 携入同形
	var co := M.to_v1(cur)
	co["modules"]["safe"] = (other["modules"]["safe"] as Dictionary).duplicate(true)
	co["modules"]["countdown"] = {"carry_value": 999}
	co["modules"]["node_storage"] = (other["modules"]["node_storage"] as Dictionary).duplicate(true)
	var r := load_of(x, co)
	var old_only := load_of(x, M.to_v1(cur))
	t.check(r["run"] != null, "并存也能加载")
	t.check(M.diff(r["look"], old_only["look"]).is_empty(), "并存：结果 = 只按旧键（旧键整块盖掉模块里的新键）%s" % str(M.diff(r["look"], old_only["look"])))
	t.check(int(r["look"]["carry"]) == 345, "携入价值取旧键 345（模块里的 999 被盖）")
	var nn := M.to_v1(cur)
	nn["modules"]["node_storage"] = {"nodes": {"99": (other["modules"]["node_storage"]["nodes"] as Dictionary).values()[0]}}
	var r2 := load_of(x, nn)
	t.check(not (r2["look"]["nodes"] as Dictionary).has("99"), "旧键 node_storages 整块替换：模块里只有新键才有的点 99 丢了（不合并）")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-514 开关")
	t.check(M.on({}) and not M.on({"save.legacy_module_move": false}), "默认开，写 false 才关")
