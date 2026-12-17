## MOD-39 第二手踩点加成前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_39_case_bonus.gd > table.md
## 一：E1 同源，0～3 份 × 有无洞察，第二手开 / 关报价与原 snapshot。二：89/90、94/95 两侧，构造与实掷分列。
## 三：报价后关项、重发、换敌返回、空池的逐步回执（概率、余次、请求号、实例、池差异）。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const T := preload("res://core/run/faith/p07_trial_casework.gd")


func _init() -> void:
	var on := Mod39Config.from({})
	var off := Mod39Config.without([Mod39Keys.CASE])
	var out: Array[String] = ["# MOD-39 第二手踩点加成前后表（L2-15 原池，E1 同源：种子 %d，3 次，无眼力）" % P07TheftPoolPractice.find_seed("E1"), "",
		"## 一、成功率", "", "| 份数 | 洞察 | 首手 | 第二手 开 / 关 | 原 snapshot 开 / 关 | 取完两件后第三手 开 / 关 |", "|---|---|---|---|---|---|"]
	for insight in [false, true]:
		for n in 4:
			var s := _first(n, insight, -1)
			var r := Mod39Steal.steal(s, on)
			var s3: Dictionary = Mod39Steal.pick(r["state"], String((r["res"]["offer"] as Array)[0]))["state"]
			out.append("| %d | %s | %d%% | %d%% / %d%% | %d%% / %d%% | %d%% / %d%% |" % [n, "有" if insight else "无",
				int(Mod39Steal.quote(Mod39Steal.fresh(n, insight), on)["pct"]), int(Mod39Steal.quote(s, on)["pct"]), int(Mod39Steal.quote(s, off)["pct"]),
				int(Mod39Steal.snapshot(s, on)["next_pct"]), int(Mod39Steal.snapshot(s, off)["next_pct"]),
				int(Mod39Steal.quote(s3, on)["pct"]), int(Mod39Steal.quote(s3, off)["pct"])])
	out.append_array(["", "## 二、89/90、94/95 两侧（有洞察）", "", "| 第二手掷 | 份数 | 构造：开 | 构造：关 70% | 实掷种子 | 实掷：开 率 / 成 / 余 | 实掷：关 率 / 成 / 余 |", "|---|---|---|---|---|---|---|"])
	for row in [[89, 2], [90, 2], [94, 3], [95, 3]]:
		var sd := T.seed_for_roll(int(row[0]))
		var p := H.pct(2, int(row[1]), true)
		var a: Dictionary = Mod39Steal.steal(_first(int(row[1]), true, sd), on)["res"]
		var b: Dictionary = Mod39Steal.steal(_first(int(row[1]), true, sd), off)["res"]
		out.append("| %d | %d | %d%% %s | %s | %d | %d%% / %s / %d | %d%% / %s / %d |" % [row[0], row[1], p, "成" if H.lands(p, int(row[0])) else "败",
			"成" if H.lands(70, int(row[0])) else "败", sd, int(a["pct"]), "成" if bool(a["hit"]) else "败", int(a["left"]),
			int(b["pct"]), "成" if bool(b["hit"]) else "败", int(b["left"])])
	out.append_array(["", "## 三、逐步回执（2 份、有洞察、第二手掷 89 的种子）", "",
		"| 步 | 动作 | 结果 | 手 | 率 | 掷 | 余 | 请求号 | 候选 / 取件 | 池（剩 / 已取） | 池版本 |", "|---|---|---|---|---|---|---|---|---|---|---|"])
	var s0 := _first(2, true, T.seed_for_roll(89))
	var i := 0
	var qt := Mod39Steal.quote(s0, on)
	i += 1
	out.append(_row(i, "开着报价（不露候选与掷点）", "%d%%" % int(qt["pct"]), qt, s0))
	var st := Mod39Steal.steal(s0, off, qt)
	i += 1
	out.append(_row(i, "关后按旧报价确认", "拒 " + String(st["why"]), {}, st["state"]))
	var ok := Mod39Steal.steal(s0, off, st["res"]["fresh"])
	i += 1
	out.append(_row(i, "按新报价（70%）确认", "成" if bool(ok["res"]["hit"]) else "失手（照扣）", ok["res"], ok["state"]))
	var s1 := _first(2, true, T.seed_for_roll(89))
	var hit := Mod39Steal.steal(s1, on)
	i += 1
	out.append(_row(i, "另一份：开着确认", "成" if bool(hit["res"]["hit"]) else "失手", hit["res"], hit["state"]))
	var re := Mod39Steal.resend(hit["state"])
	i += 1
	out.append(_row(i, "关掉后同号重发", "原回执" if bool(re["res"].get("replay", false)) else String(re["why"]), re["res"], re["state"]))
	var pk := Mod39Steal.pick(hit["state"], String((hit["res"]["offer"] as Array)[0]))
	i += 1
	out.append(_row(i, "选锁定的那件", "成", pk["res"], pk["state"]))
	var f := Mod39Steal.face(pk["state"], "E2")
	i += 1
	out.append(_row(i, "换 E2", "第 %d 手" % int(f["res"]["next_hand"]), {}, f["state"]))
	var b2 := Mod39Steal.face(f["state"], "E1")
	i += 1
	out.append(_row(i, "回 E1（关着报价）", "%d%%" % int(Mod39Steal.quote(b2["state"], off)["pct"]), {}, b2["state"]))
	var e := Mod39Steal.steal(Mod39Steal.fresh(2, true, -1, []), on)
	i += 1
	out.append(_row(i, "空池（另一份）", "拒 " + String(e["why"]), {}, e["state"]))
	print("\n".join(out))
	quit(0)


static func _first(n: int, insight: bool, sd: int) -> Dictionary:
	var s := Mod39Steal.fresh(n, insight, sd)
	var r := Mod39Steal.steal(s, Mod39Config.from({}))
	return Mod39Steal.pick(r["state"], String((r["res"]["offer"] as Array)[0]))["state"]


static func _short(k: String) -> String:
	return k.get_slice("#", 1) if k.contains("#") else k


static func _row(i: int, act: String, res: String, r: Dictionary, s: Dictionary) -> String:
	var pool := Mod39Steal.pool_of(s)
	var offer: Array[String] = []
	for o in r.get("offer", []):
		offer.append("#" + _short(String(o)))
	var got := ("取 #" + _short(String(r["key"]))) if r.has("key") else ", ".join(offer)
	var left_keys: Array[String] = []
	for k in pool["pool"]:
		left_keys.append("#" + _short(String(k)))
	var taken: Array[String] = []
	for t in pool["taken"]:
		taken.append("#" + _short(String((t as Dictionary)["key"])))
	return "| %d | %s | %s | %s | %s | %s | %d | %s | %s | %s / %s | %d |" % [i, act, res, str(r.get("hand", "—")), ("%d%%" % int(r["pct"])) if r.has("pct") and r.has("roll") else "—",
		str(r.get("roll", "—")), int(s["left"]), String(r.get("req", "—")), got if got != "" else "—", " ".join(left_keys) if not left_keys.is_empty() else "空",
		" ".join(taken) if not taken.is_empty() else "无", int(pool["ver"])]
