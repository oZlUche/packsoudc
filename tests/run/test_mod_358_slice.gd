## MOD-358：试玩清单与整局可见物品。复走与原 walk 见过的 id 集合相同；首处来源（种子、节点、动作、盒子）；到过 / 没到的点；
## 正常清单、漏登记、空货架、无路撤离、掉落越界；静态可用与沿途遇到分列。改图只在副本里，用完交还原章节
extends RefCounted

const SA := preload("res://core/run/calibration/slice_audit.gd")
const S := preload("res://core/run/mod_358/mod358_slice.gd")
const CH := "slice_ruins"

static var _d: Dictionary = {}


static func _db() -> Dictionary:
	if _d.is_empty():
		_d = S.db()
	return _d


static func _m() -> Dictionary:
	return SA.load_manifest(CH)


static func _orig_path() -> String:
	return (load(ContentPaths.asset_file("chapters", CH)) as ChapterDef).map_source.preset_path


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只回原 check_static；未知键留；存读回一致")
	var d := _db()
	var off := S.look(_m(), [1], d, [] as Array[StringName], {Mod358Config.KEY: false})
	t.check(String(off["why"]) == "off" and not off.has("rows"), "关：只回原问题表")
	t.eq(off["problems"], SA.check_static(_m(), d["items"], d["enemies"], d["recipes"], d["events"]), "关时问题表 = 原 check_static")
	t.eq(String(S.look(_m(), [1], d, [] as Array[StringName], {Mod358Config.KEY: "on"})["why"]), "invalid", "写成字符串：只停明细")
	var cfg := Mod358Config.from({Mod358Config.KEY: false, "k": 1})
	t.eq(cfg.unknown, {"k": 1}, "未知键原样留")
	t.eq(Mod358Run.restore(JSON.parse_string(JSON.stringify(Mod358Run.save(cfg)))).why(), "off", "存读回：关")
	t.eq(Mod358Run.restore({}).why(), "", "没存过：缺省开")


static func run_normal(t: TestCase) -> void:
	t.begin("正常清单：静态没问题、见到的都在清单里；复走集合与原 walk 相同；但没走到撤离、有没到的点 → 不算通过")
	var a := S.look(_m(), [1, 2, 3], _db())
	t.eq(a["problems"], [] as Array[String], "原静态没问题")
	t.eq(a["seen_only"], [], "沿途见到的都有静态来源")
	for r in a["rows"]:
		var m: Dictionary = r["mine"]
		t.check(bool(r["same"]), "种子 %d：复走见过的 id 与原 walk 相同（%d 种）" % [r["seed"], (r["orig"] as Array).size()])
		t.eq(r["outside"], [], "种子 %d：没见到清单外的" % r["seed"])
		t.check(not bool(m["extracted"]) and String(m["end"]) == "over", "种子 %d：这台机器人没撤出来（%s / %s）" % [r["seed"], m["end"], m["reason"]])
		t.check(not (m["unvisited"] as Array).is_empty() and not bool(r["passed"]), "种子 %d：没到的点 %s → 不算通过" % [r["seed"], str(m["unvisited"])])
		t.check((m["visited"] as Array).has(0) and (m["visited"] as Array).has(4), "种子 %d：到过出生点与商店" % r["seed"])
	var first: Dictionary = a["rows"][0]["mine"]["first"]
	t.check(String(first["shortsword"]["box"]) == "shop" and int(first["shortsword"]["node"]) == 4 and String(first["shortsword"]["action"]) == "arrive",
		"短剑首处：点 4 刚到时的商店货架（%s）" % str(first["shortsword"]))
	t.eq(_orig_path(), "res://data/maps/slice_ruins.json", "章节的预设图没动")


static func run_missing(t: TestCase) -> void:
	t.begin("漏登记：清单去掉药膏，静态报每个写到它的点；沿途给出首处（种子、节点、动作、盒子）")
	var m := _m()
	(m["allowed_item_ids"] as Array).erase("salve")
	var a := S.look(m, [1], _db())
	var bad: Array = a["problems"]
	t.check(bad.has("点 4 的道具 salve 不在清单里") and bad.has("精英保底的 salve 不在清单里"), "静态：商店点与精英保底都报（%s）" % str(bad))
	var out: Array = a["rows"][0]["outside"]
	t.eq(out.map(func(o: Dictionary) -> String: return String(o["id"])), ["salve"], "沿途：只有药膏越界")
	var f: Dictionary = out[0]["first"]
	t.check(int(f["seed"]) == 1 and int(f["node"]) >= 0 and String(f["action"]) != "" and String(f["box"]) != "", "首处：种子 %d 点 %d %s %s" % [int(f["seed"]), int(f["node"]), f["action"], f["box"]])
	t.check(not bool(a["rows"][0]["passed"]), "不算通过")


