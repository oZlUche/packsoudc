## MOD-376：原地等待预览与实走逐项表（[Mod376WaitCheck]）。只读，不改 ActionPreview。
## 每个种子 × 进阶档 × 等几点 × 全图侵蚀开 / 关：同一局预览（存档逐字不变），读档副本走原等待入口，逐项对。
##
##     godot --headless --path . --script res://tools/mod_376_wait_table.gd -- [--out=路径.md]
extends CliTool

const AP := preload("res://tests/run/test_action_preview.gd")


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var c := TestSupport.load_content("free_mode", ["hunter_defs"])
	var lines: Array[String] = ["## MOD-376 原地等待：预览 vs 实走", "",
		"开局后先让猎手出现、钱包 +50；行动钟拨到 9（进阶多扣跨整数）。「侵蚀」= 全图侵蚀到顶。体力 / 金币写「必然 + 可能 → 实扣」。", "",
		"| 种子 | 进阶 | 侵蚀 | 等 | 行动点 预览/实 | 倒计时 预览/实 | 侵蚀档 预览/实 | 体力 | 金币 | 说到的猎手 | 看得见 / 看不见 | 预览不改档 | 结束 | 对上 |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
	var n := 0
	var bad := 0
	for s in [3, 5, 7, 9, 11, 19]:
		for asc in [&"ascension_3", &"ascension_7", &"ascension_9"]:
			for eroded in [false, true]:
				for wait in [1, 2, 3, 5]:
					var d := AP.Asc._by_id(asc)
					var r := RunState.start(c.chapter, s, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d,
						c.hunter_defs) if d != null else null
					if r == null:
						continue
					if r.phase == RunState.Phase.PICK_SPAWN:
						for id in r.map.node_ids():
							if r.map.get_node(id).type == &"spawn" and r.pick_spawn(id):
								break
					if r.hunters != null and not r.hunters.has_spawned:
						r.hunters.spawn()
					if r.wallet != null:
						r.wallet.earn(50, &"test")
					r.travel.clock.total = 9
					if eroded and r.travel.erosion != null:
						r.travel.erosion.eroded_bands = r.travel.erosion.max_band
					var q := Mod376WaitCheck.quote(r, wait)
					var real := Mod376WaitCheck.wait_real(Mod376WaitCheck.copy(r), wait)
					var cmp := Mod376WaitCheck.compare(q, real)
					var p: Dictionary = q["p"]
					var a: Dictionary = real["before"]
					var b: Dictionary = real["after"]
					var vis := (a["hunters"] as Array).filter(func(h): return bool(h["visible"])).size()
					n += 1
					bad += 0 if bool(cmp["ok"]) and bool(q["untouched"]) else 1
					lines.append("| %d | %s | %s | %d | %d/%d | %d/%d | %d/%d | %d+%d→%d | %d+%d→%d | %s | %d / %d | %s | %s | %s |" % [s, String(asc).trim_prefix("ascension_"),
						"是" if eroded else "否", wait, p[ActionPreview.ACTIONS], int(b["total"]) - int(a["total"]), p[ActionPreview.COUNTDOWN],
						int(b["cd_spent"]) - int(a["cd_spent"]), q["bands"], b["bands"], p[ActionPreview.VITALITY], p[ActionPreview.VITALITY_MAYBE],
						real["vit_erosion"], p[ActionPreview.MONEY], p[ActionPreview.MONEY_MAYBE], real["coins_erosion"],
						"、".join(p[ActionPreview.HUNTERS]) if not (p[ActionPreview.HUNTERS] as Array).is_empty() else "—", vis,
						(a["hunters"] as Array).size() - vis, "是" if q["untouched"] else "否", "是" if cmp["ended"] else "否", "是" if cmp["ok"] else "否"])
	lines.insert(4, "共 %d 行，对不上 %d 行。" % [n, bad])
	lines.insert(5, "")
	var md := "\n".join(lines) + "\n"
	var out := String(opts.get("out", ""))
	if out != "":
		DirAccess.make_dir_recursive_absolute(out.get_base_dir())
		if not write_text(out, md):
			return
		print("写好了 %s（%d 行，对不上 %d）" % [out, n, bad])
	else:
		print(md)
	finish(0)
