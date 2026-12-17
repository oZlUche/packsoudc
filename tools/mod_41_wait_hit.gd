## MOD-41 乘机与首击结算前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_41_wait_hit.gd > table.md
## 每个场景 × 偷袭 / 抢先 × 乘机开关：剩血、双方首动、预计 / 实际先动、首次自主命中、每次命中的加成与合计。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_initiative.gd")


func _init() -> void:
	var out: Array[String] = ["# MOD-41 乘机与首击结算前后表（L2-17 闪避事件 + T26 固定时刻；无暗记与探头，敌血 200，一份乘机；时刻单位 0.1 秒）", "",
		"| 场景 | 路线 | 抢先可用 | 乘机 | 剩血 / 削 | 我 / 敌 首动 | 预计先动 | 实际先动 | 首次命中 | 各次命中加成 | 合计 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	var name := {"main": "主线", "miss": "首击落空", "dodged": "敌出手被闪", "dot": "只有持续伤害", "extra": "追加与反击", "early": "初始 10",
		"tie_foe": "27 同刻·敌在前", "tie_me": "27 同刻·我在前"}
	for sc in T.SCENES:
		for want in [false, true]:
			for off in [[], [Mod41Keys.WAIT]]:
				var r := Mod41Fight.fight(Mod41Config.without(off), Mod41Fight.fresh_rec(), {"scene": sc, "want_rush": want})
				out.append(_row(String(name.get(sc, sc)), r))
	out.append(_row("主线（MOD-25 不可用）", Mod41Fight.fight(Mod41Config.from({}), Mod41Fight.fresh_rec(), {"scene": "main", "want_rush": true, "rush_ok": false})))
	var rec := Mod41Fight.fresh_rec()
	Mod41Fight.fight(Mod41Config.from({}), rec, {"id": "b1", "want_rush": true})
	var again := Mod41Fight.fight(Mod41Config.without([Mod41Keys.WAIT]), rec, {"id": "b1", "want_rush": true})
	out.append(_row("开战后关乘机（同号 b1，锁定回执）", again))
	var dup := Mod41Fight.fight(Mod41Config.from({}), Mod41Fight.fresh_rec(), {"want_rush": true, "resend": ["m1", "m1", "m2"]})
	out.append(_row("主线·重复编号重送 m1×2、m2×1", dup))
	print("\n".join(out))
	quit(0)


static func _row(label: String, r: Dictionary) -> String:
	var ws: Array[String] = []
	for w in r["waits"]:
		ws.append("%s@%d +%d" % [w["id"], int(w["t"]), int(w["wait"])])
	return "| %s | %s | %s | %s | %d / %d | %d / %d | %s | %s | %s | %s | %d |" % [label, "抢先" if String(r["pick"]) == "rush" else "偷袭",
		"是" if bool(r["rush_ok"]) else "否", "关" if not (r["off"] as Array).is_empty() else "开", int(r["left"]), int(r["cut"]),
		int(r["me_at"]), int(r["foe_at"]), "我" if String(r["predicted"]) == "me" else "敌", "我" if String(r["actual"]) == "me" else "敌",
		str(r["first_hit"]) if int(r["first_hit"]) >= 0 else "—", " ".join(ws) if not ws.is_empty() else "—", int(r["wait_total"])]
