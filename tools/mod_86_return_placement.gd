## MOD-86 返程落地安置与演出前后表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_86_return_placement.gd -- --out table.md
## 挤地面样本（地上两格）：三模式存放与演出；多件等待后逐件补放；读回两轮与归属核对。退出码 0。
extends SceneTree

const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const U := preload("res://core/run/mod_86/mod86_place.gd")

const AT := 4


static func _store(p: P07ScavengerReturnPractice) -> String:
	var pl := U.placement(p)
	var g: Array = []
	for k in pl["grounds"]:
		g.append("%s:%s" % [k, ",".join((pl["grounds"][k] as Array).map(func(r: Dictionary) -> String: return "%d@%.2f/%s" % [int(r["uid"]) % 1000, float(r["spot"][0]), String(r["via"])]))])
	var w: Array = []
	for k in pl["waiting"]:
		w.append("%s:%s" % [k, ",".join((pl["waiting"][k] as Array).map(func(u: int) -> String: return str(u % 1000)))])
	return "%s | %s | %s | %d | %s" % [" ".join(g), " ".join(w) if not w.is_empty() else "—",
		",".join((pl["bag"] as Array).map(func(u: int) -> String: return str(u % 1000))) if not (pl["bag"] as Array).is_empty() else "—", int(pl["weight"]), str(pl["marks"])]


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var s := 0
	for x in range(1, 30000):
		if R.stream(x, 1, 1, "first").randf() < R.CHANCE and R.stream(x, 1, AT, "first").randf() < R.CHANCE \
				and R.draw_batch(M.pool_of(M.CROWDED), R.stream(x, 1, AT, "batch")).size() == 3:
			s = x
			break
	var lines: Array[String] = ["# MOD-86 返程落地安置与演出前后表", "", "挤地面样本（每点两格），种子 %d；UID 只列后三位，位置@横向/来路。" % s, "",
		"## 三模式（原演练平常 / 原演练减动效，演出按本层模式）", "",
		"| 原演练 | 演出模式 | 地面 | 等位 | 背包 | 负重 | 标记 | 演出（延迟/掉落） |", "|---|---|---|---|---|---|---|---|"]
	for red in [false, true]:
		var p := P.open(M.CROWDED, [], {"seed": s, "reduced": red})
		var st0 := U.new_state()
		for id in [1, 0, 1]:
			p.step_to(id)
		var old0 := int((p.ground_of(1).items()[0] as ItemInstance).uid)
		U.pick(p, st0, old0)
		for id in [0, AT]:
			p.step_to(id)
		U.put(p, st0, old0)
		p.step_to(0)
		p.step_to(AT)
		for m in U.MODES:
			var sh := U.show(p, 1, m)
			lines.append("| %s | %s | %s | %s |" % ["减动效" if red else "平常", m, _store(p),
				" ".join((sh["rows"] as Array).map(func(r: Dictionary) -> String: return "%.2f/%s" % [float(r["delay"]), "掉" if bool(r["fall"]) else "放"])) if not (sh["rows"] as Array).is_empty() else "—"])
	lines.append_array(["", "## 多件等待与补放", "", "| 步骤 | 结果 | 补放 | 地面 | 等位 | 背包 | 负重 | 标记 |", "|---|---|---|---|---|---|---|---|"])
	var q := P.open(M.CROWDED, [], {"seed": s})
	var st := U.new_state()
	var steps: Array = []
	for id in [1, 0, 1]:
		q.step_to(id)
	var old := int((q.ground_of(1).items()[0] as ItemInstance).uid)
	steps.append(["1 号拾起旧物", U.pick(q, st, old)])
	steps.back().append(_store(q))
	q.step_to(0)
	q.step_to(AT)
	steps.append(["首访 4 号放下旧物", U.put(q, st, old)])
	steps.back().append(_store(q))
	q.step_to(0)
	q.step_to(AT)
	steps.append(["回 4 号：三件一批", {"why": "", "settled": []}])
	steps.back().append(_store(q))
	var uids: Array = q.batch(1)["uids"]
	steps.append(["拾起旧物", U.pick(q, st, old)])
	steps.back().append(_store(q))
	steps.append(["拾起这批第一件", U.pick(q, st, int(uids[0]))])
	steps.back().append(_store(q))
	steps.append(["再拾一件", U.pick(q, st, int(uids[1]))])
	steps.back().append(_store(q))
	steps.append(["放回", U.put(q, st, int(uids[1]))])
	steps.back().append(_store(q))
	for r in steps:
		lines.append("| %s | %s | %s | %s |" % [r[0], String(r[1]["why"]) if String(r[1]["why"]) != "" else "ok",
			",".join((r[1]["settled"] as Array).map(func(u: int) -> String: return str(u % 1000))) if not (r[1]["settled"] as Array).is_empty() else "—", r[2]])
	var rt := Mod86Run.round_trip(q, Mod19Config.from({}), st)
	rt = Mod86Run.round_trip(rt[0], rt[1], rt[2])
	lines.append("| 读回两轮 | 归属问题 %d | 补放簿 %s | %s |" % [(rt[3] as Array).size(), str((rt[2]["settled"] as Dictionary).values()), _store(rt[0])])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
