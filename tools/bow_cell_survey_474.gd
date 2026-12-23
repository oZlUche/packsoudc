## 474：弓弩与同档近战的「每格伤害」对照。用 151 的战斗力估算（[PowerEstimate]）取每件武器的基础每秒伤害 B（含暴击期望、耐力可持续系数）
## 与总战斗力 P（再加上附带规则的估值）；弓弩另算「装上每种箭」时的 B —— 每一箭 = 弓自身伤害 + 箭的伤害 + 箭的真实伤害
## （[method BattleCompiler.loaded_entry_of]），箭的附带状态（灼烧 / 中毒 / 流血）不进数，表里单列。
## 格数两种口径：弓身格（弓自己占的格），弓身 + 装箭格（箭压在弓的缺口里，整块占地）。只打印，不改数。
##
##     godot --headless --path . --script res://tools/bow_cell_survey_474.gd -- [--out=路径.md]
extends CliTool

const TARGET := 0.85
const ARROWS: Array[StringName] = [&"arrows", &"iron_arrows", &"serrated_arrows", &"poison_arrows", &"fire_arrows", &"piercing_arrows"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var items := ItemDatabase.new()
	items.load_dir()
	var w := PowerWeights.load_from()
	var arrow_rows := {}
	var md := "# 474 弓弩每格伤害对照\n\n## 箭（一箭加多少）\n\n| 箭 | 稀有度 | 伤害 | 真实伤害 | 打中附带 |\n|---|---|---|---|---|\n"
	for a in ARROWS:
		var d := items.get_def(a)
		if d == null:
			continue
		var e := BattleCompiler.loaded_entry_of(d, 0)
		arrow_rows[a] = e
		var app: Dictionary = e.get("applies", {})
		md += "| %s | %d | %.1f | %.1f | %s |\n" % [d.display_name, d.rarity, StatMath.to_float(e["damage"]), StatMath.to_float(e["true"]), String(app.get("buff", "")) if not app.is_empty() else "—"]
	var melee := {}     # 稀有度 → [{name, b_cell, p_cell}]
	var bows: Array = []
	for id in items.all_ids():
		var d := items.get_def(id)
		if d == null or not d.tags.has(&"weapon") or d.is_blessed() or d.rarity > 4 or d.tags.has(&"staff") or d.tags.has(&"magic_staff"):
			continue
		var est := PowerEstimate.estimate(d, w)
		var cells := maxi(1, d.cell_count())
		if d.tags.has(&"ranged"):
			var load_n := d.adjacency.load_cells.size() if d.adjacency != null else 0
			var row := {"name": d.display_name, "id": String(id), "rarity": d.rarity, "cells": cells, "load": load_n, "b": est.base, "p": est.power, "hz": est.hz, "sustain": est.sustain, "wf": est.weight_factor, "with": {}}
			for a in arrow_rows:
				var e: Dictionary = arrow_rows[a]
				row["with"][a] = est.base + est.hz * est.sustain * (StatMath.to_float(e["damage"]) + StatMath.to_float(e["true"]))
			bows.append(row)
		else:
			if not melee.has(d.rarity):
				melee[d.rarity] = []
			melee[d.rarity].append({"name": d.display_name, "b_cell": est.base / cells, "p_cell": est.power / cells})
	md += "\n## 近战各档每格（中位数；法杖不算）\n\n| 稀有度 | 件数 | B/格 中位 | B/格 四分位 | P/格 中位 |\n|---|---|---|---|---|\n"
	var med := {}
	for r in range(0, 5):
		if not melee.has(r):
			continue
		var bs: Array = []
		var ps: Array = []
		for m in melee[r]:
			bs.append(m["b_cell"])
			ps.append(m["p_cell"])
		bs.sort()
		ps.sort()
		med[r] = {"b": _q(bs, 0.5), "p": _q(ps, 0.5)}
		md += "| %d | %d | %.2f | %.2f–%.2f | %.2f |\n" % [r, bs.size(), _q(bs, 0.5), _q(bs, 0.25), _q(bs, 0.75), _q(ps, 0.5)]
	bows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["rarity"] < b["rarity"] if a["rarity"] != b["rarity"] else a["id"] < b["id"])
	md += "\n## 弓弩每格 ÷ 同档近战中位（B 口径）\n\n「空」= 没装箭；其余是装满这一种箭。前一个数按弓身格，括号里按弓身 + 装箭格。\n\n"
	md += "| 弓弩 | 档 | 弓身格 | 装箭格 | 空 | 木箭 | 铁箭 | 锯齿箭 | 毒箭 | 火箭 | 破甲箭 |\n|---|---|---|---|---|---|---|---|---|---|---|\n"
	for b in bows:
		var r := int(b["rarity"])
		if not med.has(r):
			continue
		var base := float(med[r]["b"])
		var line := "| %s | %d | %d | %d | %s |" % [b["name"], r, b["cells"], b["load"], _ratio(float(b["b"]), b, base)]
		for a in ARROWS:
			line += " %s |" % (_ratio(float(b["with"][a]), b, base) if b["with"].has(a) else "—")
		md += line + "\n"
	md += "\n## 同一张表的 P 口径（连附带规则一起估，箭的附带状态仍不进数）\n\n| 弓弩 | 档 | 空 | 木箭 | 铁箭 | 火箭 | 破甲箭 |\n|---|---|---|---|---|---|---|\n"
	for b in bows:
		var r := int(b["rarity"])
		if not med.has(r):
			continue
		var pbase := float(med[r]["p"])
		var line := "| %s | %d | %s |" % [b["name"], r, _ratio(float(b["p"]), b, pbase)]
		for a in [&"arrows", &"iron_arrows", &"fire_arrows", &"piercing_arrows"]:
			line += " %s |" % _ratio(float(b["p"]) + float(b["with"][a]) - float(b["b"]), b, pbase)
		md += line + "\n"
	md += "\n## 建议：只改弓（不含弩）的伤害，让「弓 + 木箭」的 P/弓身格 = 同档近战中位的 %.2f\n\n| 弓 | 档 | 伤害倍数 k | 改后 木箭 | 铁箭 / 火箭 | 破甲箭 |\n|---|---|---|---|---|---|\n" % TARGET
	for b in bows:
		var r := int(b["rarity"])
		if not med.has(r) or String(b["id"]).contains("crossbow"):
			continue
		var target := TARGET * float(med[r]["p"]) * float(b["cells"])
		var wood := float(b["with"][&"arrows"]) - float(b["b"])
		var bw := float(b["b"]) * float(b["wf"])
		var k := (target - wood - (float(b["p"]) - bw)) / bw if bw > 0.0 else 0.0
		var p_new := float(b["p"]) + (k - 1.0) * bw
		var cells := float(b["cells"]) * float(med[r]["p"])
		md += "| %s | %d | ×%.2f | %.2f | %.2f | %.2f |\n" % [b["name"], r, k, (p_new + wood) / cells,
			(p_new + float(b["with"][&"iron_arrows"]) - float(b["b"])) / cells, (p_new + float(b["with"][&"piercing_arrows"]) - float(b["b"])) / cells]
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
	print(md)
	finish(0)


func _ratio(dps: float, b: Dictionary, base: float) -> String:
	if base <= 0.0:
		return "—"
	var c := float(b["cells"])
	var c2 := c + float(b["load"])
	return "%.2f（%.2f）" % [dps / c / base, dps / c2 / base]


func _q(sorted: Array, q: float) -> float:
	if sorted.is_empty():
		return 0.0
	return float(sorted[clampi(int(round(q * (sorted.size() - 1))), 0, sorted.size() - 1)])
