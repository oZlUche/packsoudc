## MOD-56 偷袭与迎战按实际乘机份数开战表（只读，不存档；需 MOD-30 / MOD-31 / MOD-53 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_56_ambush_seize.gd > table.md
## 一：零 / 一 / 两份 × 三键八组合 × 普通偷袭 / 抢先 / 迎战。二：刷新与拒绝。三：开战锁与重放。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_initiative.gd")
const KEYS := ["action.ambush", "card.seize", "combat.wait_hit"]


static func _held(n: int) -> Dictionary:
	var on := Mod56Config.from({})
	var s: Dictionary = Mod56Start.open("slot1", "trip1", on)["state"]
	for i in n:
		s = Mod56Start.offer(s, on, "up%d" % i)["state"]
		s = Mod56Start.pick(s, on, "up%d" % i, "seize", "pk%d" % i)["state"]
	return s


static func _row(s: Dictionary, cfg: Mod56Config, act: String, rush: bool) -> String:
	var it := Mod56Start.look(s, cfg, act, {"want_rush": rush})
	if String(it.get("why", "")) != "":
		var g0 := Mod56Start.go(s, cfg, Mod56Start.look(s, Mod56Config.from({}), act, {"want_rush": rush}), "r1")
		return "拒 %s | 付 %d | — | — | — | — | — |" % [String(g0["why"]), int(g0["res"]["cost"])]
	var g := Mod56Start.go(s, cfg, it, "r1")
	var f: Dictionary = g["res"]["fight"]
	var c: Dictionary = g["res"]["contrast"]
	return "%s | 付 %d | %d | %d | %s | +%d | %s |" % [String(f["pick"]), int(g["res"]["cost"]), int(g["res"]["left"]), int(f["left"]),
		String(f["actual"]), int(f["first_wait"]), ("同" if bool(c["same"]) else "异") if not c.is_empty() else "—"]


func _init() -> void:
	if not Mod56Keys.present() or not Mod56Keys.has53():
		print("配套不在（%s / %s）：本表在配套副本里出" % [Mod51Keys.WHY_ABSENT, Mod56Keys.WHY_NO53])
		quit(0)
		return
	print("# MOD-56 偷袭与迎战按实际乘机份数开战\n")
	print("## 一 · 份数 × 开关 × 行动\n")
	print("| 份数 | 关闭的键 | 行动 | 路线 | 付 | 余次 | 敌余 | 先动 | 首击乘机 | 53 对照 |")
	print("|---|---|---|---|---|---|---|---|---|---|")
	for n in [0, 1, 2]:
		var s := _held(n)
		for mask in 8:
			var off: Array = []
			for i in 3:
				if mask & (1 << i):
					off.append(KEYS[i])
			var cfg := Mod56Config.without(off)
			for row in [["ambush", false, "普通偷袭"], ["ambush", true, "抢先偷袭"], ["fight", false, "迎战"]]:
				print("| %d | %s | %s | %s" % [n, ", ".join(off) if not off.is_empty() else "—", row[2], _row(s, cfg, String(row[0]), bool(row[1]))])
	var on := Mod56Config.from({})
	print("\n## 二 · 刷新与拒绝\n")
	print("| 情形 | 结果 | 原因 | 付 | 新方案 |")
	print("|---|---|---|---|---|")
	var s1 := _held(1)
	var it := Mod56Start.look(s1, on, "ambush")
	var more: Dictionary = Mod56Start.pick(Mod56Start.offer(s1, on, "upN")["state"], on, "upN", "seize", "pkN")["state"]
	var g := Mod56Start.go(more, on, it, "r1")
	print("| 显示 1 份、确认前又拿 1 份 | %s | %s | %d | %d 份 |" % [str(g["ok"]), String(g["why"]), int(g["res"]["cost"]), int(g["res"]["fresh"]["held"])])
	var shown := Mod56Start.look(s1, on, "ambush", {"want_rush": true})
	var lost := Mod56Start.go(s1, on, shown, "r2", {"rush_ok": false})
	print("| 显示抢先、确认时无资格 | %s | %s | %d | %s |" % [str(lost["ok"]), String(lost["why"]), int(lost["res"]["cost"]), String(lost["res"]["fresh"]["plan"])])
	var own := Mod56Start.go(s1, on, it, "r3", {"wait": 3})
	print("| 主机自报 3 份 | %s | %s | %d | — |" % [str(own["ok"]), String(own["why"]), int(own["res"]["cost"])])
	print("\n## 三 · 开战锁与重放\n")
	print("| 步骤 | 结果 | 原因 | 余次 | 首击乘机 | 份数 |")
	print("|---|---|---|---|---|---|")
	var b: Dictionary = Mod56Start.go(s1, on, it, "r1")["state"]
	var steps := [["战中开升级", Mod56Start.offer(b, on, "upB")], ["战中同号重发（关全部键）", Mod56Start.go(b, Mod56Config.without(KEYS), it, "r1")]]
	var back: Dictionary = Mod56Start.end(b, "r1")["state"]
	var p2: Dictionary = Mod56Start.pick(Mod56Start.offer(back, on, "upB")["state"], on, "upB", "seize", "pkB")["state"]
	steps.append(["回背包拿第二份后同号重发", Mod56Start.go(p2, on, it, "r1")])
	for st in steps:
		var r: Dictionary = st[1]
		var res: Dictionary = r["res"]
		var f: Dictionary = res.get("fight", {})
		print("| %s | %s | %s | %s | %s | %s |" % [String(st[0]), str(r["ok"]), String(r["why"]), str(res.get("left", "—")),
			str(f.get("first_wait", "—")), str(res.get("held", "—"))])
	quit(0)
