## MOD-47 行动选单到共享次数结算表（只读，不存档；需 MOD-30 配套副本，不在时只打一行原因）：
##     godot --headless --path . --script res://tools/mod_47_choice_ledger.gd > table.md
## 一：3/3 分路逐步账（页上可选、动作、去向、扣、余量）。二：开关对照（关偷取 / 关逃跑 / 总开关关）。
## 三：首次实付与留一手。四：休息补次。五：旧价换敌、零次、写入失败、两次读回后重试。退出码 0。
extends SceneTree

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const CTX := {"kind": "battle", "cards": []}


static func _start(foe: String = "foe1") -> Dictionary:
	return L.enter(L.fresh("run1"), foe)["state"]


static func _lr(s: Dictionary) -> String:
	return "%d/%d" % [int(s["left"]), int(s["cap"])]


static func _ids(s: Dictionary, cfg: Mod47Config, ctx: Dictionary = CTX) -> String:
	var a: Array = Mod47Turn.ids(s, cfg, ctx)
	return "、".join(PackedStringArray(a)) if not a.is_empty() else "—"


func _init() -> void:
	var out: Array[String] = []
	if not Mod47Keys.present30():
		print("MOD-30 不在（%s）：本表在配套副本里出" % Mod47Keys.WHY_ABSENT)
		quit(0)
		return
	var cfg := Mod47Config.from({})
	var rec := Mod47Turn.fresh_rec()
	out.append_array(["# MOD-47 行动选单到共享次数结算（L2-14 共享账本，3/3 起）", "", "## 一、分路逐步账", "",
		"| 路 | 步 | 页上可选 | 动作 | 结果 | 去向 | 扣 | 余量 |", "|---|---|---|---|---|---|---|---|"])
	var plans := [["A 未偷免费逃", [["free", ""]]], ["B 偷袭", [["ambush", ""]]],
		["C 偷中选物整理再溜走", [["steal", L.IN_HIT], ["took", ""], ["tidied", ""], ["slip", ""]]],
		["D 偷失强制迎战", [["steal", L.IN_MISS], ["fight", ""]]]]
	var n := 0
	for pl in plans:
		var s := _start()
		var i := 0
		for st in pl[1]:
			i += 1
			var act := String(st[0])
			var can := _ids(s, cfg)
			if act == "took" or act == "tidied":
				s = (Mod47Turn.took(s) if act == "took" else Mod47Turn.tidied(s))["state"]
				out.append("| %s | %d | %s | %s | 成 | %s | 0 | %s |" % [pl[0], i, can, "选物" if act == "took" else "整理完", L.stage(s), _lr(s)])
				continue
			n += 1
			var it := Mod47Turn.intent(s, cfg, CTX, act)
			var r := Mod47Turn.submit(s, cfg, rec, CTX, it, {"req": "q%d" % n, "input": String(st[1]), "item": "coin", "cells": 1})
			s = r["state"]
			out.append("| %s | %d | %s | %s | %s | %s | %d | %s |" % [pl[0], i, can, act + ("（" + String(st[1]) + "）" if String(st[1]) != "" else ""),
				"成" if String(r["why"]) == "" else String(r["why"]), r["res"]["outcome"], int(r["res"]["cost"]), _lr(s)])
	out.append_array(["", "## 二、开关对照（同一页）", "", "| 情形 | 到点可选 | 偷中整理回页可选 |", "|---|---|---|"])
	var hit := Mod47Turn.submit(_start(), cfg, rec, CTX, Mod47Turn.intent(_start(), cfg, CTX, "steal"), {"req": "h1", "input": L.IN_HIT, "item": "coin"})
	var back: Dictionary = Mod47Turn.tidied(Mod47Turn.took(hit["state"])["state"])["state"]
	for c in [["全开", [], CTX], ["关偷取", [Mod47Keys.STEAL], CTX], ["关逃跑", [Mod47Keys.ESCAPE], CTX],
			["关偷袭", [Mod47Keys.AMBUSH], CTX], ["总开关关（旧版）", [], {"on": false, "kind": "battle", "cards": []}]]:
		var k := Mod47Config.without(c[1])
		out.append("| %s | %s | %s |" % [c[0], _ids(_start(), k, c[2]), _ids(back, k, c[2])])
	out.append_array(["", "## 三、首次实付与留一手", "", "| 步 | 供选含留一手 | first_spend_up | 余量 |", "|---|---|---|---|"])
	var s3 := _start()
	var u1 := Mod47Turn.open_up(s3, cfg, "up1")
	out.append("| 实付前开升级 up1 | %s | %d | %s |" % ["是" if (u1["res"]["offer"] as Array).has("keep") else "否", int(u1["state"]["first_spend_up"]), _lr(u1["state"])])
	var f := Mod47Turn.submit(u1["state"], cfg, rec, CTX, Mod47Turn.intent(u1["state"], cfg, CTX, "free"), {"req": "k1"})
	out.append("| 免费逃 | — | %d | %s |" % [int(f["state"]["first_spend_up"]), _lr(f["state"])])
	var s4: Dictionary = L.enter(L.walk_off(f["state"])["state"], "foe2")["state"]
	var am := Mod47Turn.submit(s4, cfg, rec, CTX, Mod47Turn.intent(s4, cfg, CTX, "ambush"), {"req": "k2"})
	out.append("| 偷袭（首次实付） | — | %d | %s |" % [int(am["state"]["first_spend_up"]), _lr(am["state"])])
	var u2 := Mod47Turn.open_up(am["state"], cfg, "up2")
	out.append("| 下一次升级 up2 | %s | %d | %s |" % ["是" if (u2["res"]["offer"] as Array).has("keep") else "否", int(u2["state"]["first_spend_up"]), _lr(u2["state"])])
	var pk := Mod47Turn.pick(u2["state"], cfg, "up2", "keep", "p1")
	out.append("| 选留一手 | — | — | %s |" % _lr(pk["state"]))
	out.append_array(["", "## 四、休息补次（偷袭后 2/3 起）", "", "| 情形 | 结果 | 给回 | 余量 |", "|---|---|---|---|"])
	var base: Dictionary = am["state"]
	var r1 := Mod47Turn.rest(base, cfg, rec, "rest1")
	var rests := [["开，rest1", r1], ["同号 rest1 再发", Mod47Turn.rest(r1["state"], cfg, r1["rec"], "rest1")],
		["满额，rest2", Mod47Turn.rest(r1["state"], cfg, r1["rec"], "rest2")], ["取消，rest3", Mod47Turn.rest(base, cfg, rec, "rest3", true)]]
	var off := Mod47Turn.rest(base, Mod47Config.without([Mod31Keys.REST]), rec, "rest4")
	rests.append(["关，rest4", off])
	rests.append(["再开，同号 rest4", Mod47Turn.rest(off["state"], cfg, off["rec"], "rest4")])
	for x in rests:
		var r: Dictionary = x[1]
		out.append("| %s | %s | %d | %s |" % [x[0], "成" if String(r["why"]) == "" else String(r["why"]), int((r["res"] as Dictionary).get("gained", 0)), _lr(r["state"])])
	out.append_array(["", "## 五、拒单与重试", "", "| 请求 | 结果 | 余量（前 → 后） | 重放 |", "|---|---|---|---|"])
	var s5 := _start()
	var old := Mod47Turn.intent(s5, cfg, CTX, "steal")
	var e5: Dictionary = L.enter(L.walk_off(Mod47Turn.submit(s5, cfg, rec, CTX, Mod47Turn.intent(s5, cfg, CTX, "free"), {"req": "e1"})["state"])["state"], "foe2")["state"]
	var x1 := Mod47Turn.submit(e5, cfg, rec, CTX, old, {"req": "e2", "input": L.IN_HIT})
	out.append("| 旧价换敌（foe1 的偷取凭据交到 foe2） | %s | %s → %s | 否 |" % [x1["why"], _lr(e5), _lr(x1["state"])])
	var z := _start()
	z["left"] = 0
	var zr := Mod47Turn.submit(z, cfg, rec, CTX, {"id": "steal", "enemy": "foe1", "enc": 1, "stage": "arrive", "hands": 0, "cost": 1,
		"pct": 100, "ver": int(z["ver"]), "hand": 1}, {"req": "z1", "input": L.IN_HIT})
	out.append("| 零次（构造 0/3）硬交偷取 | %s | %s → %s | 否 |" % [zr["why"], _lr(z), _lr(zr["state"])])
	var w := _start()
	var itw := Mod47Turn.intent(w, cfg, CTX, "ambush")
	var w1 := Mod47Turn.submit(w, cfg, rec, CTX, itw, {"req": "w1", "write_ok": false})
	out.append("| 偷袭 w1，写入失败 | %s | %s → %s | 否 |" % [w1["why"], _lr(w), _lr(w1["state"])])
	var rt := Mod47Run.round_trip(w1["state"], cfg, w1["rec"])
	rt = Mod47Run.round_trip(rt[0], rt[1], rt[2])
	var w2 := Mod47Turn.submit(rt[0], rt[1], rt[2], CTX, itw, {"req": "w1"})
	out.append("| 两次读回后重试 w1 | %s | %s → %s | %s |" % ["成" if String(w2["why"]) == "" else w2["why"], _lr(rt[0]), _lr(w2["state"]), "是" if bool(w2["res"]["replay"]) else "否"])
	var w3 := Mod47Turn.submit(w2["state"], cfg, w2["rec"], CTX, itw, {"req": "w1"})
	out.append("| 同号再发 w1 | %s | %s → %s | %s |" % ["成" if String(w3["why"]) == "" else w3["why"], _lr(w2["state"]), _lr(w3["state"]), "是" if bool(w3["res"]["replay"]) else "否"])
	print("\n".join(out))
	quit(0)
