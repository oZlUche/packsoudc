## P07-L2-20 the phalera swap preview (nothing is saved, no battle, run or account is touched):
##     godot --headless --path . --script res://tools/p07/p07_marcus_honor_preview.gd -- --table
##                                                             <- A1: the stage table read from the config, the sample
##                                                                boards, every case's before / after and refusal
## Exit 0 = the table was written, every case gave what the card asks for, and the item uid counter, the global random
## stream and every file under user:// (logs and caches left out) are as before.
extends CliTool

const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")

const SEED := 20261220

var _bad := 0


static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		print("usage: -- --table")
		finish(2)
		return
	var files := user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	S.items_db()
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 不符 %d 处" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", _bad])
	finish(0 if same_rand and same_uid and same_files and _bad == 0 else 1)


static func names(sample: Dictionary, rows: Array) -> String:
	var parts := S.shorts(sample, rows)
	return "、".join(parts) if not parts.is_empty() else "—"


static func cells_text(list: Array) -> String:
	var parts := PackedStringArray()
	for c in list:
		parts.append("(%d,%d)" % [c.x, c.y])
	return " ".join(parts) if not parts.is_empty() else "—"


static func stage_text(v: Dictionary) -> String:
	return "%d 点 %s" % [int(v["points"]), v["name"]]


