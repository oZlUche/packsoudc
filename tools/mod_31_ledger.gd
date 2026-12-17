## MOD-31 七牌供选与补次前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_31_ledger.gd > table.md
## 一、同一趟（偷袭、偷取、溜走后 0/3，留一手 1/4）下一次升级 × 十种开关：应测供选、实测供选、拿掉、选它的结果、份数与上下限、
## 重复写入差集。二、补次与留一手路线：每步余量 / 上限、事件历史末行。退出码 0。
extends SceneTree

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const P := preload("res://core/run/faith/p07_action_ledger_practice.gd")


func _init() -> void:
	var on := Mod31Config.from({})
	var p := P.open()
	var lr: Array[String] = ["3/3"]
	p.enter("E2")
	p.confirm(L.A_AMBUSH)
	lr.append("%d/%d" % [int(p.s["left"]), int(p.s["cap"])])
	p.won()
	p.enter("E1")
	p.confirm(L.A_STEAL)
	lr.append("%d/%d" % [int(p.s["left"]), int(p.s["cap"])])
	p.take()
	p.tidy()
	p.confirm(L.A_SLIP)
	lr.append("%d/%d" % [int(p.s["left"]), int(p.s["cap"])])
	var ctx := {"generic": P.GENERIC, "base": C.LAYERS_BASE, "insight": 0, "faith": ""}
	var s0: Dictionary = Mod31Ledger.pick(Mod31Ledger.open_up(p.s, on, "u0", ctx)["state"], on, "u0", C.C_KEEP, "k0", ctx)["state"]
	var out: Array[String] = ["# MOD-31 七牌供选与补次前后表（L2-14 原账本与七牌服务）", "",
		"新趟 %s，偷袭、偷取、付费溜走后依次 %s；第一次升级选留一手 → %d/%d。" % [lr[0], ", ".join(lr.slice(1)), int(s0["left"]), int(s0["cap"])], "",
		"## 下一次升级 × 开关", "", "| 开关 | 应测供选 | 实测供选 | 拿掉 | 选被拿掉的牌 | 改选 | 份数（留 轻 游 势 看 乘 踩） | 余量/上限 | 重发差集 |", "|---|---|---|---|---|---|---|---|---|"]
	var cfgs: Array = [["全开", []]]
	for k in Mod31Keys.CARD_KEYS:
		cfgs.append(["关 " + String(k), [k]])
	cfgs.append(["七张全关", Mod31Keys.CARD_KEYS])
	cfgs.append(["关补次", [Mod31Keys.REST]])
	for c in cfgs:
		var cfg := Mod31Config.without(c[1])
		var raw := C.open_up(s0, "u1", ctx)
		var r := Mod31Ledger.open_up(s0, cfg, "u1", ctx)
		var want: Array = (raw["res"]["offer"] as Array).filter(func(x: Variant) -> bool: return cfg.why_off(String(x)) == "")
		var off: Dictionary = r["res"]["off"]
		var tried := "—"
		var st: Dictionary = r["state"]
		if not off.is_empty():
			var no := Mod31Ledger.pick(st, cfg, "u1", String(off.keys()[0]), "q", ctx)
			tried = "%s 拒 %s" % [off.keys()[0], no["why"]]
			st = no["state"]
		var other: String = String(r["res"]["offer"][0]) if not (r["res"]["offer"] as Array).is_empty() else "card_hp_flat"
		var yes := Mod31Ledger.pick(st, cfg, "u1", other, "q", ctx)
		var after: Dictionary = yes["state"]
		var again := Mod31Ledger.pick(after, Mod31Config.without(Mod31Keys.CARD_KEYS), "u1", other, "q", ctx)
		var diff := "空" if L.to_text(again["state"]) == L.to_text(after) else "有"
		var cs: Array[String] = []
		for card in C.CARDS:
			cs.append(str(C.copies(after, card)))
		out.append("| %s | %s | %s | %s | %s | %s 成 | %s | %d/%d | %s |" % [c[0], ", ".join(want), ", ".join(r["res"]["offer"]),
			", ".join(off.keys()) if not off.is_empty() else "—", tried, other, " ".join(cs), int(after["left"]), int(after["cap"]), diff])
	out.append_array(["", "## 补次路线", "", "| 步 | 开关 | 动作 | 结果 | 给回 | 余量/上限 | 历史末行 |", "|---|---|---|---|---|---|---|"])
	var off_rest := Mod31Config.without([Mod31Keys.REST])
	var s := p.s
	var rec := Mod31Ledger.fresh_rec()
	var steps: Array = [["关补次", off_rest, "r1", false], ["全开", on, "r1", false], ["全开", on, "r2", false], ["全开", on, "r2", false],
		["关补次", off_rest, "r3", true], ["关补次", off_rest, "r4", false], ["全开", on, "r5", false], ["全开", on, "r6", false], ["全开", on, "r7", false]]
	for i in steps.size():
		var stp: Array = steps[i]
		var r := Mod31Ledger.rest(s, stp[1], rec, String(stp[2]), bool(stp[3]))
		s = r["state"]
		rec = r["rec"]
		var hist: Array = s["hist"]
		out.append("| %d | %s | 休息 %s%s | %s | %d | %d/%d | %s |" % [i + 1, stp[0], stp[2], "（取消）" if bool(stp[3]) else "",
			"成" if bool(r["ok"]) and String(r["why"]) == "" else String(r["why"]), int((r["res"] as Dictionary).get("gained", 0)),
			int(s["left"]), int(s["cap"]), JSON.stringify(hist.back())])
	out.append_array(["", "本层已消费的休息号（补次关着时）：%s" % JSON.stringify(rec["rests_off"]), "",
		"旧档剩 1：%d/%d（不补满）。" % [int(C.from_old("R1", 1)["left"]), int(C.from_old("R1", 1)["cap"])]])
	print("\n".join(out))
	quit(0)
