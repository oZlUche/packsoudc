## MOD-522：内环投影与各环填点；整数判锚独立重放 _choose_filled_slots / _anchored，实图核可接、候选连边与成图连边
extends RefCounted

const X := preload("res://core/run/mod_522/mod522_fill.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(Mod522Config.from({}).why() == "", "缺省开")
	t.eq(String(X.look(Mod522Config.from({"map.slot_anchor_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod522Config.from({"map.slot_anchor_detail": 1})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod522Config.from({"map.slot_anchor_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod522Run.restore(JSON.parse_string(JSON.stringify(Mod522Run.save(c)))).why(), "off", "存读回")


static func _by() -> Dictionary:
	var by := {}
	for s: Dictionary in X.scenes():
		var r := X.run_scene(s)
		by[r["name"]] = r
	return by


static func run_scenes(t: TestCase) -> void:
	t.begin("各情形：所选槽、随机状态与独立重放一致")
	var by := _by()
	for k: String in by:
		t.eq(by[k]["bad"], [], k)
	var z: Dictionary = by["跨零"]
	t.eq(z["out"], [0, 1, 11], "跨零：三个都挤到锚点 0 两边")
	t.eq(int(z["steps"][0]["step"]), 3, "第一个从理想槽 4 挪了 3 步")
	t.eq(int(z["steps"][1]["pick"]), 11, "第二个跨零落 11")
	var half: Dictionary = by["半槽临界"]
	t.eq(int(half["steps"][0]["pick"]), 1, "离锚 2.5 正好 1.5：算有锚")
	t.eq(half["steps"][0]["reach"], [1], "可接内环槽 1")
	var diff: Dictionary = by["不同槽数"]
	t.eq(diff["steps"][2]["reach"], [2, 3], "16 槽对 10 槽：槽 4 够得着 2、3")
	var none: Dictionary = by["内环无锚"]
	for st: Dictionary in none["steps"]:
		t.check(String(st["how"]).begins_with("退回理想槽"), "无锚：第 %d 个退回理想槽" % int(st["k"]))
	var far: Dictionary = by["锚在一步之外"]
	t.eq(String(far["steps"][2]["how"]), "有锚", "只有理想槽 5 一步之内有锚")
	t.eq(int(far["steps"][2]["pick"]), 6, "挪到 6")
	var fight: Dictionary = by["相邻理想槽抢同一锚"]
	t.eq(int(fight["steps"][0]["pick"]), 1, "第一个占 1")
	t.eq(int(fight["steps"][4]["pick"]), 11, "后面的挪到 11")
	t.eq(int(fight["steps"][5]["pick"]), 0, "再后面的占 0")
	var hit: Dictionary = by["退回理想槽撞占"]
	t.eq(String(hit["steps"][6]["how"]), "退回理想槽后往后挪 1", "理想槽 0 已占，往后挪到 1")
	var many: Dictionary = by["填充上限·要得太多"]
	t.eq(int(many["n"]), 6, "要 12 夹到 floor(10 × 0.6) = 6")
	var auto: Dictionary = by["填充上限·自动"]
	t.eq(int(auto["n"]), 9, "要 0 = 按上限 9")
	t.eq(String(auto["steps"][8]["how"]), "退回理想槽后往后挪 4", "末个挪 4 步")
	var flo: Dictionary = by["浮点半槽临界"]
	t.check(bool(flo["by_float"]), "浮点临界")
	t.eq(flo["float_diff"], [{"slot": 23, "float": false, "exact": true}], "槽 23 离锚正好半槽：浮点判无锚")
	t.eq(flo["host_out"], flo["float_out"], "原结果 = 浮点判重放")
	var one: Dictionary = by["一个槽的环全填"]
	t.check(bool(one["full"]), "一个槽：全填")
	t.eq(int(one["rng_used"]), 0, "全填不耗随机数")


static func run_fuzz(t: TestCase) -> void:
	t.begin("随机槽表 600 组：与独立重放一致")
	var f := X.fuzz(600, 522)
	t.eq(int(f["bad"]), 0, "不一致 0")
	t.check(int(f["fallback"]) > 0 and int(f["moved"]) > 0, "退回理想槽与往后挪都跑到")


static func run_real(t: TestCase) -> void:
	t.begin("正式环图：每环选槽一致；可接 包含 候选向内连边；成图另列")
	for r: Dictionary in X.look()["real"]:
		var tag := "%s 种子 %d" % [r["scale"], r["seed"]]
		t.eq(r["bad"], [], tag)
		var st: Dictionary = r["stats"]
		t.eq(int(st["unanchored_cand"]), 0, tag + " 无锚的点没有候选向内边")
		t.eq(int(st["cand_outside"]), 0, tag + " 候选向内边都在可接范围里")
		t.eq(int(st["anchored_no_cand"]), 0, tag + " 可接的点都连上了候选")
		t.eq(int(st["anchored"]) + int(st["unanchored"]), int(st["cand_in"]) + int(st["cand_none"]), tag + " 计数对得上")
	var s := X.scan("small", 1, 4)
	t.eq(int(s["bad"]), 0, "small 扫 4 个种子一致")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
