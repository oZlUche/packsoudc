## MOD-272 跨场体力变动对照表（真 Vitality；真局休息点）：
##     godot --headless --path . --script res://tools/mod_272_vitality_ledger.gd -- --table
## 退出 0 = 表写完了，每行的原信号次数和差额都和原对象对得上，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_272/mod272_vitality_ledger.gd")
const SEED := 20262720

static var all_ok := true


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
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对原信号 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


const HEAD := ["| 情形 | 操作 | 原因 | 请求 | 实际 | 体力 前 → 后 | 上限 前 → 后 | 补满 / 空格 / 截掉 | 原信号（差额） | 耗尽 |",
	"|---|---|---|---|---|---|---|---|---|---|"]


static func _row(name: String, r: Dictionary) -> String:
	return "| %s | %s | %s | %s | %d | %d → %d | %d → %d | %d / %d / %d | %s | %s |" % [name, r["op"], r["reason"],
		"—" if r["requested"] == null else str(r["requested"]), int(r["actual"]), int(r["before"]), int(r["after"]),
		int(r["max_before"]), int(r["max_after"]), int(r["filled"]), int(r["empty_added"]), int(r["truncated"]),
		("发（%d）" % int(r["signal_delta"])) if bool(r["signal"]) else "不发", "是" if bool(r["depleted"]) else ""]


static func _case(rows: Array[String], name: String, v: Vitality, steps: Callable) -> void:
	var seen: Array = []
	v.changed.connect(func(_c: int, _m: int, d: int, _r: StringName): seen.append(d))
	var l := Q.attach(v)
	steps.call(l, v)
	var n := 0
	for r in l.rows:
		rows.append(_row(name if n == 0 else "", r))
		n += 1
	var from_rows := l.rows.filter(func(r): return bool(r["signal"])).map(func(r): return int(r["signal_delta"]))
	all_ok = all_ok and from_rows == seen and l.signals == seen.size()
	l.detach()


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = []
	rows.append_array(HEAD)
	_case(rows, "只剩 1 点", Vitality.new(5, 1), func(l, _v):
		l.spend(3, &"battle_lost")
		l.spend(1, &"flee")
		l.restore(5, &"rest")
		l.restore(2, &"rest"))
	_case(rows, "上限变动（5 / 4 起）", Vitality.new(5, 4), func(l, _v):
		l.set_max(3, &"curse")
		l.set_max(5, &"level_card", false)
		l.set_max(7, &"level_card", true)
		l.set_max(7, &"same"))
	_case(rows, "零上限", Vitality.new(0), func(l, _v):
		l.spend(1, &"battle_lost")
		l.restore(1, &"rest")
		l.set_max(2, &"grow", true))
	_case(rows, "别的调用方直接动（5 / 5 起）", Vitality.new(5, 5), func(_l, v):
		v.spend(2, &"smite")
		v.set_max(6, &"level_card", false)
		v.restore(9, &"altar"))
	var saved := Vitality.new(5, 2)
	var back := Vitality.from_dict(saved.to_dict())
	var heard: Array = []
	back.changed.connect(func(_c: int, _m: int, d: int, _r: StringName): heard.append(d))
	rows.append_array(["", "读档：%d / %d → 读回 %d / %d，读回时原信号 %d 次（不重放）。" % [saved.current, saved.maximum, back.current, back.maximum, heard.size()]])
	all_ok = all_ok and heard.is_empty()
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
