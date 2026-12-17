## MOD-30 七类遭遇 × 开关前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_30_action_choice.gd > table.md
## 每组列动作 ID、费用、概率、原因、去向（id 费用 概率 原因 去向）；关一项只少这一项。另列对照情形与演练路线。退出码 0。
extends SceneTree

const R := preload("res://core/run/faith/p07_action_choice.gd")
const P := preload("res://core/run/faith/p07_action_choice_practice.gd")

const CARDS := ["01S4", "01S5"]


func _init() -> void:
	var out: Array[String] = ["# MOD-30 行动选单前后表（L2-13 原选单，普通敌 200 生命，余量 3/3）", "",
		"格式：`id 费用 概率 原因 去向`（概率 -1 = 不掷，原因 - = 可选，偷袭附显露敌人偷袭后的生命）。关掉的项不列，末列是本页拿掉的项与原因。", ""]
	var cfgs: Array = [["全开", []]]
	for k in Mod30Keys.ORDER:
		cfgs.append(["关 " + String(k), [k]])
	cfgs.append(["全关", Mod30Keys.ORDER])
	out.append_array(["## 七类遭遇", "", "| 遭遇 | 角色 | 开关 | 行动 | 拿掉 |", "|---|---|---|---|---|"])
	for kind in R.KINDS:
		for role in ["andreus", "marcus"]:
			for c in cfgs:
				var d := {"on": true, "kind": kind, "role": role, "has_skill": role == "andreus", "cards": CARDS}
				out.append(_line(kind, role, String(c[0]), d, Mod30Config.without(c[1])))
	out.append_array(["", "## 对照情形（安德烈乌斯，普通）", "", "| 情形 | 开关 | 行动 | 拿掉 |", "|---|---|---|---|"])
	var cases := [["未偷零余量", {"left": 0}], ["偷后（已偷 1、2 格）", {"stolen": 1, "cells": 2}], ["偷后零余量", {"stolen": 1, "left": 0}],
		["不能迎战", {"fight_why": "no_weapon"}], ["已知空池", {"known_empty": true}], ["选物中", {"stage": R.ST_PICK}],
		["回原页", {"stage": R.ST_BACK, "stolen": 1}], ["失手强制迎战", {"stage": R.ST_FORCED}], ["隐藏敌情", {"foe_shown": false}]]
	for cs in cases:
		for c in cfgs:
			var d := {"on": true, "kind": R.K_BATTLE, "cards": CARDS}
			d.merge(cs[1], true)
			out.append(_line(String(cs[0]), "", String(c[0]), d, Mod30Config.without(c[1])).replace("|  |", "|"))
	out.append_array(["", "## 演练路线（种子 %d，安德烈乌斯）" % 20261216, "", "| 步 | 开关 | 动作 | 结果 | 余量 | 阶段 |", "|---|---|---|---|---|---|"])
	var on := Mod30Config.from({})
	var no_steal := Mod30Config.without([Mod30Keys.STEAL])
	var p := P.open({"seed": 20261216})
	var it := Mod30Choice.intent_of(p, on, "steal")
	var steps: Array = [["关偷取", no_steal, "steal 旧按钮", func() -> String: return _res(Mod30Choice.submit(p, no_steal, it, "r1"))],
		["全开", on, "steal 同凭据", func() -> String: return _res(Mod30Choice.submit(p, on, it, "r1"))],
		["全关", Mod30Config.without(Mod30Keys.ORDER), "同请求重发", func() -> String: return _res(Mod30Choice.submit(p, Mod30Config.without(Mod30Keys.ORDER), it, "r1"))],
		["关偷取", no_steal, "选物 / 整理", func() -> String: return "%s / %s" % [_ok(Mod30Choice.take(p)), _ok(Mod30Choice.tidy_done(p))]],
		["关偷取", no_steal, "回页可选", func() -> String: return ", ".join(Mod30Choice.ids(Mod30Choice.snapshot_of(p), no_steal))],
		["全开", on, "旧 steal 凭据新请求", func() -> String: return _res(Mod30Choice.submit(p, on, it, "r2"))]]
	for i in steps.size():
		var s: Array = steps[i]
		var res: String = (s[3] as Callable).call()
		out.append("| %d | %s | %s | %s | %d | %s |" % [i + 1, s[0], s[2], res if res != "" else "成", int(p.st["left"]), p.stage()])
	out.append_array(["", "## 开关", "", "| 键 | 管的动作 | 牌 |", "|---|---|---|"])
	for k in Mod30Keys.ORDER:
		var e := Mod30Keys.entry(k)
		out.append("| %s | %s | %s |" % [k, ", ".join(e["acts"]), e["card"] if String(e["card"]) != "" else "—"])
	print("\n".join(out))
	quit(0)


static func _ok(w: String) -> String:
	return "成" if w == "" else w


static func _res(r: Dictionary) -> String:
	if bool(r["ok"]):
		return "%s%s" % [r["outcome"], "（重发）" if bool(r["replay"]) else ""]
	return "拒 " + String(r["why"])


static func _line(a: String, role: String, cname: String, d: Dictionary, cfg: Mod30Config) -> String:
	var cells: Array[String] = []
	for r in Mod30Choice.rows(d, cfg):
		var cell := "%s %d %d %s %s" % [r["id"], int(r["cost"]), int(r["pct"]), String(r["why"]) if String(r["why"]) != "" else "-", r["to"]]
		if r.has("left_hp"):
			cell += "（剩 %d）" % int(r["left_hp"])
		cells.append(cell)
	var hid: Array[String] = []
	var h := Mod30Choice.hidden(d, cfg)
	for k in h:
		hid.append("%s %s" % [k, h[k]])
	return "| %s | %s | %s | %s | %s |" % [a, role, cname, "<br>".join(cells), ", ".join(hid) if not hid.is_empty() else "—"]
