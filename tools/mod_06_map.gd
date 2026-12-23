## MOD-06 A2 对照表：生成图（free_mode）与固定图（slice_ruins）各跑全部场景，打印 Markdown 表。
##   godot --headless --path . --script res://tools/mod_06_map.gd [-- --seed=7 --out=path.md]
extends SceneTree

const CHAPTERS := ["free_mode", "slice_ruins"]


func _initialize() -> void:
	var p_seed := 7
	var out_path := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			p_seed = int(a.substr(7))
		elif a.begins_with("--out="):
			out_path = a.substr(6)
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	var content := {"items": items, "enemies": enemies, "sets": sets}
	var diff_def := load(ContentPaths.asset_file("difficulties", "ascension_10")) as DifficultyDef
	var who := load(ContentPaths.asset_file("characters", "marcus")) as CharacterDef
	var lines: Array[String] = []
	lines.append("# MOD-06 同种子对照（种子 %d，难度 ascension_10，角色 marcus）" % p_seed)
	lines.append("")
	lines.append("| 图 | 场景 | 拒绝 | 改动点 | 预期外 | 点/边同 | 倒计时 原→候 | 关点 原→候 | 超时失败 | 走路倍数 原→候 | 负重级 原→候 | 猎手 原→候 | 侵蚀 原→候 | 实例号/随机流/钱同 | 事件点 原→候 |")
	lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for cid in CHAPTERS:
		var ch := load(ContentPaths.asset_file("chapters", cid)) as ChapterDef
		for scene in Mod06Matrix.SCENES:
			var r := Mod06Matrix.run_scene(content, ch, p_seed, scene, diff_def, who)
			if r.get("cand") == null or r.get("base") == null:
				lines.append("| %s | %s | %s | | | | | | | | | | | | |" % [cid, scene.name, str(r.get("rejected"))])
				continue
			var d: Dictionary = r.diff
			var want_ids := Mod06Matrix.expected_changes(r.base, Mod06Config.from(scene.raw), r.cand)
			var extra: Array = (d.changed as Array).filter(func(i: int) -> bool: return not want_ids.has(i))
			var cb: Dictionary = r.clock_base
			var cc: Dictionary = r.clock_cand
			var sb: Dictionary = r.streams_base
			var sc: Dictionary = r.streams_cand
			var same_streams: bool = sb.next_uid == sc.next_uid and sb.rng == sc.rng and sb.coins == sc.coins and sb.board_uids == sc.board_uids
			lines.append("| %s | %s | — | %d | %s | %s | %d→%d | %d→%d | %s→%s | %d→%d | %d→%d | %s→%s | %s→%s | %s | %d→%d |" % [
				cid, scene.name, (d.changed as Array).size(), str(extra) if not extra.is_empty() else "无",
				"是" if d.same_ids and d.same_edges else "否", cb.limit, cc.limit, cb.closing_extract, cc.closing_extract,
				_yn(cb.time_out), _yn(cc.time_out), cb.travel_mult, cc.travel_mult, r.enc_base, r.enc_cand,
				_yn(cb.hunters), _yn(cc.hunters), _yn(cb.erosion), _yn(cc.erosion), "是" if same_streams else "否",
				sb.events, sc.events])
	lines.append("")
	lines.append("## 07 点位、可交互命令及代价（free_mode 全开 / 全关，种子 %d）" % p_seed)
	var free := load(ContentPaths.asset_file("chapters", "free_mode")) as ChapterDef
	for scene in Mod06Matrix.SCENES.filter(func(x: Dictionary) -> bool: return x.name == "default" or x.name == "all_off"):
		var r := Mod06Matrix.run_scene(content, free, p_seed, scene, diff_def, who)
		lines.append("")
		lines.append("### %s" % scene.name)
		lines.append("")
		lines.append("| 点 | 类型 | 原类型 | 关闭键 / 原因 | 进入耗时 | 命令（代价） |")
		lines.append("|---|---|---|---|---|---|")
		for row in Mod06Actions.table(r.cand):
			var cmds: Array = (row.commands as Array).map(func(c: Dictionary) -> String:
				return "%s(步%d 钱%d 险%s)" % [c.cmd, c.steps, c.coins, str(c.risk)])
			lines.append("| %d | %s | %s | %s | %d | %s |" % [row.id, row.type, row.original if row.original != "" else "—",
				("%s / %s" % [row.off_key, row.off_reason]) if row.off_key != "" else "—", row.enter_steps,
				"、".join(cmds) if not cmds.is_empty() else "只能走过"])
	var text := "\n".join(lines) + "\n"
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)


static func _yn(v: bool) -> String:
	return "是" if v else "否"
