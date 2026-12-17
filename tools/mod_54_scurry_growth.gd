## MOD-54 游走升级到实付攻击补层表（只读，不存档；需账本与 MOD-31 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_54_scurry_growth.gd > table.md
## 一：逐次升级（供选、预览、余量、份数）与过期 / 重发 / 改选。二：零至三份 × 三种配置的首波。
## 三：T25 三份两路逐事件（立即 / 等 0.1 秒）。四：retune、重送、读档、下一场。退出码 0。
extends SceneTree

const TR := preload("res://core/run/faith/p07_trial_restack.gd")


static func _held(n: int) -> Dictionary:
	var on := Mod54Config.from({})
	var s: Dictionary = Mod54Growth.open("slot1", "trip1", on)["state"]
	for i in n:
		s = Mod54Growth.offer(s, on, "up%d" % i)["state"]
		s = Mod54Growth.pick(s, on, "up%d" % i, "scurry", "pk%d" % i)["state"]
	return s


static func _fight(s: Dictionary, cfg: Mod54Config, id: String, evs: Array) -> Dictionary:
	var st: Dictionary = Mod54Growth.start(s, cfg, id)["state"]
	for ev in evs:
		st = Mod54Growth.send(st, id, ev)["state"]
	return st


static func _events(route: String) -> Array:
	var ev := TR.first_wave()
	ev.append_array(TR.wave(route))
	ev.append(TR._foe("f51", TR.LAST_T, 20))
	return ev


