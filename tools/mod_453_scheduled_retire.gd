## MOD-453 证据：godot --headless --path . --script res://tools/mod_453_scheduled_retire.gd -- --out <md>
extends SceneTree


static func _seq(a: Array) -> String:
	var parts: PackedStringArray = []
	for x: Array in a:
		parts.append("%s s%d %s#%d" % [float(x[0]) / float(StatMath.ONE), int(x[1]), x[2], int(x[3])])
	return "<br>".join(parts) if not parts.is_empty() else "（无）"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var res := Mod453Sched.look(Mod453Config.from({}))
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-453 同刻定时规则的顺序与失效条目（工具 tools/mod_453_scheduled_retire.gd 生成）")
	L.append("")
	L.append("每件道具与每个 buff 都带一条冷却型自发规则：耗 1 耐力、对对手 1 点固定伤害。原 _next_instant / _resolve_instant 逐刻推进到 %s 秒；出手序列写作「时刻 方 标签#次序键」。" % Mod453Sched.HORIZON)
	L.append("")
	L.append("| 情形 | 原出手序列 | 推算 | 同键并列 | 付费 原 / 推算 | 对手挨打次数 | 剩余条目 | 一致 |")
	L.append("|---|---|---|---|---|---|---|---|")
	for r: Dictionary in res["rows"]:
		L.append("| %s | %s | %s | %d | %s / %s | %s | %d | %s |" % [r["name"], _seq(r["got"]), _seq(r["want"]), int(r["ties"]),
			str(r["paid"]), str(r["want_paid"]), str(r["hits"]), int(r["heap"]), "✓" if r["ok"] else "✗"])
		if not r["ok"]:
			bad += 1
	L.append("")
	var rows: Array = res["rows"]
	L.append("- 提前净化：施加后堆里 %d 条，净化那一刻 %d 条（旧条目不摘，惰性丢弃）" % [int(rows[1]["heap_after_apply"]), int(rows[1]["heap_at_cut"])])
	L.append("- 恰在到期：时长 1 秒的到期时刻 %s；多一个最小单位的到期时刻 %s" % [rows[2]["expires_at"], rows[3]["expires_at"]])
	L.append("- 同 ID 重挂：旧实例的就绪时刻停在 %s，不在表里 = %s；新实例在表里 = %s" % [rows[4]["old_ready"], str(not bool(rows[4]["old_owned"])), str(rows[4]["new_owned"])])
	L.append("- 次序键重号：%s；Y 与 Z 同号 = %s" % [str(rows[5]["orders"]), str(rows[5]["dup"])])
	var p: Dictionary = res["push"]
	L.append("- %s 改变入堆次序（四条键各不同，24 种入堆次序）：弹出次序只有 %s（推算 %s）" % ["✓" if p["ok"] else "✗", str(p["distinct"]), p["want"]])
	L.append("- 同时刻同次序键的条目按入堆次序弹出的种类：%d 种（见下）" % int(p["tie_distinct"]))
	for k: String in p["tie_orders"]:
		L.append("  - %s" % k)
	if not p["ok"]:
		bad += 1
	var e: Dictionary = res["empty"]
	L.append("- %s 空堆：取顶 %d、弹出 %s、条数 %d；没有规则的双方下一刻 %d；只剩一条被净化的条目：推进到 %s、之后 %d 条、再下一刻 %d、出手 %s" % [
		"✓" if e["ok"] else "✗", int(e["peek"]), str(e["pop"]), int(e["size"]), int(e["bare_next"]), e["only_step"], int(e["only_after"]), int(e["only_next"]), str(e["only_fires"])])
	if not e["ok"]:
		bad += 1
	L.append("")
	L.append("不符 %d 项" % bad)
	var text := "\n".join(L) + "\n"
	if out != "":
		FileAccess.open(out, FileAccess.WRITE).store_string(text)
	else:
		print(text)
	quit(0 if bad == 0 else 1)
