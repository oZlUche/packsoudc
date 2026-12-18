## MOD-62 证据表：识破份数 × 洞察 × 键，首击 40 伤与第二击的抵扣、实损。
## 用法：godot --headless --path . --script res://tools/mod_62_see_through.gd [-- --out 路径]
## 账本（MOD-31 配套）不在只打印 mod54:mod31_absent。
extends SceneTree


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	var out_path := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var lines: Array[String] = []
	if not Mod62Keys.present():
		lines.append(Mod54Keys.WHY_ABSENT)
	else:
		lines.append("| 实持 | 洞察 | combat.see_through | 生效 | 首击抵 | 首击实损 | 第二击抵 | 第二击实损 | 合计实损 |")
		lines.append("|---|---|---|---|---|---|---|---|---|")
		for n in [0, 1, 2]:
			for ins in [0, 4]:
				for raw in [{}, {"combat.see_through": false}, {"combat.see_through": "x"}]:
					var cfg := Mod62Config.from(raw)
					var st: Dictionary = Mod62See.open("slot1", "trip1", cfg)["state"]
					for k in n:
						st = Mod62See.offer(st, cfg, "u%d" % k)["state"]
						st = Mod62See.pick(st, cfg, "u%d" % k, "see_through", "p%d" % k)["state"]
					st = Mod62See.start(st, cfg, "f1", {"insight": ins})["state"]
					st = Mod62See.send(st, "f1", {"side": "foe", "id": "h1", "t": 10, "kind": "hit", "loss": 40, "roll": 99})["state"]
					st = Mod62See.send(st, "f1", {"side": "foe", "id": "h2", "t": 20, "kind": "hit", "loss": 40, "roll": 99})["state"]
					var rs: Array = st["s54"]["fights"]["f1"]["rows"]
					var f := Mod62See.fight_facts(st, "f1")
					lines.append("| %d | %d | %s | %d | %d | %d | %d | %d | %d |" % [n, ins, JSON.stringify(raw.get("combat.see_through", "缺键")),
						int(f["see"]["eff"]), int(rs[0]["absorbed"]), int(rs[0]["loss"]), int(rs[1]["absorbed"]), int(rs[1]["loss"]), int(f["lost"])])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa != null:
			fa.store_string(text + "\n")
	quit(0)
