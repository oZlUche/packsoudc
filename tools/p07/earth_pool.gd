## P07-0 大地牌池基线（只读）：开几局真实的局（不存档），按状态列出大地之神每张牌能不能出、为什么不能、进哪个候选，
## 再各抽 200 次普通选牌 / 质变位核对隐藏牌不进候选。写成 Markdown：
##     godot --headless --path . --script res://tools/p07/earth_pool.gd -- <输出.md>
extends CliTool

const STATES := ["default", "prereq", "all_quals", "brute", "faithless"]
const DRAWS := 200


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0] if args.size() > 0 else "user://earth_pool.md"
	var text := report()
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f == null:
		push_error("写不了 %s" % out)
		finish(1)
		return
	f.store_string(text)
	f.close()
	print("WROTE ", out)
	finish(0)


## 一局真实的局（自由模式章节、真实牌表与 buff 内容），奉 [param god]，按 [param state] 预先拿好牌
static func make(state: String) -> RunState:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var chapter: ChapterDef = load(ContentPaths.asset_file("chapters", "free_mode"))
	var chars := GameFlow.load_characters()
	var made: RunState = null
	for seed_ in range(1, 60):
		made = RunState.start(chapter, seed_, items, enemies, sets, [] as Array[StringName], RunBuffs.load_all(), [] as Array[StringName],
			chars[0] if not chars.is_empty() else null)
		if made != null:
			break
	if made == null:
		return null
	made.faith_defs = FaithDef.load_all()
	made.selected_faith = &"" if state == "faithless" else (&"brute" if state == "brute" else &"earth")
	var lv := LevelModule.of(made)
	var r := lv.rules()
	if state == "prereq":     # 前置都拿了：支柱、压缩（解开擎天一柱、提炼），各质变各拿一张（解开升级版）
		for cid in [EarthHeavenPerk.PILLAR, EarthHeavenPerk.COMPRESS]:
			lv.taken[String(cid)] = 1
		for cid in EarthPool.ids(r):
			if EarthPool.group_of(r, cid) == "qual":
				lv.taken[String(cid)] = 1
	elif state == "all_quals":     # 质变和升级版全拿完：质变位改出通用牌
		for cid in EarthPool.ids(r):
			if r.is_qual(cid):
				lv.taken[String(cid)] = 1
	return made


## 抽 [constant DRAWS] 次（普通选牌、质变位各一轮），返回 {normal: id→次数, qual: id→次数}
static func sample(r_run: RunState) -> Dictionary:
	var lv := LevelModule.of(r_run)
	var seen := {"normal": {}, "qual": {}}
	for kind in ["normal", "qual"]:
		for _i in DRAWS:
			for cid in lv._draw(3, [] as Array[String], kind == "qual"):
				var d: Dictionary = seen[kind]
				d[cid] = int(d.get(cid, 0)) + 1
	return seen


static func report() -> String:
	var lines: Array[String] = []
	lines.append("# P07-0 大地牌池基线")
	lines.append("")
	lines.append("由 `tools/p07/earth_pool.gd` 生成：真实开局（自由模式、真实牌表与 buff 内容），不存档。判定 = `LevelModule.eligible`，原因 = `EarthPool.why_not`（与判定逐张对照）。")
	lines.append("试摆期间出征前 BAN 可写范围：%s（不占单局禁用、重选次数）。暂不改牌池和卡组。" % ("空" if EarthPool.BAN_SCOPE.is_empty() else str(EarthPool.BAN_SCOPE)))
	var rules := LevelRules.load_rules()
	var groups := {}
	for cid in EarthPool.ids(rules):
		var g := EarthPool.group_of(rules, cid)
		groups[g] = int(groups.get(g, 0)) + 1
	lines.append("")
	lines.append("牌表分组（大地 %d 张）：%s。质变位出现在开局%s、等级 %s。" % [EarthPool.ids(rules).size(), groups,
		"" if rules.qual_opening else "（关）", str(rules.qual_levels)])
	for state in STATES:
		var one := make(state)
		if one == null:
			lines.append("\n## %s\n\n开局失败" % state)
			continue
		var lv := LevelModule.of(one)
		var tab := EarthPool.table(lv)
		var ok: Array[String] = []
		var why := {}
		for row in tab:
			if bool(row["eligible"]):
				ok.append("%s（%s）" % [row["id"], row["pool"]])
			else:
				var k := String(row["why"])
				(why.get_or_add(k, []) as Array).append(String(row["id"]))
		lines.append("\n## 状态 %s · 奉 `%s`" % [state, lv.god()])
		lines.append("")
		lines.append("- 可抽 %d 张：%s" % [ok.size(), ", ".join(ok)])
		var keys := why.keys()
		keys.sort()
		for k in keys:
			lines.append("- 不可抽 · `%s`：%s" % [k, ", ".join(PackedStringArray(why[k]))])
		lines.append("- 质变位有神的质变牌：%s；普通选牌里的通用牌 %d 张" % ["有" if lv.has_qual_pool() else "没有（改出通用牌）", EarthPool.generic_ids(lv).size()])
		var seen := sample(one)
		for kind in ["normal", "qual"]:
			var d: Dictionary = seen[kind]
			var earth := 0
			var hidden := 0
			for cid in d:
				if rules.god_of(StringName(cid)) == EarthPool.GOD:
					earth += 1
				if bool(rules.card(StringName(cid)).get("hidden", false)):
					hidden += 1
			lines.append("- 抽 %d 次%s：出现 %d 种，其中大地 %d 种，隐藏牌 %d 种" % [DRAWS, "普通选牌" if kind == "normal" else "质变位", d.size(), earth, hidden])
		one.dispose()
	return "\n".join(lines) + "\n"
