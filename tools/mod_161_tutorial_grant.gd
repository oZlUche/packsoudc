## MOD-161：教程奖励账本核对表（新档、已领一段、进行中、旧档、仓库满、存盘失败、缺件；只读输出，跑在测试存档上）。
##
##     godot --headless --path . --script res://tools/mod_161_tutorial_grant.gd -- --out out.md
extends CliTool

const B := preload("res://tests/run/test_unified_tutorial_b.gd")
const Support := preload("res://tests/run/flow_support.gd")
const L := preload("res://core/run/mod_161/mod161_ledger.gd")

const CASES := ["新档", "第一段已领", "第二段进行中", "旧档迁移", "仓库满", "存盘失败", "缺件"]


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		var f := FileAccess.open(args[at + 1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish()


static func _setup(name: String, c: TestSupport.Content) -> GameFlow:
	var f := B._flow(c)
	var tuts := f.tutorial_chapters()
	match name:
		"第一段已领":
			TutorialRewards.claim(f.meta, tuts[0], c.items, TutorialRewards.COMPLETED)
			f.meta.grant_unlock(tuts[0].hidden_by_unlock)
		"第二段进行中":
			TutorialRewards.claim(f.meta, tuts[0], c.items, TutorialRewards.COMPLETED)
			f.meta.grant_unlock(tuts[0].hidden_by_unlock)
			TutorialRewards.mark(f.meta, tuts[1].id, TutorialRewards.STARTED)
		"旧档迁移":
			f.meta.runs = 3
			f.meta.grant_unlock(&"prologue_done")
			f._migrate_tutorial_ledger()
		"仓库满":
			var rules: MetaRules = c.meta_rules.duplicate()
			rules.warehouse_size = Vector2i(1, 1)
			f.meta = MetaState.new(rules)
			f.meta_rules = rules
		"存盘失败":
			f.newer_slot = 1
		"缺件":
			var bad := ChapterDef.new()
			bad.id = &"mod161_bad"
			bad.hidden_by_unlock = &"mod161_bad_done"
			bad.order = 999
			bad.tutorial_items = [&"mod161_no_such_item"] as Array[StringName]
			f.chapters.append(bad)
	return f


static func _classes(lst: Dictionary) -> String:
	var parts: Array = []
	for r in lst["rows"]:
		parts.append("%s=%s" % [r["stage"], r["class"]])
	return " ".join(parts)


static func table() -> String:
	var c := TestSupport.load_content("free_mode", ["loadouts", "meta_rules"])
	var lines: Array[String] = ["| 场景 | 跳过前各段 | 欠金币 | 欠件 | 去向 仓库 / 券 / 不收 | 同原预览 | 跳过结果 | 实领金币 | 待入库 | 跳过后各段 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for name in CASES:
		var f := _setup(name, c)
		var pre := L.list(f)
		var res := L.skip(f)
		var post := L.list(f)
		lines.append("| %s | %s | %d | %d | %d / %d / %d | %s | %s | %d | %d | %s |" % [name, _classes(pre), int(pre["funds"]), (pre["items"] as Array).size(),
			(pre["to_store"] as Array).size(), (pre["to_tickets"] as Array).size(), (pre["not_kept"] as Array).size(), pre["matches"],
			"ok" if res["ok"] else String(res["why"]), int(res["funds"]), int(res["pending"]), _classes(post)])
		Support.cleanup(PREFIX)
	return "\n".join(lines) + "\n"


const PREFIX := "unified_b"
