## MOD-26 趁乱脱身开关前后的对照表（L2-16 演练真跑，不存档、不碰实局支付）：
##     godot --headless --path . --script res://tools/mod_26_chaos.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/run/mod_26/mod26_chaos_keys.gd")
const R := preload("res://core/run/mod_26/mod26_chaos_rules.gd")
const H := preload("res://core/run/mod_26/mod26_chaos_host.gd")
const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")

const SEED := 20261726


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _ctx(cells: int, weight: int, probe: int, rules: EncumbranceRules, capacity: int = 48) -> Dictionary:
	return {"cells": cells, "weight": weight, "capacity": capacity, "rules": rules, "probe": probe}


static func _row(label: String, h: Mod26ChaosHost, r: Dictionary) -> String:
	var p := h.p
	var f := R.facts(p.try_state)
	return "| %s | %s | %s | %d | %d | %s | %d | %s |" % [label, "通过" if bool(r.get("ok", false)) else "拒", String(r.get("why", "")),
		int(f["draws"]), p.left, ", ".join(PackedStringArray(p.bag.map(func(k): return String(P.loot_row(String(k))["id"])))),
		p.enc_no, p.stage]


static func table() -> String:
	var std := EncumbranceRules.standard()
	var lines: Array[String] = ["## 取数（上限 48）", "", "| 情形 | 实格 | 负重 | 探头 | 行 | 级 | 概率 |", "|---|---|---|---|---|---|---|"]
	var cases: Array = [["轻装一格有探头", _ctx(1, 40, 1, std)], ["探头 3 点", _ctx(1, 40, 3, std)], ["两件单格轻装无探头", _ctx(2, 40, 0, std)],
		["57", _ctx(1, 57, 0, std)], ["58", _ctx(1, 58, 0, std)], ["76", _ctx(1, 76, 0, std)], ["77", _ctx(1, 77, 0, std)],
		["105", _ctx(1, 105, 0, std)], ["106", _ctx(1, 106, 0, std)], ["关闭负重", _ctx(1, 40, 0, null)], ["无效容量", _ctx(1, 40, 0, std, 0)],
		["空手", _ctx(0, 40, 0, std)]]
	for c in cases:
		var od := R.odds(c[1])
		lines.append("| %s | %d | %d | %d | %s | %d | %d%% |" % [c[0], int(od["cells"]), int(od["weight"]), int(c[1]["probe"]), String(od["row"]),
			int(od["level"]), int(od["pct"])])
	lines.append_array(["", "85%% 取样：84 %s，85 %s" % ["成" if T.lands(85, 84) else "败", "成" if T.lands(85, 85) else "败"]])
	lines.append_array(["", "## 开关前后（同一样例种子）", "", "| 步 | 结果 | 理由 | 抽取次数 | 余量 | 保留物 | 遭遇 | 阶段 |", "|---|---|---|---|---|---|---|---|"])
	var p := P.open()
	var h := H.over(p, K.resolve({}))
	p.face()
	p.steal(P.loot_keys()[0])
	p.take()
	var old := h.preview()
	lines.append(_row("开着取一张预览", h, {"ok": old["why"] == "", "why": old["why"]}))
	h.res = K.resolve({K.KEY: false})
	lines.append(_row("关后交旧预览", h, h.submit(old)))
	lines.append(_row("关后新预览", h, {"ok": false, "why": h.preview()["why"]}))
	lines.append(_row("关后照常偷取", h, p.steal(P.loot_keys()[1])))
	p.take()
	h.res = K.resolve({})
	lines.append(_row("开回后交旧预览（之后又偷了一件）", h, h.submit(old)))
	var fresh := h.preview()
	lines.append(_row("开回后交新预览", h, h.submit(fresh)))
	h.res = K.resolve({K.KEY: false})
	lines.append(_row("关后重发已锁定的", h, h.submit(fresh)))
	lines.append(_row("结清", h, h.settle(p.enc_no)))
	lines.append(_row("再结清", h, h.settle(p.enc_no)))
	p.save()
	p.load_saved()
	p.save()
	p.load_saved()
	lines.append(_row("两次读回后重发", h, h.submit(fresh)))
	lines.append(_row("重入同敌", h, p.face()))
	h.res = K.resolve({})
	p.steal(P.loot_keys()[2])
	p.take()
	lines.append(_row("新遭遇交上一遭遇的预览", h, h.submit(fresh)))
	lines.append(_row("新遭遇交新预览", h, h.submit(h.preview())))
	lines.append_array(["", "调用记录：%s" % JSON.stringify(h.events)])
	return "\n".join(lines)
