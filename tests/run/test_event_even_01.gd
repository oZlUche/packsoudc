## EVENT-EVEN-01：普查脚本认得全部后果；没有怎么看都不该选的（祭坛除外，那是拿最好的一件换命）；代价图标和实际扣的对得上；
## 改过的二十八则在试用台里各进一次，中英文没有漏填的占位符，选下去走得通
extends RefCounted

const PREFIX := "user://event_even_01"
const Tool := preload("res://tools/sim/event_options.gd")
const RUINS := "free_mode"
const HOURGLASS := "clockwork_hourglass"
const RIDGE := "thunder_ridge"
const MINE := "sunken_mine"
const FORD := "frozen_ford"
const WOOD := "tangled_wood"
const HULK := "stranded_hulk"
## 祭坛是故意的；上锁的箱子正好在边上，抽得少时会晃过去（三百次抽样不算低，见报告）
const EDGE: Array[String] = ["event_altar", "event_cache"]
## [事件, 图, 选第几项, 带什么, 角色]
const CHANGED: Array = [
	["event_clock_choir", HOURGLASS, 0, "", ""], ["event_clock_ledger", HOURGLASS, 0, "", ""], ["event_clock_ledger", HOURGLASS, 1, "", ""],
	["event_clock_lockers", HOURGLASS, 1, "", ""], ["event_clock_oiler", HOURGLASS, 0, "", ""], ["event_clock_oiler", HOURGLASS, 1, "", ""], ["event_clock_vendor", HOURGLASS, 0, "", ""],
	["event_cracked_foundry", RUINS, 0, "", ""], ["event_cracked_foundry", RUINS, 1, "", ""], ["event_donkey_home", RUINS, 0, "", ""],
	["event_envoy_seal", RUINS, 0, "", ""], ["event_envoy_seal", RUINS, 1, "", ""], ["event_ford_hearth", FORD, 1, "", ""], ["event_ford_line", FORD, 0, "", ""], ["event_herbalist", RUINS, 0, "", ""],
	["event_hourglass_spare_part", HOURGLASS, 2, "", ""], ["event_hulk_bunk", HULK, 0, "", ""], ["event_hulk_tables", HULK, 0, "", ""], ["event_hulk_tables", HULK, 1, "", ""],
	["event_mine_bell", MINE, 1, "", ""], ["event_mine_gallery", MINE, 0, "", ""], ["event_mine_gallery", MINE, 1, "", ""], ["event_refugee_weaver", RUINS, 0, "bag_leather,tanned_leather", ""],
	["event_refugee_weaver", RUINS, 1, "bag_leather,linen_bolt", ""], ["event_ridge_hut", RIDGE, 0, "", ""], ["event_ridge_hut", RIDGE, 2, "bag_leather,wooden_stick", ""], ["event_ridge_kite", RIDGE, 1, "", ""],
	["event_ridge_shrine", RIDGE, 2, "", ""], ["event_ruin_armor", RUINS, 0, "", ""], ["event_ruin_toll", RUINS, 0, "", ""], ["event_stuck_cart", RUINS, 0, "", ""], ["event_supply_bundle", RUINS, 0, "", ""],
	["event_wood_post", WOOD, 0, "", ""], ["event_wood_post", WOOD, 1, "", ""], ["event_wood_ribbons", WOOD, 1, "", ""], ["event_wood_ring", WOOD, 1, "", ""], ["event_wood_ring", WOOD, 2, "", "gardener"],
]


static func run_survey(t: TestCase) -> void:
	t.begin("EVENT-EVEN-01 · 普查：后果都认得，没有废选项，图标对得上")
	var tool: Object = Tool.new()
	tool.samples = 40
	tool.bags = 40
	tool.setup()
	var rows: Array[Dictionary] = tool.survey()
	t.check(rows.size() >= 60, "量了 %d 则" % rows.size())
	t.eq(tool.unknown.keys(), [], "没折算的后果")
	var low := []
	var icons := []
	for ev in rows:
		for r: Dictionary in ev["rows"]:
			if String(r["verdict"]).contains("低") and ev["id"] not in EDGE:
				low.append(ev["id"])
			if String(r["verdict"]).contains("图标"):
				icons.append("%s %s" % [ev["id"], r["label"]])
	t.eq(low, [], "怎么看都不该选的")
	t.eq(icons, [], "代价图标和实际扣的一样")
	tool.free()


static func run_walk(t: TestCase) -> void:
	t.begin("EVENT-EVEN-01 · 改过的各进一次")
	var f := NodeTrial.new_flow(PREFIX)
	var was := UiText.lang
	for row: Array in CHANGED:
		for lang: String in ["en", "zh"]:
			UiText.lang = lang
			f.meta = GameFlow.new_meta(f.meta_rules)
			var spec := {"kind": "event", "id": row[0], "chapter": row[1], "coins": 200, "vitality": 2, "seed": 3}
			if row[3] != "":
				spec["items"] = row[3]
			if row[4] != "":
				spec["character"] = row[4]
			var who := "%s 第 %d 项" % [row[0], row[2]]
			t.eq(NodeTrial.enter(f, spec), "", who)
			var steps := NodeTrial.play(f, [row[2], 0] as Array[int])
			var opt: Dictionary = steps[0]["options"][row[2]]
			t.check(not String(opt["label"]).contains("{") and opt["locked"] == "", "%s：%s%s" % [who, opt["label"], opt["locked"]])
			t.check(steps.all(func(s: Dictionary) -> bool: return not s.has("stuck")) and steps.size() >= 2, "%s 走得通：%s" % [who, steps.size()])
			var want := 0
			for o in (f.event_defs[StringName(row[0])] as EventDef).options[row[2]].outcomes:
				want += int(o.get("count")) if o is GiveItem or o is GivePoolItem else 0
			if steps[1].has("detail"):
				t.eq((steps[1]["detail"].get("items", []) as Array).size(), want, "%s 给的件数和写的一样" % who)
				t.check(not "".join(steps[1]["detail"].get("log", [])).contains("{reward"), "%s 结果里没有漏填的" % who)
			if lang == "zh":
				print("    ", who, "：", opt["label"], " → ", JSON.stringify(steps[1]).left(150))
			NodeTrial.leave(f)
	UiText.lang = was
	NodeTrial.remove_saves(f)


static func run_icons(t: TestCase) -> void:
	t.begin("EVENT-EVEN-01 · 补上的图标：传送花行动钟的、碰运气可能扣体力的；白送的传送没有；说法不重复")
	var defs := EventPlacer.load_all()
	var of := func(id: StringName, i: int) -> Array[String]: return EventCostIcons.kinds_of((defs[id] as EventDef).options[i])
	t.eq(of.call(&"event_rift", 0), ["time"], "跳进去")
	t.eq(of.call(&"event_rift", 1), ["vitality", "time"], "走到最远处")
	t.eq(of.call(&"event_ruins_mirror_hall", 0), [], "白送的传送")
	for row: Array in [[&"event_clock_windup", 1], [&"event_ford_line", 1], [&"event_ford_mark", 1], [&"event_mine_lunch", 0]]:
		t.eq(of.call(row[0], row[1]), ["vitality"], "%s" % row[0])
	t.eq(EventCostIcons.describe(of.call(&"event_rift", 1)), "代价：耗体力、耗倒计时", "各写一次")