func table() -> String:
	var out := PackedStringArray()
	var d := S.items_db().get_def(P.PIN_ID)
	out.append("# P07-L2-20 A1 · 军功牌换位差异表\n")
	out.append("工具：`godot --headless --path . --script res://tools/p07/p07_marcus_honor_preview.gd -- --table`。全部读实际配置"
		+ "（`legion_phalera.json`、`marcus.json`）与实际判定（`GrowthProfile.adjacency_of`、`BattleCompiler._lit_neighbors`、"
		+ "`give_mult_of`、`GridInventory.layout_copy`），副本上比较，预览不记军功、不动原棋盘。\n")
	out.append("## 1 阶位表（实际配置）\n")
	out.append("| 点数 | 阶位 | 下一门槛 | 覆盖相对格 | 圈内武器加成 | 铜阶仅位置 |")
	out.append("|---:|---|---|---:|---|---|")
	for pts in [0, 2, 3, 7, 8, 14, 15, 24, 25]:
		var r := P.stage_row(d, pts)
		var nxt := "%d %s（差 %d）" % [int(r["next_after"]), r["next_name"], int(r["left"])] if int(r["next_after"]) >= 0 else P.text("full")
		out.append("| %d | %s | %s | %d | %s | %s |" % [pts, r["name"], nxt, (r["cells"] as Array).size(),
			P.mods_text(r["mods"]) if not (r["mods"] as Array).is_empty() else "无", "是" if bool(r["position_only"]) else "否"])
	out.append("\n与卡面表逐阶一致（0/3/8/15/25，四邻/八格/十二格，5/10/15/20%），无差异需报主线。\n")
	out.append("## 2 样例棋盘\n")
	out.append("M 军功牌，1～5 匕首 K1～K5，S 格挡小盾 S1，A/B/C/D 为该包的空格，`.` 未铺包，`#` 缺格。\n")
	for name in ["loan_empty", "loan_items", "masked", "belt", "anchored"]:
		var s := S.build(name)
		out.append("**%s**（%s，空格 %d）\n" % [name, "实际摆法" if S.SAMPLES[name] == S.REAL else "构造", P.free_cells(s["board"]).size()])
		out.append("```text\n%s\n```\n" % "\n".join(S.diagram(s)))
	out.append("## 3 有物盘原位逐阶\n")
	out.append("| 点数 | 阶位 | 实际覆盖格 | 裁切 | 受益（命中格） | 圈内非受益 | 加成 | 空格 |")
	out.append("|---:|---|---|---|---|---|---|---:|")
	var items := S.build("loan_items")
	for pts in [0, 3, 8, 15, 25]:
		var v := P.view(items["board"], S.PIN_UID, pts)
		var lit := PackedStringArray()
		for e in v["lit"]:
			lit.append("%s（%d）" % [S.short_of(items, int(e["uid"])), int(e["hits"])])
		var skip := PackedStringArray()
		for e in v["skipped"]:
			skip.append("%s：%s" % [S.short_of(items, int(e["uid"])), P.text(String(e["why"]))])
		out.append("| %d | %s | %s | %s | %s | %s | %s | %d |" % [pts, v["name"], cells_text(v["cells"]), cells_text(v["clipped"]),
			"、".join(lit) if not lit.is_empty() else "—", "、".join(skip) if not skip.is_empty() else "—",
			P.text("position_only") if bool(v["position_only"]) else P.mods_text(v["mods"]), int(v["free"])])
	out.append("\n金阶 8 点时的圈（`+` 为圈内无受益格）：\n")
	out.append("```text\n%s\n```\n" % "\n".join(S.diagram(items, null, P.view(items["board"], S.PIN_UID, 8)["cells"])))
	out.append("## 4 样例逐条（当前 → 试摆）\n")
	out.append("| 样例 | 样本 | 输入 | 阶位 | 位置 | 空格 | 新增 | 保留 | 失去 | 拒绝 | 核对 |")
	out.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for c in S.CASES:
		var r := S.run(c)
		var res: Dictionary = r["res"]
		var s: Dictionary = r["sample"]
		var miss := S.misses(r)
		if not miss.is_empty():
			_bad += 1
		var check := "✓" if miss.is_empty() else "✗ " + "；".join(PackedStringArray(miss))
		var input := _input_text(c)
		if String(c["kind"]) == "view":
			out.append("| %s | %s | %s | %s | (%d,%d) | %d | %s | — | — | — | %s |" % [c["id"], c["sample"], input, stage_text(res),
				res["at"].x, res["at"].y, int(res["free"]), names(s, res["lit"]), check])
			continue
		var b: Dictionary = res["before"]
		var a: Dictionary = res["after"]
		out.append("| %s | %s | %s | %s → %s | (%d,%d) → (%d,%d) | %d → %d | %s | %s | %s | %s | %s |" % [c["id"], c["sample"], input,
			stage_text(b), stage_text(a), b["at"].x, b["at"].y, a["at"].x, a["at"].y, int(b["free"]), int(a["free"]),
			names(s, res["gained"]), names(s, res["kept"]), names(s, res["lost"]),
			"%s「%s」" % [res["why"], P.text(String(res["why"]))] if String(res["why"]) != "" else "—", check])
	out.append("\n拒绝的样例「试摆」列都等于「当前」列（位置、阶位、空格、名单都不变），不沿用上一次合法试摆。")
	out.append("`back_out` 先把军功牌移进 A 中心（17 → 16），再从那里预览移回原位（16 → 17）。")
	out.append("`7_elite_win` 只预览下一场：7 点赢精英 +3 到 10，银升金，K3 进圈；不回写上一场，不发军功。\n")
	out.append("## 5 操练（与增益圈分列）\n")
	out.append("| 物品 | 修正 | 重量 | 金阶移到 (0,2) 后仍有 |")
	out.append("|---|---|---|---|")
	var moved := P.trial_board(items["board"], S.PIN_UID, 8, Vector2i(0, 2))
	var after_ids: Array = P.drill_rows(moved, S.marcus()).map(func(e): return int(e["uid"]))
	for e in P.drill_rows(items["board"], S.marcus()):
		out.append("| %s | %s | %d%% | %s |" % [S.short_of(items, int(e["uid"])), P.mods_text(e["mods"]), int(e["weight_pct"]),
			"是" if after_ids.has(int(e["uid"])) else "否"])
	out.append("\n盾 S1 与军功牌没有操练；K1、K2 移出圈后仍有操练。只报配置里写明的修正，不估算整场输出。")
	return "\n".join(out)


static func _input_text(c: Dictionary) -> String:
	match String(c["kind"]):
		"view":
			return "%d 点原位" % int(c["points"])
		"move":
			return "%d 点移到 (%d,%d)" % [int(c["points"]), c["at"].x, c["at"].y]
		"back":
			return "%d 点移到 (%d,%d) 再移回" % [int(c["points"]), c["at"].x, c["at"].y]
		"stage":
			return "%d → %d 点原位" % [int(c["points"]), int(c["to"])]
		"win":
			return "%d 点胜%s" % [int(c["points"]), {"battle": "普通战", "elite": "精英", "core": "核心"}.get(String(c["type"]), String(c["type"]))]
	return ""
