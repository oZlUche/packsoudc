## MOD-21 同起点前后表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_21_garden.gd > table.md
## L2-11 原演练同一起点、同一串动作（Mod21Run.sample，中途两次存读）× 关法：逐件来源、入囊原因、亲采、经验、用牌、金、下战盾。退出码 0。
extends SceneTree

const OFFS := [
	["（全开）", []], ["关尝鲜 06P4", ["gather.taste"]], ["关移种 06P3", ["gather.transplant"]],
	["只开借地 06S3", ["gather.transplant", "gather.taste", "harvest.graft"]],
	["只开接枝 06S4", ["gather.transplant", "gather.taste", "deal.soil"]],
	["全关", ["gather.transplant", "gather.taste", "deal.soil", "harvest.graft"]],
]


func _init() -> void:
	var out: Array[String] = ["# MOD-21 同起点对照（L2-11 原演练，真服务）", "",
		"起点：持 06P3 / 06P4 / 06S3 / 06S4；构造普通点红莓果（注明）→ 搜 n3 → 存读 → 接枝（舍山药换赠品山梨）→ 吃自然蜜瓜、普通莓果 → 买蜜柚借地 → 第一战 → 存读两次 → 吃山梨、买的蜜柚、自带蜜柚 → 第二战。", "",
		"| 关法 | 接枝 / 借地 | 自然蜜瓜 | 普通莓果 | 赠品山梨 | 买的蜜柚 | 自带蜜柚 | 经验 | 尝鲜历史 | 用牌 | 金 | 两战种类 / 盾 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"]
	for row in OFFS:
		var raw := {}
		for k in row[1]:
			raw[String(k)] = false
		var s := Mod21Run.sample(Mod21Config.from(raw))
		var steps: Dictionary = {}
		for st in s["steps"]:
			steps[String(st[0])] = String(st[1])
		var cells: Array[String] = []
		for u in ["7", "4", "3", "8", "2"]:
			var e: Dictionary = s["eats"][u]
			cells.append("%s · %s · %d" % [String(e["src"]), "计入" if bool(e["counted"]) else "不计", int(e["xp"])])
		out.append("| %s | %s / %s | %s | %d | %s | %s | %d | %s / %s |" % [row[0], _ok(steps["graft"]), _ok(steps["soil"]),
			" | ".join(cells), int(s["xp"]), ",".join(s["p4"]), ",".join(s["uses"]), int(s["gold"]),
			"%d→%d" % [s["kinds"][0], s["kinds"][1]], "%d→%d" % [s["shield"][0], s["shield"][1]]])
	out.append("")
	out.append("格内：来源 · 生吃前是否计入 · 经验。构造件只有普通莓果一件（固定普通点没有可生吃样本）。")
	print("\n".join(out))
	quit(0)


static func _ok(why: String) -> String:
	return "成" if why == "" else why
