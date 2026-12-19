## MOD-461 证据：godot --headless --path . --script res://tools/mod_461_layout_isolation.gd -- --out <md>
extends SceneTree


static func _rev(v: Dictionary) -> String:
	var keys: Array = (v["index"]["rev"] as Dictionary).keys()
	keys.sort()
	var parts: PackedStringArray = []
	for k: int in keys:
		parts.append("%d@%s" % [k, ",".join((v["index"]["rev"][k] as Array).map(func(c: Vector2i) -> String: return "(%d,%d)" % [c.x, c.y]))])
	return " ".join(parts)


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var r := Mod461Copy.look(Mod461Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-461 网格试摆副本与原件的独立性（工具 tools/mod_461_layout_isolation.gd 生成）")
	L.append("")
	L.append("原盘 5×3 要包，(4,2) 禁用；包 %d、%d 各 2×2；X=%d 单格锁着、state 有嵌套数组与字典；Y=%d 横两格；Z=%d 单格。副本一、副本二 = 原盘 layout_copy；再复制 = 副本一 layout_copy。" % [Mod461Copy.BAG_A, Mod461Copy.BAG_C, Mod461Copy.X_UID, Mod461Copy.Y_UID, Mod461Copy.Z_UID])
	L.append("第一轮只改副本一（移除 Z、X 挪到 (1,0)、改嵌套数组与字典、解锁、多禁 (4,0)、准入标签加一个）；第二轮换方向改原盘（X 到 (0,1)）与再复制（X 到 (1,1)）。")
	L.append("")
	L.append("| 盘 | 复制后 物品@格 | 第一轮后 | 第二轮后 | 置入序号（盘）三轮 | X 锁 三轮 | 正反索引 三轮 | 信号 一轮 / 二轮 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for i in 4:
		var b: Dictionary = r["base"][i]
		var a: Dictionary = r["r1"][i]
		var c: Dictionary = r["r2"][i]
		L.append("| %s | %s | %s | %s | %d / %d / %d | %s / %s / %s | %s / %s / %s | %s / %s |" % [Mod461Copy.NAMES[i], _rev(b), _rev(a), _rev(c),
			int(b["seq"]["board"]), int(a["seq"]["board"]), int(c["seq"]["board"]), str(b["locked"]), str(a["locked"]), str(c["locked"]),
			str(b["index"]["ok"]), str(a["index"]["ok"]), str(c["index"]["ok"]), str(r["sig1"][i]), str(r["sig2"][i])])
	L.append("")
	L.append("## 共用与可变（对象身份，6 对盘）")
	L.append("")
	L.append("- 复制后：同 UID 实例同一个 %d 对、state 同一个 %d 对、嵌套容器同一个 %d 对、标签数组同一个 %d 对；定义资源共用 %d / %d；准入函数共用 %d / 6" % [
		int(r["share0"]["inst"]), int(r["share0"]["state"]), int(r["share0"]["nest"]), int(r["share0"]["tags"]), int(r["share0"]["def_shared"]), int(r["share0"]["def_pairs"]), int(r["share0"]["filter_shared"])])
	L.append("- 两轮后：同 UID 实例同一个 %d 对、state 同一个 %d 对、嵌套容器同一个 %d 对" % [int(r["share2"]["inst"]), int(r["share2"]["state"]), int(r["share2"]["nest"])])
	L.append("- 副本照抄：所选信仰 %s、生长锁 %s、全锁 %s、要包 %s；副本上除本工具的监听外没有别的信号连接（%d）" % [r["fresh"]["meta"], str(r["fresh"]["growth"]), str(r["fresh"]["lock_all"]), str(r["fresh"]["requires_bag"]), int(r["fresh"]["filter_conn"])])
	L.append("")
	L.append("## 判定")
	L.append("")
	for k: String in r["checks"]:
		L.append("- %s %s" % ["✓" if r["checks"][k] else "✗", k])
		if not r["checks"][k]:
			bad += 1
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
