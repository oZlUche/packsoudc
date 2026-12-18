## MOD-60 逃跑去向交同一趟账本的对照表（L2-16 演练与账本真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_60_escape_ledger.gd -- --table
## 需要账本（#1859）与 MOD-30（#1856）临时配测在场；不在时只打一行说明，退出 1。
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const A := preload("res://core/run/mod_60/mod60_escape_ledger.gd")
const M := preload("res://core/run/mod_48/mod48_escape_menu.gd")
const K26 := preload("res://core/run/mod_26/mod26_chaos_keys.gd")

const SEED := 20261760


func run() -> void:
	if not A.present():
		print("账本或 MOD-30 不在（#1859、#1856 临时配测），不出表")
		finish(1)
		return
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _one_cell() -> String:
	for k in P07EscapeOddsPractice.loot_keys():
		if int(P07EscapeOddsPractice.loot_row(String(k))["cells"]) == 1:
			return String(k)
	return ""


static func _open(esc: bool = true, chaos: bool = true, o: Dictionary = {}) -> Mod60EscapeLedger:
	return A.open(M.config30({} if esc else {"action.escape": false}), K26.resolve({} if chaos else {K26.KEY: false}), o)


static func _stolen(a: Mod60EscapeLedger) -> Mod60EscapeLedger:
	a.m.p.pay_probe(1)
	a.steal(_one_cell())
	a.take()
	return a


static func _line(tag: String, a: Mod60EscapeLedger, id: String, r: Dictionary) -> String:
	return "| %s | %s | %s | %s | %s | %d | %d | %d | %d | %d | %d |" % [tag, id, "是" if bool(r["ok"]) else String(r["why"]),
		String(r["go"]), String(r["outcome"]), int(r["roll"]), int(a.s["left"]), a.m.p.left, int(a.s["spent"]),
		int(a.s["first_spend_up"]), a.judged]


static func table() -> String:
	var lines: Array[String] = ["## 去向与扣次（账本与演练余次）", "",
		"| 情形 | 行动 | 成否 | 去向 | 账本结果 | 取样 | 账本余 | 演练余 | 已花 | 首次实付 | 判定数 |",
		"|---|---|---|---|---|---|---|---|---|---|---|"]
	var a := _open()
	lines.append(_line("3/3 未偷", a, "free", a.submit(a.ticket("free"))))
	a = _stolen(_open())
	var lg: Variant = load(A.LEDGER)
	lines.append("| 实偷整理后余 2 | free | 不列（账本 %s） |  |  | -1 | %d | %d | %d | %d | %d |" % [String(lg.why_not(a.s, "free")),
		int(a.s["left"]), a.m.p.left, int(a.s["spent"]), int(a.s["first_spend_up"]), a.judged])
	lines.append(_line("实偷整理后余 2", a, "slip", a.submit(a.ticket("slip"))))
	a = _stolen(_open())
	a.s["left"] = 0
	a.m.p.left = 0
	lines.append(_line("余 0", a, "slip", a.submit({"id": "slip", "lreq": "x", "enc60": 1, "ver": int(a.s["ver"])})))
	lines.append(_line("余 0", a, "fight", a.submit(a.ticket("fight"))))
	for sd in [222, 122]:
		a = _stolen(_open(true, true, {"seed": sd}))
		lines.append(_line("85%% 种子 %d" % sd, a, "chaos", a.submit(a.ticket("chaos"))))
	a = _open(true, true, {"role": "other"})
	lines.append(_line("其他角色", a, "flee", a.submit(a.ticket("flee"))))
	lines.append_array(["", "## 两键交叉（已偷一件）", "", "| 逃跑键 | 趁乱键 | 选单（原因） |", "|---|---|---|"])
	for esc in [true, false]:
		for chaos in [true, false]:
			var b := _stolen(_open(esc, chaos))
			var cells: Array = b.rows().map(func(r): return String(r["id"]) + ("" if String(r["why"]) == "" else "（%s）" % String(r["why"])))
			lines.append("| %s | %s | %s |" % ["开" if esc else "关", "开" if chaos else "关", " · ".join(cells)])
	lines.append_array(["", "## 写失败重试与读回改键重放（种子 122，已偷一件）", "",
		"| 步骤 | 行动 | 成否 | 去向 | 账本结果 | 取样 | 账本余 | 演练余 | 已花 | 首次实付 | 判定数 | 重放 | 结清数 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|"])
	for id in ["slip", "chaos"]:
		a = _stolen(_open(true, true, {"seed": 122}))
		var tk := a.ticket(id)
		var w := a.submit(tk, false)
		lines.append(_line("写失败", a, id, w) + " - | %d |" % a.settles)
		var r := a.submit(tk)
		lines.append(_line("重发", a, id, r) + " %s | %d |" % [str(r["replay"]), a.settles])
		a.settle()
		var d := A.from_dict(A.from_dict(a.to_dict(), M.config30({"action.escape": false}), K26.resolve({K26.KEY: false})).to_dict(),
			M.config30({"action.escape": false}), K26.resolve({K26.KEY: false}))
		var again := d.submit(tk)
		var st := d.settle()
		lines.append(_line("两轮读回、两键关后重放", d, id, again) + " %s | %d（再结清：%s） |" % [str(again["replay"]), d.settles, String(st["why"])])
	return "\n".join(lines)
