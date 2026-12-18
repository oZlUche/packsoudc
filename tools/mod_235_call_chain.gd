## MOD-235：调用型道具的配对与出手链对照（测试配置的驱动 + 被调物，原编译 + 原战斗，种子 7）。
##
##     godot --headless --path . --script res://tools/mod_235_call_chain.gd -- --out [out.md]
extends SceneTree

const P := preload("res://tests/battle/test_p04_call.gd")
const T := preload("res://tests/battle/test_mod_235_chain.gd")


func _line(name: String, b: Dictionary) -> String:
	var plan: Array = b["plan"]
	var p := "—"
	if not plan.is_empty():
		p = "%s（左 %d → 调 %d%s）" % [String(plan[0]["target"]), int(plan[0]["left"]), int(plan[0]["callee"]), "，停自主" if bool(plan[0]["stopped"]) else ""]
	var s := Mod235Chain.summary(b["led"])
	var per: PackedStringArray = []
	var uids: Array = s.keys()
	uids.sort()
	for u in uids:
		var r: Dictionary = s[u]
		var bits: PackedStringArray = []
		for k in ["auto", "call", "chain", "enchant"]:
			if int(r.get(k, 0)) > 0:
				bits.append("%s %d" % [k, int(r[k])])
		if int(r["drive"]) > 0:
			bits.append("驱动成功 %d" % int(r["drive"]))
		if int(r["no_target"]) > 0:
			bits.append("无目标 %d" % int(r["no_target"]))
		for why in r["refused"]:
			bits.append("拒 %s %d" % [why, int(r["refused"][why])])
		if not (r["spent"] as Dictionary).is_empty():
			bits.append("扣耐力 %d" % StatMath.to_int(int(r["spent"].get("stamina", 0))))
		per.append("%d：%s" % [int(u), "、".join(bits)])
	return "| %s | %s | %s | %s |" % [name, p, "；".join(per), " ".join(T._classes(b["led"]))]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var out: Array[String] = ["# MOD-235 调用型道具：配对与实际出手链", "",
		"测试配置：驱动每 1 秒自主一下、效果是调用左边紧挨的那件；被调物自己 0.5 秒一下、打 1 点。跑 3 秒（连带 / 附魔 1 秒），种子 7。计划取原编译，账取原 BattleContext.calls 与出手事件。", "",
		"| 情形 | 计划 | 按件合计（uid：发动类型次数…） | 调用账（逐次） |", "|---|---|---|---|"]
	out.append(_line("被调在左（耐力 20，被调每次 2）", T._battle([P._callee([P._stamina(2.0)]), P._driver()], 3.05, 20.0)))
	out.append(_line("换位：驱动在左", T._battle([P._driver(), P._callee()])))
	out.append(_line("左边不参战", T._battle([P._callee(), P._driver()], 3.05, -1.0, func(r: Dictionary) -> void:
		((r["board"] as GridInventory).get_item(r["uids"][0]) as ItemInstance).set_benched(true))))
	var twice := P._def(P.DRIVER, [P._rule(OnSchedule.new(), 1.0, [CallItem.new(), CallItem.new()])])
	out.append(_line("同一下两个调用效果", T._battle([P._callee(), twice])))
	out.append(_line("被调每次 8、耐力 20", T._battle([P._callee([P._stamina(8.0)]), P._driver()], 3.05, 20.0)))
	var heard := OnItemFired.new()
	heard.same_side = true
	var chained := P._def(P.DRIVER, [P._rule(heard, 0.0, [CallItem.new()])])
	var starter := P._def(&"p04_starter", [P._rule(OnSchedule.new(), 1.0, [P._hit()])])
	out.append(_line("连带来的驱动", T._battle([P._callee(), chained, starter], 1.05)))
	var echo := OnItemFired.new()
	echo.same_side = true
	var listener := P._def(&"p04_listener", [P._rule(echo, 0.0, [P._hit()])])
	out.append(_line("被调出手旁有听出手的件", T._battle([P._callee(), P._driver(), listener], 1.05)))
	var own := OnItemFired.new()
	own.self_only = true
	var host := P._def(P.DRIVER, [P._rule(OnSchedule.new(), 1.0, [P._hit()]), P._rule(own, 0.0, [CallItem.new()])])
	out.append(_line("附魔类调用", T._battle([P._callee([P._stamina(10.0)]), host], 1.05, 20.0)))
	out.append("")
	out.append("被调物停了自主，只在被调时出手；同一下第二个调用效果、连带 / 附魔来的驱动都被原规则拒绝，不扣费。听同侧出手的件在同一串里只响应一次（原 292），听到的是驱动那一下。「连带来的驱动」「附魔类调用」两行：左邻照样被停掉自主，又永远调不成，整场不出手（原 resolve_calls 只看有没有调用效果、不看能不能被自主驱动）。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
