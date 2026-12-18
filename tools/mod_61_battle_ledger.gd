## MOD-61 证据表：一份账本管开战与升级。敌血 200，持 0 / 1 / 2 份乘机：普通偷袭、抢先、迎战各一场，列账本与演练余量。
## 用法：godot --headless --path . --script res://tools/mod_61_battle_ledger.gd [-- --out 路径]
## 选单（MOD-30）不在只打印原因；付款源（MOD-31 账本 / MOD-53）不在只列迎战并注明偷袭拒。
extends SceneTree


func _row(st: Dictionary, cfg: Mod56Config, n: int, act: String, rush: bool) -> String:
	var it := Mod61Battle.look(st, cfg, act, {"want_rush": rush})
	var g := Mod61Battle.go(st, cfg, it, "r1")
	var fx := Mod61Battle.facts(g["state"])
	var res: Dictionary = g["res"]
	var f: Dictionary = res.get("fight", {})
	return "| %d | %s | %s | %s | %d | %s | %s | %s | %d | %d | %s |" % [n, act, "抢先" if rush else "—", "是" if g["ok"] else String(g["why"]),
		int(res.get("cost", 0)), str(f.get("left", "—")), str(f.get("actual", "—")), str(f.get("first_wait", "—")),
		int(fx["ledger"]["left"]), int(fx["prac_left"]), JSON.stringify(fx["ledger"]["acts"])]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	var out_path := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var lines: Array[String] = []
	if not Mod61Keys.present():
		lines.append(Mod51Keys.WHY_ABSENT)
	else:
		var cfg := Mod56Config.from({})
		lines.append("| 份数 | 行动 | 方案 | 成交 | 费用 | 敌余 | 先动 | 首击乘机 | 账本余 | 演练余 | 账本记录 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|---|")
		for n in [0, 1, 2]:
			if n > 0 and not Mod61Keys.payer():
				break
			var st: Dictionary = Mod61Battle.open("slot1", "trip1", cfg)["state"]
			for k in n:
				st = Mod61Battle.offer(st, cfg, "up%d" % k)["state"]
				st = Mod61Battle.pick(st, cfg, "up%d" % k, "seize", "pk%d" % k)["state"]
			lines.append(_row(st, cfg, n, "ambush", false))
			lines.append(_row(st, cfg, n, "ambush", true))
			lines.append(_row(st, cfg, n, "fight", false))
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa != null:
			fa.store_string(text + "\n")
	quit(0)
