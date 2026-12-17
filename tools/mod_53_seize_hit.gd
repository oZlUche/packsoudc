## MOD-53 乘机持牌到首次自主命中表（只读，不存档；需账本与 MOD-31 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_53_seize_hit.gd > table.md
## 一：逐次升级（供选、预览、份数）。二：零 / 一 / 两份 × 两键四组合 × 普通 / 抢先。三：逐事件（一份）。
## 四：同号、改选、开战时取值、换敌换场、存读。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_initiative.gd")


static func _held(n: int) -> Dictionary:
	var on := Mod53Config.from({})
	var s: Dictionary = Mod53Seize.open("slot1", "trip1", on)["state"]
	for i in n:
		s = Mod53Seize.offer(s, on, "up%d" % i)["state"]
		s = Mod53Seize.pick(s, on, "up%d" % i, "seize", "pk%d" % i)["state"]
	return s


func _init() -> void:
	if not Mod53Keys.present():
		print("配套不在（%s）：本表在配套副本里出" % Mod53Keys.WHY_ABSENT)
		quit(0)
		return
	var on := Mod53Config.from({})
	print("# MOD-53 乘机持牌到首次自主命中\n")
	print("## 一 · 逐次升级（全开）\n")
	print("| 升级 | 供选 | 乘机预览 now → then | 选 | 份数 |")
	print("|---|---|---|---|---|")
	var s: Dictionary = Mod53Seize.open("slot1", "trip1", on)["state"]
	for i in 2:
		var o := Mod53Seize.offer(s, on, "up%d" % i)
		var p := Mod53Seize.pick(o["state"], on, "up%d" % i, "seize", "pk%d" % i)
		s = p["state"]
		print("| up%d | %s | %s → %s | seize | %d |" % [i, ",".join(o["res"]["offer"]), str(o["res"]["seize_preview"]["now"]),
			str(o["res"]["seize_preview"]["then"]), int(p["res"]["seize_now"])])
	print("\n## 二 · 份数 × 两键 × 路线\n")
	print("| 份数 | 关 | 路线 | 交 wait | 有效 | 敌余 | 先动 | 首击乘机 |")
	print("|---|---|---|---|---|---|---|---|")
	for n in [0, 1, 2]:
		var h := _held(n)
		for off in [[], ["card.seize"], ["combat.wait_hit"], ["card.seize", "combat.wait_hit"]]:
			for rush in [false, true]:
				var f: Dictionary = Mod53Seize.fight(h, Mod53Config.without(off), {"want_rush": rush})["res"]
				print("| %d | %s | %s | %d | %d | %d | %s | +%d |" % [n, ",".join(off) if not off.is_empty() else "—", String(f["pick"]),
					int(f["copies"]), int(f["eff"]), int(f["left"]), String(f["actual"]), int(f["first_wait"])])
	print("\n## 三 · 逐事件（一份，全开）\n")
	print("| 场景 | 事件（id:乘机） | 首次命中 | 合计 |")
	print("|---|---|---|---|")
	var one := _held(1)
	for scene in [T.SC_MAIN, T.SC_MISS, T.SC_DODGED, T.SC_EXTRA, T.SC_TIE_FOE, T.SC_TIE_ME]:
		var f: Dictionary = Mod53Seize.fight(one, on, {"scene": scene, "want_rush": scene.begins_with("tie")})["res"]
		var got: Array[String] = []
		for l in f["lines"]:
			got.append("%s:%d" % [String(l["id"]), int(l["wait"])])
		print("| %s | %s | %.1f s | %d |" % [scene, " ".join(got), int(f["first_hit"]) / 10.0, int(f["wait_total"])])
	print("\n## 四 · 回执与取值\n")
	print("| 情形 | 结果 |")
	print("|---|---|")
	var f1 := Mod53Seize.fight(one, on, {"req": "f1"})
	var s2: Dictionary = Mod53Seize.pick(Mod53Seize.offer(f1["state"], on, "up1")["state"], on, "up1", "seize", "pk1")["state"]
	var re := Mod53Seize.fight(s2, Mod53Config.without(["combat.wait_hit"]), {"req": "f1"})
	print("| 一份开战后再升级、关效果，同号再开 | 重放 %s，份数 %d，+%d |" % [str(re["res"]["replay"]), int(re["res"]["copies"]), int(re["res"]["first_wait"])])
	var f2 := Mod53Seize.fight(s2, on, {"req": "f2"})
	print("| 升级后新一场 | 份数 %d，+%d |" % [int(f2["res"]["copies"]), int(f2["res"]["first_wait"])])
	var o1 := Mod53Seize.offer(one, on, "up1")
	var refused := Mod53Seize.pick(o1["state"], Mod53Config.without(["card.seize"]), "up1", "seize", "pk1")
	var other := Mod53Seize.pick(o1["state"], Mod53Config.without(["card.seize"]), "up1", "light_step", "pk1b")
	print("| 预览后关乘机再选 / 改选轻步 | %s / %s，乘机 %d 份 |" % [String(refused["why"]), "ok" if bool(other["ok"]) else String(other["why"]),
		int(other["res"]["seize_now"])])
	var b := Mod53Seize.fight(f1["state"], on, {"enemy": "E2", "req": "f1"})
	var c := Mod53Seize.fight(b["state"], on, {"scene": T.SC_TIE_ME, "want_rush": true, "req": "f1"})
	print("| 换敌 / 换场同请求号 | 新一场 +%d / 新一场 +%d，共 %d 场 |" % [int(b["res"]["first_wait"]), int(c["res"]["first_wait"]),
		(c["state"]["rec41"]["fights"] as Dictionary).size()])
	var got2 := Mod53Run.round_trip(c["state"], on)
	got2 = Mod53Run.round_trip(got2[0], got2[1])
	print("| 两轮存读 | 事实一致 %s，份数 %d |" % [str(Mod53Seize.facts(got2[0]) == Mod53Seize.facts(c["state"])), Mod53Seize.copies(got2[0])])
	quit(0)
