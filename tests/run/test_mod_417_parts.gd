## MOD-417：规则构件引用还原与复制隔离；只在内存副本里改，库缓存用后 reset，不写盘
extends RefCounted

const X := preload("res://core/run/mod_417/mod417_parts.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细，原库照查；未知键留；存读回")
	t.eq(String(X.look(&"cooldown_1s")["why"]), "", "缺省开")
	var off := X.look(&"cooldown_1s", {"content.part_refs_detail": false})
	t.check(off["why"] == "off" and bool(off["has"]) and not off.has("shared"), "关：原库照查")
	t.eq(String(X.look(&"cooldown_1s", {"content.part_refs_detail": []})["why"]), "invalid", "非布尔")
	var c := Mod417Config.from({"content.part_refs_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod417Run.restore(JSON.parse_string(JSON.stringify(Mod417Run.save(c)))).why(), "off", "存读回")


static func run_library(t: TestCase) -> void:
	t.begin("库与按类别查询：每件只填一类；按基类查；总基类名 / 空名 / 未知名查不到")
	var rows := X.lib_rows()
	t.check(rows.size() >= 10 and rows.all(func(r: Dictionary) -> bool: return int(r["filled"]) == 1 and r["cls"] != ""), "库 %d 件，每件只填一类" % rows.size())
	var by := {}
	for r in rows:
		by[r["root"]] = int(by.get(r["root"], 0)) + 1
	for root in ["Trigger", "Cadence", "Cost", "CombatEffect"]:
		t.eq(ContentLibrary.parts_for(StringName(root)).size(), int(by.get(root, 0)), "按 %s 查" % root)
	t.check(ContentLibrary.parts_for(&"Effect").is_empty() and ContentLibrary.parts_for(&"").is_empty() and ContentLibrary.parts_for(&"mod417_none").is_empty(), "总基类 Effect、空名、未知名都查不到")
	var ids: Array = ContentLibrary.parts_for(&"Cadence").map(func(p: RulePartDef) -> String: return String(p.id))
	var sorted := ids.duplicate()
	sorted.sort()
	t.check(ids != sorted and ids.size() == sorted.size(), "说是按 id 排，实际不是字母序（StringName 排序）")
	var again: Array = ContentLibrary.parts_for(&"Cadence").map(func(p: RulePartDef) -> String: return String(p.id))
	t.eq(again, ids, "同一进程两次顺序一样")


static func run_twins(t: TestCase) -> void:
	t.begin("复制隔离：同一构件两份实例与库定义各是各的，嵌套资源（含增益）也不共用；只有实例带引用标记")
	for id in [&"cooldown_1s", &"apply_status_bleed", &"resource_5", &"on_status_applied_bleed"]:
		var r := X.look(id)
		t.check(not bool(r["same_ab"]) and not bool(r["same_src"]) and (r["shared"] as Array).is_empty() and (r["buff_is_lib"] as Array).is_empty(), "%s：本体与子资源都不共用" % id)
		t.check(r["ref_a"] == String(id) and r["ref_b"] == String(id) and not bool(r["src_has_ref"]), "%s：两份实例都标 @%s，库定义不标" % [id, id])
	t.check(int(X.look(&"apply_status_bleed")["subs"]) > 0, "带增益的效果有嵌套资源")


static func run_edit(t: TestCase) -> void:
	t.begin("在隔离副本改一份再导出：仍写 \"@id\"，读回是库的值，改动丢失；另一份与库不变；去掉标记才内联改后的值")
	for id in [&"cooldown_1s", &"apply_status_bleed", &"resource_5", &"uses_1"]:
		var e := X.edit_case(id)
		t.check(not (e["changed"] as Dictionary).is_empty() and bool(e["kept_ref"]) and String(e["enc"]) == "@" + String(id), "%s：改了 %s 仍写引用" % [id, e["changed"].get("prop", "")])
		t.check(bool(e["lost_edit"]) and e["back_value"] == e["changed"]["old"], "%s：读回是库值 %s，不是改后的 %s" % [id, str(e["changed"]["old"]), str(e["changed"]["new"])])
		t.check(bool(e["b_same"]) and bool(e["lib_same"]), "%s：另一份与库不变" % id)
		t.check(bool(e["dup_keeps_ref"]), "%s：深复制保留引用标记" % id)
		var cut: Variant = e["cut_enc"]
		t.check(cut is Dictionary and (cut as Dictionary).get(e["changed"]["prop"]) == e["changed"]["new"], "%s：去掉标记后内联改后的值" % id)


static func run_refs(t: TestCase) -> void:
	t.begin("缺引用、错类别、空库、缓存重载")
	var inst: Resource = ContentLibrary.instance_of(ContentLibrary.part(&"cooldown_1s"))
	inst.set_meta(&"part_ref", &"mod417_none")
	t.check(X.encode(inst, &"Cadence") is Dictionary, "标记指向库里没有的件：内联")
	var eff: Resource = ContentLibrary.instance_of(ContentLibrary.part(&"apply_status_bleed"))
	t.eq(X.encode(eff, &"Trigger"), "@apply_status_bleed", "效果实例放进扳机位：导出照写引用")
	var ctx := ContentImporter.Context.new()
	var rep := ImportReport.new()
	t.check(ContentImporter._resolve_part(&"Trigger", "apply_status_bleed", "x", ctx, rep) == null and not rep.ok(), "读回时错类别被拒")
	var rep2 := ImportReport.new()
	t.check(ContentImporter._resolve_part(&"Cadence", "mod417_none", "x", ctx, rep2) == null and String(rep2.errors[0]["message"]).contains("mod417_none"), "缺引用被拒")
	var good: Resource = ContentLibrary.instance_of(ContentLibrary.part(&"cooldown_1s"))
	var empty := X.empty_case(good, &"Cadence")
	t.check(int(empty["parts_for"]) == 0 and not bool(empty["part"]) and empty["enc"] is Dictionary, "空库：查不到、导出内联")
	t.check(int(empty["restored"]) >= 10, "reset 后库复原")
	var rl := X.reload_case(&"cooldown_1s")
	t.check(not bool(rl["new_def"]) and bool(rl["same_dump"]), "reset 重读：引擎资源缓存给回同一个对象")
	t.check(String(rl["enc"]) == "@cooldown_1s" and bool(rl["inst_vs_lib"]), "重读后实例仍写引用，值与库一致")
	t.check(ContentLibrary.instance_of(RulePartDef.new()) == null, "空构件：造不出实例")


static func run_item(t: TestCase) -> void:
	t.begin("真实道具：读入后带引用标记的对象，导出写回同样的 \"@id\"；读回导出结果后与第一次一致")
	for id in ["hand_axe", "bonecrusher_maul"]:
		var r := X.item_trip(id)
		t.check(bool(r["ok"]) and not (r["marked"] as Array).is_empty(), "%s：读入无错，%d 处带标记" % [id, (r["marked"] as Array).size()])
		t.check(bool(r["same_refs"]) and bool(r["same_dump"]), "%s：引用原样写回，再读一致" % id)