static func run_empty_shop(t: TestCase) -> void:
	t.begin("空货架：副本把点 4 的货架去掉，静态报「没有写死的货架」；沿途商店按正式版随机抽，越界首处都在点 4 商店")
	var map := S.map_of(CH)
	(map["nodes"][4]["content"] as Dictionary).erase(ShopSession.FIXED_KEY)
	var a: Dictionary = S.with_map(CH, map, func() -> Dictionary: return S.look(_m(), [1], _db()))
	t.check((a["problems"] as Array).has("商店点 4 没有写死的货架（会按正式版随机抽货）"), "静态报空货架")
	var out: Array = a["rows"][0]["outside"]
	t.check(not out.is_empty(), "沿途见到清单外的 %d 种" % out.size())
	t.check(out.all(func(o: Dictionary) -> bool: return int(o["first"]["node"]) == 4 and String(o["first"]["box"]) == "shop"), "越界首处全在点 4 商店")
	t.check(not (a["seen_only"] as Array).is_empty(), "沿途有、静态没来源的单列（seen_only %d 种）" % (a["seen_only"] as Array).size())
	t.check(bool(a["rows"][0]["same"]), "复走与原 walk 相同")
	t.eq(_orig_path(), "res://data/maps/slice_ruins.json", "交还原章节")


static func run_no_path(t: TestCase) -> void:
	t.begin("无路撤离：副本去掉通往两个撤离点的边，静态报走不到；开局通用校验不过 → 整局走开不了局（不实跑，免得刷报错）")
	var map := S.map_of(CH)
	map["edges"] = (map["edges"] as Array).filter(func(e: Dictionary) -> bool: return not (int(e["to"]) in [9, 12]))
	var bad: Variant = S.with_map(CH, map, func() -> Array[String]:
		var d := _db()
		return SA.check_static(_m(), d["items"], d["enemies"], d["recipes"], d["events"]))
	t.check((bad as Array).has("撤离点 9 从出生点走不到") and (bad as Array).has("撤离点 12 从出生点走不到"), "静态：两个撤离点都报（%s）" % str(bad))
	var chk := S.map_check(map)
	t.check(not bool(chk["ok"]) and String(chk["text"]).contains("goal_reachable"), "通用校验不过：%s" % String(chk["text"]).get_slice("\n", 0))
	t.check(bool(S.map_check(S.map_of(CH))["ok"]), "原图过校验")
	t.eq(_orig_path(), "res://data/maps/slice_ruins.json", "交还原章节")


static func run_drop_outside(t: TestCase) -> void:
	t.begin("掉落越界：副本把点 1 敌人身上的药膏换成清单外的铁矿并必掉，静态报点 1；沿途在点 1 打完掉出来")
	var map := S.map_of(CH)
	var c: Dictionary = map["nodes"][1]["content"]
	c["items"] = (c["items"] as Array).map(func(e: Dictionary) -> Dictionary: return {"id": "iron_ore"} if String(e["id"]) == "salve" else e)     # 换掉药膏，棋盘照样摆得下
	c["guaranteed_drops"] = ["iron_ore"]
	var a: Dictionary = S.with_map(CH, map, func() -> Dictionary: return S.look(_m(), [1], _db()))
	t.check((a["problems"] as Array).has("点 1 的道具 iron_ore 不在清单里"), "静态报点 1（%s）" % str(a["problems"]))
	var out: Array = a["rows"][0]["outside"]
	var hit := out.filter(func(o: Dictionary) -> bool: return String(o["id"]) == "iron_ore")
	t.check(hit.size() == 1 and int(hit[0]["first"]["node"]) == 1 and String(hit[0]["first"]["box"]) == "pending",
		"首处：点 1 的待拾取（走到即开打，战利品落在待拾取）（%s）" % (str(hit[0]["first"]) if not hit.is_empty() else "没见到"))
	# 只写必掉、敌人身上没有：静态当来源，沿途不会掉
	map = S.map_of(CH)
	map["nodes"][1]["content"]["guaranteed_drops"] = ["iron_ore"]
	var b: Dictionary = S.with_map(CH, map, func() -> Dictionary: return S.look(_m(), [1], _db()))
	t.check((b["problems"] as Array).has("点 1 的道具 iron_ore 不在清单里") and (b["static_only"] as Array).has("iron_ore"), "只写必掉：静态照报、算静态可用")
	t.eq(b["rows"][0]["outside"], [], "沿途没掉（必掉只掉它身上有的）")
	t.eq(_orig_path(), "res://data/maps/slice_ruins.json", "交还原章节")


static func run_entries(t: TestCase) -> void:
	t.begin("开局入口：不带预设 + 两套预设各走种子 1，集合与原 walk 相同，预设套算静态来源")
	var ch := ContentPaths.load_asset("chapters", CH) as ChapterDef
	for e in SA.entries(ch):
		var kit: Array[StringName] = []
		kit.assign(e["items"])
		var a := S.look(_m(), [1], _db(), kit)
		t.check(bool(a["rows"][0]["same"]) and (a["rows"][0]["outside"] as Array).is_empty(), "%s：相同、无越界" % e["label"])
		var src: Dictionary = S.sources(_m(), kit)
		for id in kit:
			t.check((src[String(id)] as Array).any(func(x: Dictionary) -> bool: return String(x["at"]) == "预设套"), "%s：%s 有预设套来源" % [e["label"], id])
