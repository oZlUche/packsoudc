## MOD-429：伤害类型内置、内容覆盖与未知回退；样例只在临时目录与内存里做，前后恢复原表
extends RefCounted

const X := preload("res://core/run/mod_429/mod429_catalog.gd")

static var _c: Dictionary = {}


static func _cases() -> Dictionary:
	if _c.is_empty():
		_c = X.cases()
	return _c


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原查表照常；未知键留；存读回")
	var on := X.look()
	t.check(on["why"] == "" and on.has("table") and int(on["ids"]) == 8, "缺省开，8 种")
	var off := X.look({"combat.damage_type_detail": false})
	t.check(off["why"] == "off" and not off.has("table") and int(off["ids"]) == 8, "关：原查表照常")
	t.eq(String(X.look({"combat.damage_type_detail": "no"})["why"]), "invalid", "非布尔")
	var c := Mod429Config.from({"combat.damage_type_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod429Run.restore(JSON.parse_string(JSON.stringify(Mod429Run.save(c)))).why(), "off", "存读回")


static func run_real(t: TestCase) -> void:
	t.begin("正式表：8 种都由内容覆盖，实际查表与独立资源清单逐字段一致；内容与内置只差英文名与说明")
	var cmp := X.compare()
	t.check(bool(cmp["same"]), "实际查表 = 独立清单")
	for r: Dictionary in cmp["rows"]:
		t.check(bool(r["in_builtin"]) and bool(r["in_content"]), "%s：内置与内容都有" % r["id"])
	var fire := X.row(&"fire")
	t.check(fire["source"] == "content" and bool(fire["packet_same"]), "fire 取的是内容那份，伤害包现查同一份")
	t.eq(String(X.row(&"bleed")["family_of"]), "physical", "bleed 归物理")
	t.eq(String(X.row(&"bleed")["nature_zh"]), "真实 · 物理", "bleed 性质")
	t.eq(String(X.row(&"poison")["name_en"]), "Toxin", "poison 英文名取内容")


static func run_builtin_only(t: TestCase) -> void:
	t.begin("仅内置：不装内容时名称只有中文，英文名回到中文，没有说明；性质与内容一致")
	var b: Dictionary = _cases()["builtin_only"]
	t.eq(String(b["poison"]["source"]), "builtin", "来源内置")
	t.eq(String(b["poison"]["name_en"]), "毒素", "英文名回到中文")
	t.eq(String(b["fire"]["describe_zh"]), "", "没有说明")
	t.check(not bool(b["poison"]["def"]["armor"]) and not bool(b["poison"]["def"]["provokes"]), "poison 不吃护甲、不招致反应")
	t.eq(String(b["bleed"]["family_of"]), "physical", "bleed 内置也归物理")
	t.eq((b["ids"] as Array).size(), 8, "8 种")


static func run_overlay(t: TestCase) -> void:
	t.begin("同 id 覆盖与仅内容：load_dir 静默覆盖（register 拒同 id）；伤害包每次现查，拿着的旧对象不跟着变；覆盖不合并，空说明照空")
	var o: Dictionary = _cases()["overlay"]
	t.eq(int(o["loaded"]), 2, "装了 2 份")
	t.check(o["fire"]["source"] == "temp" and not bool(o["fire"]["def"]["armor"]), "fire 换成临时那份，不吃护甲")
	t.eq(String(o["fire"]["describe_zh"]), "", "原说明没有留下来")
	t.check(not bool(o["packet_now"]["armor"]), "伤害包 def() 立刻是新那份")
	t.check(not bool(o["held_is_current"]) and bool(o["held_old"]["armor"]), "先前取到的对象还是旧值")
	t.check(not bool(o["register_fire"]) and bool(o["register_new"]), "register：同 id 拒、新 id 收")
	t.eq(String(o["frost"]["family_of"]), "ice", "仅内容的新类型：家族按数据")
	t.check((o["ids"] as Array).has(&"mod429_frost") and (o["ids"] as Array).has(&"mod429_reg"), "清单里多了两种")


static func run_reset(t: TestCase) -> void:
	t.begin("重置后再装：临时覆盖与运行时登记都清掉，内容装回；但拿回的是缓存里的同一个对象，改过的值留着")
	var r: Dictionary = _cases()["reset"]
	t.check(not bool(r["frost"]["has"]) and not bool(r["reg"]["has"]), "临时与登记都没了")
	t.eq(String(r["fire"]["source"]), "content", "fire 回到内容")
	t.eq((r["ids"] as Array).size(), 8, "回到 8 种")
	var c: Dictionary = _cases()["cache"]
	t.check(bool(c["same_object"]), "重置后是同一个对象")
	t.eq(String(c["name_after_reset"]), "mod429改", "改过的名字没有恢复")
	t.eq(String(c["fresh_file_name"]), "火焰", "文件里仍是原名")


static func run_unknown(t: TestCase) -> void:
	t.begin("未知键：共用一份回退（id ?）；原入口的 family_of 给原词，回退对象自己的 family_of 给 ?；大小写不同也算未知")
	var u: Dictionary = _cases()["unknown"]
	for id: String in u:
		var r: Dictionary = u[id]
		t.check(not bool(r["has"]) and bool(r["would_warn"]), "'%s'：未登记，会告警" % id)
		t.eq(String(r["family_of"]), id, "'%s'：family_of 给原词" % id)
		t.eq(String(r["fallback_family_of"]), "?", "'%s'：回退对象 family_of 给 ?" % id)
		t.eq(String(r["name_zh"]), id, "'%s'：名字给原词" % id)
	t.check(bool(_cases()["unknown_same_fallback"]), "两个未知键拿到同一份回退")
	t.check(bool(u["Fire"]["fallback"]["armor"]), "Fire（大写）按常规：吃护甲")


static func run_order(t: TestCase) -> void:
	t.begin("两轮顺序：ids() 按字母序，重置前后一样；场景结束原表恢复")
	var o: Dictionary = _cases()["order"]
	t.check(bool(o["alphabetical"]), "字母序")
	t.eq(o["round1"], o["round2"], "两轮一样")
	t.check(bool(_cases()["restored"]), "原表恢复")
	t.eq(String(X.row(&"fire")["name_zh"]), "火焰", "fire 名字原样")
