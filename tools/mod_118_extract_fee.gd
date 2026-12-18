## MOD-118：撤离收费场景表（free_mode 种子 7，真实 RunState）：每个场景的预览、结果、钱包前后、扣款流水与结束次数。
##
##     godot --headless --path . --script res://tools/mod_118_extract_fee.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_118_extract_fee.gd")
const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_118/mod118_extract.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


## 一个场景：[名字, 配置, 点, 钱, 报价后的时钟（-1 不动）, 报价前的时钟]
static func _row(c: Dictionary, label: String, raw: Dictionary, at: int, coins: int, clock_after: int, clock_before: int) -> String:
	var rs := T._run(c, raw)
	T._at(rs, at, coins)
	if clock_before >= 0:
		rs.travel.clock.total = clock_before
	var desk := M.new(rs, "S1")
	var q := desk.look()
	if clock_after >= 0:
		rs.travel.clock.total = clock_after
	var r := desk.go(q, "r1")
	var rc: Dictionary = r["receipt"]
	return "| %s | %d | %d | %d | %s | %s | %s | %d | `%s` | %d |" % [label, at, int(q["fee"]), int(q["closes_at"]), q["why"] if q["why"] != "" else "-",
		r["ok"], r["why"] if r["why"] != "" else "-", rs.wallet.balance, JSON.stringify(rc.get("spent", [])), (rc.get("ends", []) as Array).size()]


static func table() -> String:
	var c := T06._content()
	var lines: Array[String] = ["## extract scenes (free_mode seed %d)" % T.SEED, "",
		"| case | node | fee | closes at | quote | ok | why | wallet after | spent | ends |", "|---|---|---|---|---|---|---|---|---|---|"]
	lines.append(_row(c, "paid, exact coins", {}, T.PAID, 50, -1, -1))
	lines.append(_row(c, "paid, one short", {}, T.PAID, 49, -1, -1))
	lines.append(_row(c, "free", {}, T.FREE, 0, -1, -1))
	lines.append(_row(c, "free, closes after quote", {}, T.FREE, 0, 30, 29))
	lines.append(_row(c, "free, countdown off", {"map.countdown": false}, T.FREE, 0, 59, 0))
	lines.append(_row(c, "paid point, paid extract off", {"map.paid_extract": false}, T.PAID, 0, -1, -1))
	lines.append(_row(c, "closing point, paid extract off", {"map.paid_extract": false}, T.FREE, 0, -1, 30))
	return "\n".join(lines) + "\n"
