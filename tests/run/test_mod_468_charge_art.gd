## MOD-468：剩余耐久对应的图档与破损稀有度；原 art_variant / rarity / spend_charge 照跑，与整数区间还原对照
extends RefCounted

const X := preload("res://core/run/mod_468/mod468_art.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod468Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod468Config.from({"items.charge_art_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod468Config.from({"items.charge_art_detail": "1"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod468Config.from({"items.charge_art_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod468Run.restore(JSON.parse_string(JSON.stringify(Mod468Run.save(c)))).why(), "off", "存读回")


static func _arts(r: Dictionary) -> Array:
	return (r["steps"] as Array).map(func(s: Dictionary) -> int: return int(s["art"]))


static func run_rows(t: TestCase) -> void:
	t.begin("逐次扣到零、零再扣、读回：图号与稀有度都和还原一致，物品留在原格")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		t.eq(r["bad"], [], String(r["name"]))
		t.check(bool(r["in_place"]), "%s：留在原格" % r["name"])
		by[r["name"]] = r
	t.eq(_arts(by["满九次四图"]), [-1, 3, 3, 2, 2, 2, 1, 1, 1, 0], "满九次四图：9 本图、8～7 c3、6～4 c2、3～1 c1、0 c0")
	t.eq((by["满九次四图"]["steps"] as Array)[-1]["rar"], 1, "碎了降一档")
	t.eq(by["满九次四图"]["again"], [0, 0, 0], "零再扣：仍 0")
	t.eq(by["满九次四图"]["readback"], {"c": 0, "art": 0, "rar": 1}, "读回：c0、降档")
	t.eq(_arts(by["不能整除"]), [-1, 3, 3, 2, 2, 1, 1, 0], "不能整除（满七）：6～5 c3、4～3 c2、2～1 c1")
	t.eq(_arts(by["图数多于次数"]), [-1, 6, 3, 0], "图数多于次数（满三、十张）：只取 c3、c6")
	t.eq(by["单图"]["unpainted"], [1], "单图：c1 能取到，但只有 c0 一张")
	t.eq(_arts(by["缺次数"])[0], -1, "缺次数：按满，本图")
	t.eq(_arts(by["次数超满"]).slice(0, 3), [-1, -1, -1], "超满：6、5、4 都是本图")
	var neg: Dictionary = by["次数为负"]
	t.eq((neg["steps"] as Array)[0]["art"], 0, "次数为负：取碎图")
	t.eq((neg["steps"] as Array)[0]["rar"], 2, "次数为负：不算碎，稀有度不降")
	t.eq(neg["again"], [-2, -1, -2], "次数为负：再扣返回 -1、不动")
	t.eq((by["破损降档超过当前档"]["steps"] as Array)[-1]["rar"], 0, "降三档超过当前一档：停在 0")


static func run_intervals(t: TestCase) -> void:
	t.begin("整数区间")
	t.eq(X.intervals(9, 4), [[0, 0, 0], [1, 1, 3], [2, 4, 6], [3, 7, 8], [-1, 9, 9]], "满九四图")
	t.eq(X.unpainted(3, 10), [], "十张时 c3、c6 都在张数内")
	var diff: Array = []
	for m in range(1, 31):
		for lv in range(1, 12):
			var w := X.wear(m, lv, 0)
			for c in range(-1, m + 2):
				if w.art_variant(c) != X.band(c, m, lv):
					diff.append([m, lv, c])
	t.eq(diff, [], "满 1～30、1～11 张、剩 -1～满 + 1：浮点与整数逐值一致")


static func run_content(t: TestCase) -> void:
	t.begin("实装有耐久道具：能取到的图号与清单")
	var db := ItemDatabase.new()
	db.load_dir()
	var rows := X.content_rows(db)
	t.check(rows.size() >= 11, "有耐久的道具 %d 件" % rows.size())
	var by := {}
	for r: Dictionary in rows:
		by[r["id"]] = r
	t.eq(by["fire_crystal"]["taken"], [0, 1, 2, 3], "火晶：c0～c3 都能取到")
	t.eq(by["fire_crystal"]["missing"], [], "火晶：清单里都有")
