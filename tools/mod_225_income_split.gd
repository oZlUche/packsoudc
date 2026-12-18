## MOD-225：进账分账对照（真实 Wallet；原入口 = Wallet.earn + bonus_pct）。
##
##     godot --headless --path . --script res://tools/mod_225_income_split.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_225_income.gd")
const I := preload("res://core/run/mod_225/mod225_income.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var out: Array[String] = ["# MOD-225 局内基础进账和额外收益分账（本层 earn vs 原 Wallet.earn，同样两只钱包，起始 10）", "",
		"提供者替身：battle 按表里的百分比，其余来源 0。", "",
		"| 来源 | 金额 | 加成 % | 开关 | 基础 | 加成 | 实增 | 本层余额 | 原入口余额 | changed（本层） | 与原 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	var cases := [[&"battle", 5, 10.0, true], [&"battle", 15, 10.0, true], [&"battle", 1, 50.0, true], [&"battle", 7, 33.333, true],
		[&"shop_sell", 10, 20.0, true], [&"battle", 10, 20.0, false], [&"battle", 0, 20.0, true], [&"battle", -3, 20.0, true]]
	for cs in cases:
		var a := Wallet.new(10)
		var b := Wallet.new(10)
		a.bonus_pct = T.provider({"battle": cs[2]}, {})
		b.bonus_pct = T.provider({"battle": cs[2]}, {})
		var cfg := Mod225Config.from({} if bool(cs[3]) else {"income.bonus": false})
		var row := I.earn(a, cfg, I.new_ledger(), int(cs[1]), cs[0])
		if bool(cs[3]):
			b.earn(int(cs[1]), cs[0])
		else:
			b.bonus_pct = Callable()     # 原入口没有停加成的开关：拆掉提供者作对照
			b.earn(int(cs[1]), cs[0])
		var sig := "—" if (row["signals"] as Array).is_empty() else str(row["signals"][0])
		out.append("| %s | %d | %s | %s | %d | %d | %d | %d | %d | %s | %s |" % [cs[0], cs[1], cs[2], "开" if bool(cs[3]) else "关", row["base"], row["bonus"], row["gain"], a.balance, b.balance, sig, "一样" if a.balance == b.balance else "不同"])
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
