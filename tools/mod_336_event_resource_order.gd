## MOD-336：真实一局（free_mode，出生点旁事件点）挂原事件与合成序列，正式 choose 逐笔列流水、detail 净额、信号时序、战败；再列直接调用后果。
##
##     godot --headless --path . --script res://tools/mod_336_event_resource_order.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_336_order.gd")


static func _flows(a: Array) -> String:
	var p: PackedStringArray = []
	for e in a:
		p.append("%s %+d→%d" % ["钱" if e["sig"] == "wallet" else "体", int(e["delta"]), int(e["after"])])
	return "、".join(p) if not p.is_empty() else "—"


static func _row(name: String, r: Dictionary) -> String:
	var d: Dictionary = r["detail"]
	return "| %s | %d / %d | %s | %s | %s | %s | %d / %d | %s | %s | %s |" % [name, int(r["before"]["balance"]), int(r["before"]["vit"]),
		"拒（挂起原样）" if r["refused"] and r["pending_kept"] else ("拒" if r["refused"] else "选"), _flows(r["event_flows"]), _flows(r["wait_flows"]),
		"money %d · spent %d · restored %d · waited %d" % [int(d.get("money", 0)), int(d.get("spent", 0)), int(d.get("restored", 0)), int(d.get("waited", 0))] if not r["refused"] else "—",
		int(r["after"]["balance"]), int(r["after"]["vit"]), " → ".join(PackedStringArray(r["order"])) if not (r["order"] as Array).is_empty() else "—",
		"、".join(PackedStringArray(r["defeat_reasons"])) if not (r["defeat_reasons"] as Array).is_empty() else "—",
		"无差" if r["diff"].is_empty() and r["defeat_ok"] else "差：" + str(r["diff"])]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var lines: PackedStringArray = ["# MOD-336 同一事件多笔收付与体力耗尽判定", "",
		"free_mode 开局，出生点旁事件点挂事件，原 `NodeEvents.choose` 正式选择。工具：`tools/mod_336_event_resource_order.gd`。", "",
		"## 正式选择", "",
		"| 例 | 选前 钱 / 体 | 结果 | 耗时前流水 | 耗时后流水 | detail | 选后 钱 / 体 | 信号时序 | 战败信号 | 对照 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var ero := ErodeSpendVitality.new()
	ero.amount = 99
	var cases := [
		["陌生人「给他」余额 9", &"event_stranger", 0, [], 9, 0, null],
		["陌生人「给他」余额 10（刚好够）", &"event_stranger", 0, [], 10, 0, null],
		["担架「付钱快速处理」体 -2", &"event_field_stretcher", 1, [], 40, 2, null],
		["担架「坐下处理」耗时 2，体 -2", &"event_field_stretcher", 0, [], 40, 2, null],
		["藏物「撬开」", &"event_cache", 0, [], 0, 0, null],
		["合成 先收 10 后付 15，余额 8", &"", 0, [T._money(10), T._money(-15)], 8, 0, null],
		["合成 先付 15 后收 10，余额 8", &"", 0, [T._money(-15), T._money(10)], 8, 0, null],
		["合成 扣 99 再回 1", &"", 0, [T._spend(99), T._rest(1)], 0, 0, null],
		["合成 扣 99", &"", 0, [T._spend(99)], 0, 0, null],
		["合成 满额回 3", &"", 0, [T._rest(3)], 0, 0, null],
		["合成 扣 2 回 5", &"", 0, [T._spend(2), T._rest(5)], 0, 0, null],
		["合成 只耗时 30（侵蚀每次扣 99）", &"", 0, [T._wait(30)], 0, 0, T.E._difficulty(3, 1, 0, [ero])]]
	for k in cases:
		var s: RunState = T._at(c, k[1]) if k[1] != &"" else T._synth(c, k[3], [], k[6])
		if s == null:
			lines.append("| %s | 没找到点 |  |  |  |  |  |  |  |  |" % k[0])
			continue
		s.wallet.balance = int(k[4])
		if int(k[5]) > 0:
			s.vitality.spend(int(k[5]))
		lines.append(_row(String(k[0]), Mod336Order.choose(s, int(k[2]))))
	lines.append_array(["", "## 直接调用后果（不经 choose：不发 event_resolved、不耗时、不判败）", "",
		"| 序列 | 起 钱 / 体 | detail | 流水 | 记下的耗时 | 体力 0 |", "| --- | --- | --- | --- | --- | --- |"])
	var w := Wallet.new(8)
	var v := Vitality.new(5)
	var r := Mod336Order.direct([T._money(-15), T._money(10), T._spend(9), T._wait(2)], w, v)
	lines.append("| 付 15 · 收 10 · 扣 9 · 耗时 2 | 8 / 5 | %s | %s | %d | %s |" % [str(r["detail"]), str(r["flows"]), int(r["wait_pending"]), "是" if r["depleted"] else "否"])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
