## MOD-195 出发预设报价与实扣对照表（真 GameFlow.begin，真预设表；隔离局外 / 局档）：
##     godot --headless --path . --script res://tools/mod_195_preset_pay.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时档用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_195/mod195_preset_pay.gd")
const T := preload("res://tests/run/test_mod_195_preset_pay.gd")
const S := preload("res://tests/run/flow_support.gd")
const SEED := 20261895


func run() -> void:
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


static func _row(name: String, f: GameFlow, r: Dictionary, funds0: int) -> String:
	var tk: Dictionary = (r.get("quote", {}) as Dictionary).get("ticket", {})
	var rc: Dictionary = r.get("receipt", {})
	return "| %s | %s | %s | %s | %s | %s | %d | %s |" % [name, String(tk.get("kind", "")), str(tk.get("price", "")), str(tk.get("cash", "")),
		String(r.get("why", "")) if not bool(r.get("ok", false)) else ("重放" if bool(r.get("replayed", false)) else "出发"),
		str(rc.get("paid", "")), funds0 - f.meta.funds, "对上" if bool(r.get("ok", false)) and Q.matches(tk, rc) else "-"]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 情形 | 档 | 价钱 | 带现金 | 结果 | 回执扣款 | 局外少了 | 核对 |", "|---|---|---|---|---|---|---|---|"]
	var f := T.flow("tool_free")
	rows.append(_row("免费", f, T.go(f, T.first_of(f, T.ch(f), LoadoutDef.TIER_FREE)), 5000))
	S.cleanup(T.PREFIX + "tool_free")
	f = T.flow("tool_self")
	rows.append(_row("自备带 200", f, T.go(f, null, 200), 5000))
	S.cleanup(T.PREFIX + "tool_self")
	f = T.flow("tool_paid")
	var paid := T.first_of(f, T.ch(f), LoadoutDef.TIER_PAID)
	var price := f.preset_price(paid)
	f.meta.funds = price - 1
	var g: Mod195PresetPay = Q.new(f)
	rows.append(_row("收费差 1", f, {"quote": g.quote(T.ch(f), paid), "why": g.quote(T.ch(f), paid)["why"]}, price - 1))
	f.meta.funds = price
	var r := T.go(f, paid, 50)
	rows.append(_row("收费恰够、想带 50", f, r, price))
	rows.append(_row("同一请求再出发", f, (r["g"] as Mod195PresetPay).confirm(T.ch(f), paid, r["quote"]["ticket"], {"seed": 7}, "r1").merged({"quote": r["quote"]}), price))
	S.cleanup(T.PREFIX + "tool_paid")
	f = T.flow("tool_adv")
	var adv := T.first_of(f, T.ch(f), LoadoutDef.TIER_ADVANCED)
	g = Q.new(f)
	rows.append(_row("高级缺券", f, {"quote": g.quote(T.ch(f), adv), "why": g.quote(T.ch(f), adv)["why"]}, 5000))
	f.meta.add_ticket(adv.ticket, 1)
	rows.append(_row("高级有券", f, T.go(f, adv), 5000))
	S.cleanup(T.PREFIX + "tool_adv")
	f = T.flow("tool_fail")
	paid = T.first_of(f, T.ch(f), LoadoutDef.TIER_PAID)
	g = Q.new(f)
	var q := g.quote(T.ch(f), paid, 100)
	var held := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.save_path))
	DirAccess.make_dir_recursive_absolute(held)
	rows.append(_row("局档写不进", f, g.confirm(T.ch(f), paid, q["ticket"], {"seed": 7}, "x").merged({"quote": q}), 5000))
	DirAccess.remove_absolute(held)
	rows.append(_row("拿掉阻碍再来", f, g.confirm(T.ch(f), paid, q["ticket"], {"seed": 7}, "x").merged({"quote": q}), 5000))
	S.cleanup(T.PREFIX + "tool_fail")
	f = T.flow("tool_orig")
	paid = T.first_of(f, T.ch(f), LoadoutDef.TIER_PAID)
	var started := f.begin(T.ch(f), paid, 7, [] as Array[int], null, [], null, &"", 0, -1, 0, 1, &"", paid)
	rows.append("| 原 begin 传价 1 | paid | %d | 0 | %s | - | %d | 未核 |" % [f.preset_price(paid), "出发" if started != null else "否", 5000 - f.meta.funds])
	S.cleanup(T.PREFIX + "tool_orig")
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
