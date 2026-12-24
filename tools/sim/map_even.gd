## MAP-EVEN-01：七张主图各带十二套构筑走完整局，量五样：撤离几成、净带出价值（只算撤离的，扣掉带进去的）、用掉几成行动钟、
## 打了几场、倒在哪种点上。普通难度、中图、白天、没有天候；机器人是 [InsightBench] 的 careful（留得住回头路才走），不找首领。
## 包固定拼满整块棋盘，免得比的是谁的包大。一局一行写进 JSON，配对比较靠同一张种子表。
## godot --headless --path . --script res://tools/sim/map_even.gd -- <主图 id，逗号隔开或 all> <每套几局> <输出.json>
extends CliTool

const Kits := preload("res://tools/sim/boss_kits.gd")
const MAPS := ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford", "tangled_wood", "stranded_hulk"]
## 安德烈乌斯的 7×6 正好铺满
const BAGS := [["war_pack", Vector2i(0, 0)], ["bag_leather", Vector2i(4, 0)], ["war_pack", Vector2i(0, 3)], ["bag_leather", Vector2i(4, 3)]]
const WHO := "andreus"
## 出门带的钱：够付一次撤离费，还剩一点应付路上收钱的（玩家可以卖东西，机器人不会）
const FUNDS := 120


func run() -> void:
	var a := OS.get_cmdline_user_args()
	var maps: Array = MAPS if a[0] == "all" else Array(a[0].split(","))
	var runs := int(a[1])
	var ctx := InsightBench.content()
	var who := ContentPaths.load_asset("characters", WHO) as CharacterDef
	var kits := {}
	for kit: String in Kits.KITS:
		var board := SameRoad.board_for(who, ctx["items"])
		for b: Array in BAGS:
			if not board.place(ItemInstance.create(ctx["items"].get_def(StringName(String(b[0])))), b[1], 0):
				push_error("包放不下 %s" % b[0])
		for id: String in Kits.KITS[kit]:
			if not board.try_add(ItemInstance.create(ctx["items"].get_def(StringName(id))), true):
				push_error("%s 摆不下 %s" % [kit, id])
		kits[kit] = RunState.layout_of(board)
	var out: Array[Dictionary] = []
	print("| 图 | 撤离 | 净带出 | 行动钟 | 打赢 | 精英 | 搜索 | 倒在 |\n|---|---:|---:|---:|---:|---:|---:|---|")
	## 每套装备走自己的一批种子：同一张图换装备走出来差不多，全用一批等于只量了几张图
	for map: String in maps:
		var rows: Array[Dictionary] = []
		for kit: String in kits:
			for i in runs:
				var row := InsightBench.play(ctx, {"chapter": map, "character": WHO, "preset": "", "layout": kits[kit], "scale": "medium",
					"seed": 1000 + kits.keys().find(kit) * 1000 + i, "funds": FUNDS, "strategy": "careful", "skip_core": true})
				row.merge({"map": map, "kit": kit})
				rows.append(row)
		out.append_array(rows)
		print(line(map, rows))
	var f := FileAccess.open(a[2], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	finish(0)


static func line(map: String, rows: Array[Dictionary]) -> String:
	var home := rows.filter(func(r: Dictionary) -> bool: return r["outcome"] == "extracted")
	var fell := {}
	for r: Dictionary in rows:
		if r["outcome"] != "extracted":
			var at := "%s/%s" % [r["at"], r["reason"] if r["outcome"] != "stuck" else "stuck"]
			fell[at] = int(fell.get(at, 0)) + 1
	var mean := func(list: Array, key: String) -> float:
		return list.reduce(func(t: float, r: Dictionary) -> float: return t + float(r[key]), 0.0) / maxi(1, list.size())
	return "| %s | %.1f%% | %.0f | %.0f%% | %.1f | %.1f | %.1f | %s |" % [map, 100.0 * home.size() / rows.size(), mean.call(home, "loot_net"),
		100.0 * mean.call(rows, "clock"), mean.call(rows, "battles"), mean.call(rows, "elites"), mean.call(rows, "searches"), JSON.stringify(fell)]
