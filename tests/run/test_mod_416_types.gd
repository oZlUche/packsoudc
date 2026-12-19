## MOD-416：注册类型与实例双向对照（可选类型、造对象、基类、反查写回名、类型化数组、默认值隔离）；不登记新脚本
extends RefCounted

const X := preload("res://core/run/mod_416/mod416_types.gd")


static func _cls(o: Object) -> String:
	return String(o.get_script().get_global_name()) if o != null and o.get_script() != null else ""


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原登记照查；未知键留；存读回")
	t.eq(String(X.look(&"cadence", &"cooldown")["why"]), "", "缺省开")
	var off := X.look(&"cadence", &"cooldown", {"content.schema_types_detail": false})
	t.check(off["why"] == "off" and bool(off["has"]) and not off.has("roots"), "关：原登记照查")
	t.eq(String(X.look(&"cadence", &"cooldown", {"content.schema_types_detail": 0})["why"]), "invalid", "非布尔")
	var c := Mod416Config.from({"content.schema_types_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod416Run.restore(JSON.parse_string(JSON.stringify(Mod416Run.save(c)))).why(), "off", "存读回")


static func run_choices(t: TestCase) -> void:
	t.begin("可选类型：各抽象基类独立合表与原 available_types 同一批、无重名；原顺序不是字母序（类型名表本身是）")
	var a := X.audit()
	t.check(int(a["n"]) > 150 and (a["orphan_kinds"] as Array).is_empty(), "登记 %d 项，每张表都有基类指向" % int(a["n"]))
	var c: Array = a["choices"]
	t.check(c.all(func(x: Dictionary) -> bool: return bool(x["same_set"]) and (x["dup"] as Array).is_empty() and int(x["host_dups"]) == 0), "全部基类：同一批、无重名")
	var trig: Dictionary = c.filter(func(x: Dictionary) -> bool: return x["root"] == &"Trigger")[0]
	t.check(not bool(trig["same"]), "Trigger 原顺序不是字母序")
	var names: Array = ContentRegistries.type_names(&"trigger").map(func(n) -> String: return String(n))
	t.eq(names, trig["mine"], "原 type_names 是字母序")
	t.eq(ContentSchema.available_types(&"Trigger"), ContentSchema.available_types(&"Trigger"), "同一进程两次顺序一样")
	t.eq(ContentSchema.available_types(&"ItemDef"), [&"ItemDef"] as Array[StringName], "具体类：只有自己")


static func run_make(t: TestCase) -> void:
	t.begin("造对象与基类：多作用域效果、错基类、空名、未知类型；旧别名表下的模块不是该基类")
	t.eq(_cls(ContentSchema.make(&"Effect", &"rarity_bias")), _cls(ContentSchema.make(&"LootEffect", &"rarity_bias")), "Effect 跨三张表：战利品效果从总基类也造得出，同一脚本")
	t.check(ContentSchema.make(&"CombatEffect", &"rarity_bias") == null and ContentSchema.instance_is(ContentSchema.make(&"Effect", &"rarity_bias"), &"LootEffect"), "战斗效果基类造不出战利品效果")
	t.check(ContentSchema.make(&"Trigger", &"cycle") == null, "错基类（频率名当触发）：造不出")
	t.check(ContentSchema.make(&"Trigger", &"") == null and ContentSchema.make(&"Trigger", &"mod416_none") == null, "空名、未知类型：造不出")
	t.check(ContentSchema.make(&"mod416_none", &"x") == null, "未知基类：造不出")
	t.eq(_cls(ContentSchema.make(&"ItemDef", &"mod416_any")), "ItemDef", "具体类：忽略类型名照造")
	var a := X.audit()
	var bad: Array = a["bad_make"]
	t.check(bad.size() == 10 and bad.all(func(s: String) -> bool: return s.begins_with("run_mechanic:")), "只有旧别名表 run_mechanic 下的 10 项造出来不是 RunMechanic")
	var safe: Object = ContentSchema.make(&"RunMechanic", &"safe")
	t.check(safe != null and not ContentSchema.instance_is(safe, &"RunMechanic") and ContentSchema.instance_is(safe, &"RunModule"), "make 不核基类：RunMechanic 下拉里选 safe 造出的是 RunModule")
	t.check(ContentSchema.available_types(&"RunMechanic").has(&"safe"), "可选类型照列这 10 项")
	t.check(ContentSchema.instance_is(ContentSchema.make(&"RunMechanic", &"erosion"), &"RunMechanic"), "erosion / hunters 才是 RunMechanic")


static func run_back(t: TestCase) -> void:
	t.begin("反查写回名：全部登记项能写回原名；同一脚本登记在两张表里有歧义；未登记 / 空实例的反查")
	var a := X.audit()
	t.eq(a["no_trip"], [], "全部能往返")
	var amb: Array = a["ambiguous"]
	t.check(amb.size() == 24 and amb.all(func(s: String) -> bool: return s.begins_with("run_module:") or s.begins_with("run_mechanic:")), "歧义只在 run_module / run_mechanic 别名两张表（12 × 2）")
	var r := X.look(&"run_mechanic", &"safe")
	t.check(bool(r["round_trip"]) and (r["also"] as Array).size() == 2, "同名两表：写回名一样，看不出是哪一张")
	t.eq(String(ContentSchema.registry_name_of(ItemDef.new())), "ItemDef", "未登记的类：反查回退成类名（不是可选类型，回不去）")
	t.eq(String(ContentSchema.registry_name_of(null)), "", "空实例：空名")
	t.check((a["items"] as Array).all(func(i: Dictionary) -> bool: return not bool(i["unnamed"])), "登记脚本都有类名")


static func run_arrays(t: TestCase) -> void:
	t.begin("类型化数组：原 empty_like 重建后元素类不变；裸数组赋给类型化字段会被拒")
	var a := X.audit()
	var arrs: Array = a["arrays"]
	t.check(arrs.size() > 5 and arrs.all(func(x: Dictionary) -> bool: return x["elem"] == x["rebuilt_elem"] and bool(x["same_script"]) and x["elem"] != ""), "%d 个对象数组字段：重建后元素类相同" % arrs.size())
	var host: Object = null
	var prop := ""
	for e in X.entries():
		var inst: Object = ContentRegistries.instantiate(e["kind"], e["name"])
		var ta := X.typed_arrays(inst)
		if not ta.is_empty():
			host = inst
			prop = ta[0]["prop"]
			break
	var before: Array = host.get(prop)
	var raw: Array = [null]
	host.set(prop, raw)
	t.check((host.get(prop) as Array).is_typed() and is_same(host.get(prop), before), "裸数组赋值被静默拒绝，原数组不变（%s）" % prop)
	var like := ContentSchema.empty_like(before)
	like.append(null)
	host.set(prop, like)
	t.eq((host.get(prop) as Array).size(), 1, "同类型空数组能赋上")
	host.set(prop, before)


static func run_isolation(t: TestCase) -> void:
	t.begin("默认值隔离：每一项造两份，数组 / 字典 / 子资源不共用、改一份另一份不变")
	var a := X.audit()
	t.eq(a["shared"], [], "无共用、无串改")
	var x1: Object = ContentSchema.make(&"Cadence", &"cooldown")
	var x2: Object = ContentSchema.make(&"Cadence", &"cooldown")
	x1.set("seconds", 9.5)
	t.check(float(x2.get("seconds")) != 9.5, "标量改一份另一份不变")
	t.eq(X.audit()["shared"], [], "第二轮仍无共用")
