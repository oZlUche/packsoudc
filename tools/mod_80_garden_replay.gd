## MOD-80 花匠动作簿前后表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_80_garden_replay.gd -- --out table.md
## 关被动时买入并借地、开后采收并接枝、生吃；关借地后逐笔撤销、存读两轮、逐笔重做，每步与当时快照对照；原 undone() 对照。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const G := preload("res://core/run/mod_70/mod70_garden.gd")
const B := preload("res://core/run/mod_80/mod80_book.gd")
const U := preload("res://core/run/mod_80/mod80_garden.gd")


static func _row(label: String, p: P07GardenerSeedPractice, cfg: Mod21Config, st: Dictionary, want: Variant) -> String:
	var f := U.facts(p, cfg, st)
	var held := 0
	for q in p.pieces():
		if bool(q["held"]):
			held += 1
	var same := "—"
	if want is Dictionary:
		same = "一致" if String((want as Dictionary)["digest"]) == String(f["digest"]) and (want as Dictionary)["gold"] == f["gold"] else "不同"
	return "| %s | %d | %d | %d | %d | %s | %s | %s |" % [label, held, int(f["gold"]), int(f["xp"]), int(f["shield"]),
		"可" if bool(f["graft"]["enabled"]) else String(f["graft"]["reason"]), String(f["digest"]).substr(0, 8), same]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var lines: Array[String] = ["# MOD-80 花匠动作簿前后表", "", "持 06P3 / 06P4 / 06S3 / 06S4；盾按该步所用配置。", "",
		"| 步骤 | 在手件 | 钱 | 经验 | 种类盾 | 接枝 | 记录摘要 | 与当时 |", "|---|---|---|---|---|---|---|---|"]
	var p := P.open(["06P3", "06P4", "06S3", "06S4"])
	var st := B.open(p)
	var c_off := B.config({"gather.transplant": false, "gather.taste": false})
	var c_on := B.config({})
	var snaps: Array = [U.facts(p, c_off, st)]
	var cfgs: Array = [c_off]
	lines.append(_row("起点（关 06P3 / 06P4）", p, c_off, st, null))
	U.search(p, c_off, st, "o1")
	snaps.append(U.facts(p, c_off, st)); cfgs.append(c_off)
	lines.append(_row("1 普通点 o1（关被动）", p, c_off, st, null))
	U.buy(p, c_off, st, "m1", ["black_bean"])
	var bean := int(p.event()["uids"][0])
	snaps.append(U.facts(p, c_off, st)); cfgs.append(c_off)
	lines.append(_row("2 买黑豆（关被动）", p, c_off, st, null))
	U.soil(p, c_off, st, "d1", G.soil_look(p, c_off, bean)["ticket"])
	snaps.append(U.facts(p, c_off, st)); cfgs.append(c_off)
	lines.append(_row("3 借地 d1", p, c_off, st, null))
	U.search(p, c_on, st, "n2")
	var fresh: Array = p.event()["uids"]
	snaps.append(U.facts(p, c_on, st)); cfgs.append(c_on)
	lines.append(_row("4 采收 n2（全开）", p, c_on, st, null))
	U.graft(p, c_on, st, "g1", G.graft_look(p, c_on, int(fresh[1]), int(p.pieces()[2]["uid"]))["ticket"])
	snaps.append(U.facts(p, c_on, st)); cfgs.append(c_on)
	lines.append(_row("5 接枝 g1", p, c_on, st, null))
	U.eat(p, c_on, st, int(p.pieces()[1]["uid"]))
	snaps.append(U.facts(p, c_on, st)); cfgs.append(c_on)
	lines.append(_row("6 生吃", p, c_on, st, null))
	var naive := p.undone()
	lines.append("| 原 undone()（今天的牌重跑 1–5） | — | %d | %d | — | — | %s | %s |" % [naive.gold(), int(naive.record["xp"]),
		B.digest(naive.record).substr(0, 8), "一致" if B.digest(naive.record) == String(snaps[5]["digest"]) else "不同"])
	lines.append_array(["", "## 关借地后撤销 / 存读两轮 / 重做（盾按该笔当时配置）", "",
		"| 步骤 | 在手件 | 钱 | 经验 | 种类盾 | 接枝 | 记录摘要 | 与当时 |", "|---|---|---|---|---|---|---|---|"])
	var c_soil := B.config({"deal.soil": false})
	for k in range(6, 0, -1):
		var why := String(U.undo(p, st)["why"])
		lines.append(_row("撤第 %d 笔%s" % [k, "" if why == "" else "（%s）" % why], p, cfgs[k - 1], st, snaps[k - 1]))
	lines.append("| 撤后再交 d1 | — | — | — | — | — | %s | — |" % String(U.soil(p, c_soil, st, "d1", {})["why"]))
	for n in 2:
		var got := Mod80Run.round_trip(p, c_soil, st)
		p = got[0]
		c_soil = got[1]
		st = got[2]
	lines.append("| 存读两轮 | — | — | — | — | — | 修订 %d | — |" % int(st["rev"]))
	for k in range(1, 7):
		var why := String(U.redo(p, st)["why"])
		lines.append(_row("重做第 %d 笔%s" % [k, "" if why == "" else "（%s）" % why], p, cfgs[k], st, snaps[k]))
	var again := U.soil(p, c_soil, st, "d1", {})
	lines.append("| 重做后再交 d1 | — | %d | — | — | — | 回首次：%s | — |" % [p.gold(), str(bool(again["replay"]))])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