func _init() -> void:
	if not Mod54Keys.present():
		print("配套不在（%s）：本表在配套副本里出" % Mod54Keys.WHY_ABSENT)
		quit(0)
		return
	var on := Mod54Config.from({})
	print("# MOD-54 游走升级到实付攻击补层\n")
	print("## 一 · 逐次升级（全开）\n")
	print("| 升级 | 供选有游走 | 预览 now → then | 还可再选 | 选后份数 |")
	print("|---|---|---|---|---|")
	var s: Dictionary = Mod54Growth.open("slot1", "trip1", on)["state"]
	for i in 4:
		var o := Mod54Growth.offer(s, on, "up%d" % i)
		var has := (o["res"]["offer"] as Array).has("scurry")
		var pv: Dictionary = o["res"]["scurry_preview"]
		if has:
			s = Mod54Growth.pick(o["state"], on, "up%d" % i, "scurry", "pk%d" % i)["state"]
		print("| up%d | %s | %s → %s | %s | %d |" % [i, str(has), str(pv.get("now", "—")), str(pv.get("then", "—")), str(pv.get("left", "—")),
			Mod54Growth.copies(s)])
	var two := _held(2)
	var b := Mod54Growth.offer(Mod54Growth.offer(two, on, "up2")["state"], on, "up3")
	var took := Mod54Growth.pick(b["state"], on, "up2", "scurry", "pk2")
	var stale := Mod54Growth.pick(took["state"], on, "up3", "scurry", "pk3")
	var again := Mod54Growth.pick(took["state"], on, "up2", "scurry", "pk2")
	var other := Mod54Growth.pick(took["state"], on, "up3", "light_step", "pk3b")
	print("\n| 情形 | 结果 | 份数 |")
	print("|---|---|---|")
	print("| 两份时连开两次升级，先拿满再选旧供选 | %s | %d |" % [String(stale["why"]), Mod54Growth.copies(stale["state"])])
	print("| 同号重发 | 重放 %s | %d |" % [str(again["res"]["replay"]), int(again["res"]["scurry_now"])])
	print("| 旧升级改选轻步 | %s | %d |" % ["ok" if bool(other["ok"]) else String(other["why"]), int(other["res"]["scurry_now"])])
	var off_c := Mod54Config.without(["card.scurry"])
	var o2 := Mod54Growth.offer(two, off_c, "up2")
	print("| 关供选再开升级 / 选游走 | 不列 %s / %s | %d |" % [str(not (o2["res"]["offer"] as Array).has("scurry")),
		String(Mod54Growth.pick(o2["state"], off_c, "up2", "scurry", "pk2")["why"]), Mod54Growth.copies(o2["state"])])
	print("\n## 二 · 首波（0 / 5 落空 / 10 三段 / 15 敌掷 0）\n")
	print("| 份数 | 关 | 第三击触发 | 10 后层数 | 冷却到 | 15 取样 | 15 后层数 |")
	print("|---|---|---|---|---|---|---|")
	for n in [0, 1, 2, 3]:
		var h := _held(n)
		for off in [[], ["card.scurry"], ["dodge.rat"]]:
			var st := _fight(h, Mod54Config.without(off), "f1", TR.first_wave())
			var rows: Array = st["fights"]["f1"]["rows"]
			var w10: Dictionary = rows[2]
			var f15: Dictionary = rows[3]
			print("| %d | %s | %d | %d | %d | %d%% 掷 %d | %d |" % [n, ",".join(off) if not off.is_empty() else "—", int(w10["trigger"]),
				int(w10["layers_after"]), int(st["fights"]["f1"]["state"]["rat_cool"]), int(f15["pct"]), int(f15["roll"]), int(f15["layers_after"])])
	print("\n## 三 · T25 三份两路（逐事件）\n")
	for route in [TR.ROUTE_NOW, TR.ROUTE_WAIT]:
		var st := _fight(_held(3), on, route, _events(route))
		print("### %s\n" % ("立即出手" if route == TR.ROUTE_NOW else "等 0.1 秒"))
		print("| 事件 | 时刻 | 计入 | 计数 | 触发号 | 层 前 → 后 | 冷却 | 取样 | 实损 |")
		print("|---|---|---|---|---|---|---|---|---|")
		for r in st["fights"][route]["rows"]:
			var row: Dictionary = r
			print("| %s | %d | %s | %d | %d | %d → %d | %d | %s | %d |" % [String(row["id"]).trim_prefix("T25-"), int(row.get("t", -1)),
				str(row.get("counted", "—")), int(row["count"]), int(row["trigger"]), int(row.get("layers_before", -1)),
				int(row.get("layers_after", -1)), int(row["cool"]),
				"%d%% 掷 %d" % [int(row["pct"]), int(row["roll"])] if row.has("pct") else "—", int(row.get("loss", 0))])
		var ff := Mod54Growth.fight_facts(st, route)
		print("\n触发 %s · 实损 %d · 末层 %d\n" % [", ".join(ff["triggers"]), int(ff["loss"]), int(ff["layers"])])
	print("## 四 · retune、重送、读档、下一场\n")
	print("| 情形 | 结果 |")
	print("|---|---|")
	var first := TR.first_wave()
	var st2: Dictionary = Mod54Growth.start(_held(3), on, "f1")["state"]
	for ev in first.slice(0, 2):
		st2 = Mod54Growth.send(st2, "f1", ev)["state"]
	print("| 两击后改成相同值 / 改别项 | 调用 %s / %s，计数 %d |" % [str(Mod54Growth.retune(st2, "f1", Mod54Config.from({"dodge.rat": true}))["res"]["called"]),
		str(Mod54Growth.retune(st2, "f1", off_c)["res"]["called"]), int(st2["fights"]["f1"]["state"]["rat_count"])])
	var offr := Mod54Growth.retune(st2, "f1", Mod54Config.without(["dodge.rat"]))
	var stop := Mod54Growth.send(offr["state"], "f1", first[2])
	print("| 关补层后第三击 | 调用 %s，计入 %s，触发 %d，层 %d |" % [str(offr["res"]["called"]), str(stop["res"]["counted"]), int(stop["res"]["trigger"]),
		int(stop["state"]["fights"]["f1"]["state"]["layers"])])
	var evs := _events(TR.ROUTE_WAIT)
	var st3: Dictionary = Mod54Growth.start(_held(3), on, "f9")["state"]
	for ev in evs.slice(0, 3):
		st3 = Mod54Growth.send(st3, "f9", ev)["state"]
	var rs := Mod54Growth.send(st3, "f9", evs[2])
	print("| 第三击重送 | 重放 %s，触发累计 %d |" % [str(rs["res"]["replay"]), int(rs["state"]["fights"]["f9"]["state"]["rat_fired"])])
	var got := Mod54Run.round_trip(rs["state"], on)
	got = Mod54Run.round_trip(got[0], got[1])
	var rest: Dictionary = got[0]
	for ev in evs.slice(3):
		rest = Mod54Growth.send(rest, "f9", ev)["state"]
	var ffr := Mod54Growth.fight_facts(rest, "f9")
	print("| 两轮读档后续送完 | 触发 %s，实损 %d，末层 %d |" % [", ".join(ffr["triggers"]), int(ffr["loss"]), int(ffr["layers"])])
	print("| 下一场关补层开局 | 补层 %s，持 %d 份 |" % [str(Mod54Growth.start(rest, Mod54Config.without(["dodge.rat"]), "f10")["res"]["rat_on"]),
		int(Mod54Growth.start(rest, Mod54Config.without(["dodge.rat"]), "f10")["res"]["held"])])
	quit(0)
