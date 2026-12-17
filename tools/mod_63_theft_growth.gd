## MOD-63 证据表：E1 真实偷取后，card.keep × rest.refill 四组合的逐步余量 / 上限与账本请求数。
## 用法：godot --headless --path . --script res://tools/mod_63_theft_growth.gd [-- --out 路径]
## 选单或账本配套不在只打印原因。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_casework.gd")


func _lc(s: Dictionary) -> String:
	return "%d/%d" % [int(s["s50"]["ledger"]["left"]), int(s["s50"]["ledger"]["cap"])]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	var out_path := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var lines: Array[String] = []
	if not Mod63Keys.present():
		lines.append(Mod63Growth.X_ABSENT)
	else:
		lines.append("| card.keep | rest.refill | 开局 | 首手掷 / 付 | 取 | 偷后 | 升级供选有留一手 | 选留一手 | 休息 | 账本偷取请求 |")
		lines.append("|---|---|---|---|---|---|---|---|---|---|")
		for keep_on in [true, false]:
			for rest_on in [true, false]:
				var raw := {}
				if not keep_on:
					raw["card.keep"] = false
				if not rest_on:
					raw["rest.refill"] = false
				var cfg := Mod57Config.from(raw)
				var s: Dictionary = Mod57Menu.open("slot1", "trip1", cfg, ["case_mark", "case_mark"], true, true, 1, T.seed_for_roll(89))["state"]
				var s0 := _lc(s)
				var r := Mod63Growth.go(s, cfg, Mod63Growth.look(s, cfg, "steal", "h1"), "h1")
				s = Mod63Growth.tidied(Mod63Growth.take(r["state"], 1, 13)["state"])["state"]
				var s1 := _lc(s)
				var o := Mod63Growth.offer(s, cfg, "uB")
				var k := Mod63Growth.pick(o["state"], cfg, "uB", "keep", "pB")
				s = k["state"] if bool(k["ok"]) else o["state"]
				var s2 := _lc(s)
				s = Mod63Growth.rest(s, cfg, "r1")["state"]
				lines.append("| %s | %s | %s | %d / %d | 13 | %s | %s | %s | %s | %d |" % [str(keep_on), str(rest_on), s0, int(r["res"]["roll"]), int(r["res"]["pay"]),
					s1, "是" if (o["res"]["offer"] as Array).has("keep") else "否", s2 if bool(k["ok"]) else "拒 " + String(k["why"]), _lc(s),
					int(Mod63Growth.facts(s)["acts"].get("steal", 0))])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		if fa != null:
			fa.store_string(text + "\n")
	quit(0)
