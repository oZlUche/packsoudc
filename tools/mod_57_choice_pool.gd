## MOD-57 选单到真实偷取池表（只读，不存档；需 MOD-30 / 账本 / MOD-31 / MOD-28 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_57_choice_pool.gd > table.md
## 一：E1 逐步走（首手取 13、关偷取后整理与拒单、再开第二手），每步余额、掷、背包、回执。二：第二手开 / 关踩点。
## 三：拒绝与重放。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_casework.gd")
const PICKS := ["case_mark", "case_mark"]


static func _uid(k: String) -> int:
	return int(k.get_slice("#", 1))


static func _steal_row(s: Dictionary, cfg: Mod57Config) -> String:
	for r in Mod57Menu.view(s, cfg)["rows"]:
		if String(r["id"]) == "steal":
			return ("拒 " + String(r["why"])) if String(r["why"]) != "" else ("可选 %d%%" % int(r["pct"]))
	return "不列"


static func _line(step: String, r: Dictionary, s: Dictionary, cfg: Mod57Config) -> void:
	var f := Mod57Menu.facts(s)
	var res: Dictionary = r.get("res", {})
	print("| %s | %s | %s | %s | %s | %d | %s | %s | %d |" % [step, str(r.get("ok", "—")), String(r.get("why", "")), str(res.get("roll", "—")),
		str(res.get("pay", "—")), int(f["left"]), _steal_row(s, cfg), str(f["bag"]), (f["rec57"] as Array).size()])


func _init() -> void:
	if not Mod57Keys.has30() or not Mod57Keys.has50():
		print("配套不在（%s / %s）：本表在配套副本里出" % [Mod57Keys.WHY_ABSENT, Mod50Keys.WHY_ABSENT])
		quit(0)
		return
	var on := Mod57Config.from({})
	var off := Mod57Config.without(["action.steal"])
	print("# MOD-57 选单到真实偷取池的一次确认\n")
	print("## 一 · E1 逐步（两份踩点、眼力、洞察，第二手掷 89）\n")
	print("| 步骤 | 成 | 原因 | 掷 | 付 | 余次 | 选单偷取行 | 背包 | 本层回执 |")
	print("|---|---|---|---|---|---|---|---|---|")
	var s: Dictionary = Mod57Menu.open("slot1", "trip1", on, PICKS, true, true, 1, T.seed_for_roll(89))["state"]
	_line("开局", {}, s, on)
	var r := Mod57Menu.go(s, on, Mod57Menu.look(s, on, "steal", "h1"), "h1")
	s = r["state"]
	_line("首手确认", r, s, on)
	r = Mod57Menu.pick(s, 1, 13)
	s = r["state"]
	_line("关偷取后选 13", r, s, off)
	r = Mod57Menu.tidied(s)
	s = r["state"]
	_line("关偷取后整理", r, s, off)
	var plan := Mod57Menu.look(s, on, "steal", "h2")
	r = Mod57Menu.go(s, off, plan, "h2")
	_line("关着发第二手", r, r["state"], off)
	r = Mod57Menu.go(s, on, plan, "h2")
	_line("再开发第二手", r, r["state"], on)
	r = Mod57Menu.go(r["state"], on, plan, "h2")
	_line("同号重发", r, r["state"], on)
	print("\n## 二 · 第二手开 / 关踩点\n")
	print("| 踩点 | 选单 | 方案 | 掷 | 中 | 结果 | 余次 |")
	print("|---|---|---|---|---|---|---|")
	for o in [[], ["steal.case_bonus"]]:
		var cfg := Mod57Config.without(o)
		var s0: Dictionary = Mod57Menu.open("slot1", "trip1", cfg, PICKS, true, true, 1, T.seed_for_roll(89))["state"]
		var a := Mod57Menu.go(s0, cfg, Mod57Menu.look(s0, cfg, "steal", "h1"), "h1")
		var b: Dictionary = Mod57Menu.tidied(Mod57Menu.pick(a["state"], 1, 13)["state"])["state"]
		var p2 := Mod57Menu.look(b, cfg, "steal", "h2")
		var g := Mod57Menu.go(b, cfg, p2, "h2")
		print("| %s | %s | %d%% | %d | %s | %s | %d |" % ["开" if o.is_empty() else "关", _steal_row(b, cfg), int(p2["shown"]["pct"]),
			int(g["res"]["roll"]), str(g["res"]["hit"]), String(g["res"]["outcome"]), int(g["res"]["left"])])
	print("\n## 三 · 空池\n")
	var e: Dictionary = Mod57Menu.open("slot1", "trip1", on, PICKS, true, true, 1, -1, [])["state"]
	print("| 步骤 | 成 | 原因 | 掷 | 付 | 余次 | 选单偷取行 | 背包 | 本层回执 |")
	print("|---|---|---|---|---|---|---|---|---|")
	_line("未探明", {}, e, on)
	var ge := Mod57Menu.go(e, on, Mod57Menu.look(e, on, "steal", "h1"), "h1")
	_line("确认", ge, ge["state"], on)
	quit(0)
