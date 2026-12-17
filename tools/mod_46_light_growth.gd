## MOD-46 升级持牌到轻步开场的对照表（MOD-31 升级 + T24 背包真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_46_light_growth.gd -- --table
## 需要 MOD-31 与原账本（#1859 临时配测）在场；不在时只打一行说明，退出 1。
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const G := preload("res://core/run/mod_46/mod46_light_growth.gd")
const K := preload("res://core/run/mod_33/mod33_dodge_keys.gd")

const SEED := 20261746


func run() -> void:
	if not G.present():
		print("MOD-31 / 原账本不在（#1859 临时配测），不出表")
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


static func _keys(h: bool, l: bool) -> Dictionary:
	return K.resolve({K.HIDE_KEY: h, K.LIGHT_KEY: l})


static func _cfg(offer: bool) -> Variant:
	return G.config31({} if offer else {"card.light_step": false})


static func _grow(s0: Dictionary, n: int, tag: String) -> Dictionary:
	var s: Dictionary = s0
	for i in n:
		var id := "%s%d" % [tag, i]
		s = G.open_up(s, _cfg(true), id)["state"]
		s = G.pick(s, _cfg(true), id, G.CARD, "req:" + id)["state"]
	return s


static func _yn(b: bool) -> String:
	return "是" if b else "否"


static func table() -> String:
	var on := _keys(true, true)
	var base: Dictionary = G.swap_light(G.fresh("run1", "trip1"))["state"]
	var lines: Array[String] = ["## 份数成长（换轻、持躲藏，三键全开）", "", "| 实持份数 | 还供选 | 常驻 | 层数 | 开场 | T24 固定四份对照 |", "|---|---|---|---|---|---|"]
	for n in [0, 1, 3, 4, 7]:
		var s := _grow(base, n, "u")
		var st := G.start(on, s)
		var offered := (G.open_up(s, _cfg(true), "peek")["res"]["offer"] as Array).has(G.CARD)
		lines.append("| %d | %s | %d | %d | %d%% | %d%% |" % [n, _yn(offered), int(st["hide"]), int(st["layers"]), int(st["pct"]),
			int(G.compare(on, s)["pct"])])
	lines.append_array(["", "## 三键八组（从三份再开一次升级、选轻步）", "",
		"| card.light_step | dodge.light_step | dodge.hide | 供选 | 选牌 | 份数 | 常驻 | 层数 | 开场 |", "|---|---|---|---|---|---|---|---|---|"])
	var s3 := _grow(base, 3, "u")
	for offer in [true, false]:
		for light in [true, false]:
			for hide in [true, false]:
				var o := G.open_up(s3, _cfg(offer), "k")
				var p := G.pick(o["state"], _cfg(offer), "k", G.CARD, "rk")
				var after: Dictionary = p["state"] if bool(p["ok"]) else o["state"]
				var st := G.start(_keys(hide, light), after)
				lines.append("| %s | %s | %s | %s | %s | %d | %d | %d | %d%% |" % [_yn(offer), _yn(light), _yn(hide),
					_yn((o["res"]["offer"] as Array).has(G.CARD)), "成交" if bool(p["ok"]) else String(p["why"]), G.copies(after),
					int(st["hide"]), int(st["layers"]), int(st["pct"])])
	lines.append_array(["", "## 掷 0 后下一击（四份、换轻）", "", "| 开局 | 开场 | 闪过 | 层前 | 层后 | 下一击 |", "|---|---|---|---|---|---|"])
	var s4 := _grow(base, 4, "u")
	for row in [["全开", on], ["只关轻步效果", _keys(true, false)], ["只关躲藏", _keys(false, true)]]:
		var res: Dictionary = row[1]
		var lk: Dictionary = G.confirm(res, s4, G.ticket(res, s4))["state"]
		var rec: Dictionary = G.hit(lk, "foe1", 0, 6)["res"]
		lines.append("| %s | %d%% | %s | %d | %d | %d%% |" % [row[0], int(rec["pct"]), _yn(bool(rec["dodged"])), int(rec["layers_before"]),
			int(rec["layers_after"]), int(rec["next"])])
	lines.append_array(["", "## 旧单（三份时开的单）", "", "| 情形 | 结果 |", "|---|---|"])
	var tk := G.ticket(on, s3)
	var cases: Array = [["换回重件", G.swap_light(s3)["state"], on], ["换趟", G.new_trip(s3, "trip2")["state"], on],
		["再拿一份", _grow(s3, 1, "x"), on], ["关轻步效果", s3, _keys(true, false)], ["关躲藏", s3, _keys(false, true)],
		["只关供选", G.open_up(s3, _cfg(false), "y")["state"], on], ["原样", s3, on]]
	for c in cases:
		var r := G.confirm(c[2], c[1], tk)
		lines.append("| %s | %s |" % [c[0], "通过" if bool(r["ok"]) else String(r["why"])])
	lines.append_array(["", "## 开战后", "", "| 步骤 | 结果 |", "|---|---|"])
	var f1: Dictionary = G.confirm(on, s3, tk)["state"]
	var mid := _grow(f1, 1, "mid")
	var h := G.hit(mid, "f1", 99, 3)
	lines.append("| 第一场锁定后再拿一份（实持 %d） | 本场下一击仍 %d%% |" % [G.copies(mid), int(h["res"]["pct"])])
	lines.append("| 逐击后账本 | %s |" % ("未变" if h["state"]["ledger"] == mid["ledger"] else "有变"))
	var nx: Dictionary = G.end_fight(h["state"])["state"]
	lines.append("| 第二场重读 | %d%% |" % int(G.ticket(on, nx)["pct"]))
	return "\n".join(lines)
