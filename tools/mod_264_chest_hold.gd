## MOD-264：宝箱长按的逐步记录（原 LockHold + Mod264Hold；每组只改一项：帧长、松手时机、回退倍速、输入路数、离开）。
##
##     godot --headless --path . --script res://tools/mod_264_chest_hold.gd -- --out [out.md]
extends SceneTree


func _row(name: String, h: Mod264Hold, calls: int) -> String:
	var l := h.look()
	var trail: PackedStringArray = []
	for e in h.events:
		trail.append("%.2f %s→%s %.2f" % [float(e["t"]), String(e["what"]), String(e["state"]), float(e["progress"])])
	return "| %s | %s | %.3f | %d | %d | %d | %.3f | %s | %s | %s |" % [name, String(l["state"]), float(l["progress"]), int(l["signals"]), int(l["handed"]), calls,
		float(l["overshoot"]), "能" if bool(l["can_leave"]) else "不能", "无差" if h.check().is_empty() else "；".join(h.check()), "<br>".join(trail)]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-264 宝箱长按、松手回退与离开资格", "", "原 LockHold（1 秒走满、松手 2 倍速回退，除非另写）。原开箱入口用计数替身。工具：`tools/mod_264_chest_hold.gd`。", "",
		"| 组 | 末态 | 进度 | 信号 | 交回 | 原入口调用 | 多出秒数 | 能走 | 对账 | 逐步（秒 动作→状态 进度） |", "| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var cases := {
		"A 60 帧按满": func(h: Mod264Hold) -> void:
			h.press()
			h.run_for(1.2, 1.0 / 60.0),
		"B 4 帧（0.3 秒一帧）": func(h: Mod264Hold) -> void:
			h.press()
			h.run_for(1.5, 0.3),
		"C 一步 5 秒": func(h: Mod264Hold) -> void:
			h.press()
			h.step(5.0),
		"D 按 0.5 → 松 0.1 → 再按 0.8": func(h: Mod264Hold) -> void:
			h.press()
			h.step(0.5)
			h.release()
			h.step(0.1)
			h.press()
			h.step(0.8),
		"E 按 0.4 → 松 0.3（回到零）": func(h: Mod264Hold) -> void:
			h.press()
			h.step(0.4)
			h.release()
			h.step(0.3),
		"F 鼠标 + 确认键，先松鼠标": func(h: Mod264Hold) -> void:
			h.press(false)
			h.press(true)
			h.press(false)
			h.step(0.3)
			h.release(false)
			h.step(0.3)
			h.release(true)
			h.step(0.1),
		"G 按着想走 → 松手 → 走": func(h: Mod264Hold) -> void:
			h.press()
			h.step(0.8)
			h.leave()
			h.release()
			h.leave()
			h.press()
			h.step(1.0),
	}
	for k in cases:
		var box := {"n": 0}
		var h := Mod264Hold.new(1.0, 2.0, null, func(_n: MapNode) -> bool:
			box["n"] = int(box["n"]) + 1
			return true)
		(cases[k] as Callable).call(h)
		lines.append(_row(k, h, int(box["n"])))
	var zbox := {"n": 0}
	var z := Mod264Hold.new(1.0, 0.0, null, func(_n: MapNode) -> bool:
		zbox["n"] = int(zbox["n"]) + 1
		return true)
	z.press()
	z.step(0.9)
	z.release()
	lines.append(_row("H 零回退：按 0.9 → 松", z, int(zbox["n"])))
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
