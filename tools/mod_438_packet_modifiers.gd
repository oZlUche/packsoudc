## MOD-438 证据：godot --headless --path . --script res://tools/mod_438_packet_modifiers.gd -- --out <md>
extends SceneTree


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod438Packet.look(Mod438Config.from({}))
	var one := float(StatMath.ONE)
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-438 同一伤害包多次改量与反转（工具 tools/mod_438_packet_modifiers.gd 生成）")
	L.append("")
	L.append("通用双方：挨打一方生命 %d / %d，无格挡无甲；每包原量 %d 点物理、攻击途径。每条改量是挨打一方一件道具上一条「受到伤害前」规则，登记次序 = 摆放次序。数值为原值（定点 ÷ %d）。" % [Mod438Packet.HP_START, Mod438Packet.HP_MAX, Mod438Packet.RAW, StatMath.ONE])
	L.append("")
	L.append("| 组合 | 受伤前待结算 | 百分比合计 | 固定合计 | 反转次数 → 标志 | 取消 | 最终 | 生命实差 | 独立汇总 | 一致 |")
	L.append("|---|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in res["cases"]:
		var g: Dictionary = r["got"]
		var w: Dictionary = r["want"]
		L.append("| %s | %s | %+d%% | %s | %d → %s | %s | %s | %s | 最终 %s / 生命 %s | %s |" % [r["name"], g["seen_pending"] / one, int(g["percent"] * 100 / StatMath.ONE), g["flat"] / one,
			w["inverts"], g["inverted"], g["cancelled"], g["final"] / one, g["hp_delta"] / one, w["final"] / one, w["hp_delta"] / one, "✓" if r["ok"] else "✗"])
		if not r["ok"]:
			bad += 1
	L.append("")
	for k in ["two", "outside", "routes"]:
		var r: Dictionary = res[k]
		L.append("## %s %s" % [{"two": "连续两包（火包带反转 / 取消 / +50%，之后两包物理）", "outside": "包外调用", "routes": "途径"}[k], "✓" if r["ok"] else "✗"])
		L.append("")
		L.append("```")
		L.append(JSON.stringify(r, "  "))
		L.append("```")
		L.append("")
		if not r["ok"]:
			bad += 1
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
