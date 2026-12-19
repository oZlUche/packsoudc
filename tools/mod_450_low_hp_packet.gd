## MOD-450 证据：godot --headless --path . --script res://tools/mod_450_low_hp_packet.gd -- --out <md>
extends SceneTree


static func _f(v: int) -> String:
	return "%s" % (float(v) / float(StatMath.ONE))


static func _row(name: String, g: Dictionary, w: Dictionary, ok: bool) -> String:
	return "| %s | %d→%d | %s / %s | %s / %s | %s | %s / %s | %s / %s | %s |" % [name, int(g["from"]), int(g["to"]),
		_f(int(g["before"][g["from"]])), _f(int(g["max"][g["from"]])), _f(int(g["before"][g["to"]])), _f(int(g["max"][g["to"]])),
		"是" if w["low"] else "否", _f(int(g["percent"])), _f(int(w["percent"])), _f(int(g["taken"])), _f(int(w["taken"])), "✓" if ok else "✗"]


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod450Low.look(Mod450Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-450 低生命增伤读取的时点与归属（工具 tools/mod_450_low_hp_packet.gd 生成）")
	L.append("")
	L.append("双方上限 %d，各一件同样的「本方施加的受伤前」低生命增伤（门槛 %d%%、增伤 %d%%，个别行另注）。每包原量 %d 点物理攻击途径，无甲、无格挡、不经暴击。数值为原值（定点 ÷ 10000）。" % [Mod450Low.MAX, Mod450Low.GATE, Mod450Low.BONUS, Mod450Low.RAW])
	L.append("")
	L.append("| 情形 | 施加→承受 | 施加方生命 / 上限 | 承受方生命 / 上限 | 推算低于门槛 | 包上增量 原 / 推算 | 实扣 原 / 推算 | 一致 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for r: Dictionary in res["cases"]:
		L.append(_row(r["name"], r["got"], r["want"], r["ok"]))
		if not r["ok"]:
			bad += 1
	L.append("")
	L.append("## 时点")
	L.append("")
	L.append("| 情形 | 施加→承受 | 施加方生命 / 上限 | 承受方生命 / 上限 | 推算低于门槛 | 包上增量 原 / 推算 | 实扣 原 / 推算 | 一致 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for m: Dictionary in res["max"]:
		L.append(_row(m["name"] + " · 改前", m["first"], m["want"][0], m["ok"]))
		L.append(_row(m["name"] + " · 改后（模型当前 %s）" % _f(int(m["model_after"])), m["second"], m["want"][1], m["ok"]))
		if not m["ok"]:
			bad += 1
	var h: Dictionary = res["heal"]
	L.append(_row("治疗跨回门槛 · 治疗前 25", h["a"], h["want"][0], h["ok"]))
	L.append(_row("治疗跨回门槛 · 治疗 10 后 35", h["b"], h["want"][1], h["ok"]))
	if not h["ok"]:
		bad += 1
	var t: Dictionary = res["two"]
	L.append(_row("连续两包 · 第一包（35）", t["a"], t["want"][0], t["ok"]))
	L.append(_row("连续两包 · 对手回打 10", t["back"], t["want"][1], t["ok"]))
	L.append(_row("连续两包 · 第二包（25）", t["b"], t["want"][2], t["ok"]))
	if not t["ok"]:
		bad += 1
	L.append("")
	var o: Dictionary = res["outside"]
	L.append("- %s 包外调用：调用前无正在结算的包 = %s；结算完再调，旧包增量仍 %s" % ["✓" if o["ok"] else "✗", str(o["no_packet_before"]), _f(int(o["percent_after_late_call"]))])
	L.append("- 第一包结算后再看它的增量：%s（第二包不带）" % _f(int(t["a_percent_after"])))
	if not o["ok"]:
		bad += 1
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
