## MOD-599 工具：体力耗尽时连走中止与剩余路段的侵蚀预告。真实游戏屏（自由模式、进阶九、种子 7、关猎手）。
## godot --headless --path . --script res://tools/mod_599_walk_exhaustion_cutoff.gd -- --out <文件>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const CASES := [["first", "第一步就扣光"], ["cont", "第一步后剩 1、第二步扣光"], ["exact", "第三步正好扣光"], ["finish", "走完剩 1"]]
const HOWS := [["walk", false, "连走 · 动画关"], ["walk", true, "连走 · 动画开（计时器到点手动调）"], ["single", false, "单步逐个点"]]

var out_path := ""
var md: Array[String] = []


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
	_go.call_deferred()


static func make_game(r: Window) -> Callable:
	return func(prefix: String) -> Object:
		var p := Support.paths(prefix)
		Support.cleanup(prefix)
		var game = load(GAME).instantiate()
		game.save_path = p["run"]
		game.meta_path = p["meta"]
		game.settings_path = p["settings"]
		r.add_child(game)
		Support.pass_tutorials(game.flow)
		return game


func w(s: String = "") -> void:
	md.append(s)


func _go() -> void:
	var mk := make_game(root)
	w("# MOD-599 体力耗尽时连走中止与剩余路段的侵蚀预告")
	w()
	w("真实游戏屏：自由模式、进阶九、种子 7、关猎手。出生点往外三步只经普通点的路（标走过），侵蚀推到满档，体力按逐段预告摆好。")
	var first := true
	# 对照：开局原样（背包里只有两个皮包，没有能被侵蚀的道具）
	var r0 := Mod599Run.scene(mk, "first", "walk", false, false)
	w()
	for n in r0.notes:
		w("- " + n)
	for op: Dictionary in r0.ops:
		_block("对照 · 开局原样 · 第一步就扣光 · 连走 · 动画关", op)
	r0.close()
	await process_frame
	# 构造：回头路（第一步浅、后两步深），第一步就扣光：整条路预告报「一定侵蚀道具」，实际停在第一步
	for h in HOWS:
		var rb := Mod599Run.scene(mk, "first", String(h[0]), bool(h[1]), true, true)
		w()
		for n in rb.notes:
			w("- " + n)
		for op: Dictionary in rb.ops:
			_block("构造 · 回头路 · 第一步就扣光 · %s" % h[2], op)
		rb.close()
		await process_frame
	for c in CASES:
		for h in HOWS:
			var r := Mod599Run.scene(mk, String(c[0]), String(h[0]), bool(h[1]))
			if first:
				first = false
				w()
				for n in r.notes:
					w("- " + n)
			for op: Dictionary in r.ops:
				_block("%s · %s" % [c[1], h[2]], op)
			r.close()
			await process_frame
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit(0)


func _block(title: String, op: Dictionary) -> void:
	w()
	w("## " + title)
	w()
	var plan: Dictionary = op["plan"]
	var j: Dictionary = op["judge"]
	w("- 体力 %d；路 %s" % [int(plan["vit_now"]), str(op["path"])])
	w()
	w("| 第几步 | 点 | 行动 | 倒计时 | 体力（一定 / 可能） | 道具侵蚀档（前缀） | 这一步抬高 | 累计体力 | 剩余体力 |")
	w("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in plan["rows"]:
		w("| %d | %d | %d | %d | %d / %d | %d | %s | %d | %d |" % [int(r["k"]), int(r["to"]), int(r["actions"]), int(r["countdown"]), int(r["vit"]), int(r["vit_maybe"]),
			int(r["item_layer"]), _yn(bool(r["layer_raised"])), int(r["cum_vit"]), int(r["left_vit"])])
	w()
	w("- 整条路预告：%s" % String(plan["text"]).replace("\n", " / "))
	if not j.is_empty():
		w("- 该停在第 %d 步；整条路比它多报 %d 步、行动 %d、倒计时 %d；体力整条 %d vs 到停点 %d；道具侵蚀档整条 %d vs 到停点 %d（多报 %s）" % [int(j["stop"]), int(j["extra_steps"]),
			int(j["extra_actions"]), int(j["extra_countdown"]), int(j["vit_full"]), int(j["vit_upto"]), int(j["layer_full"]), int(j["layer_upto"]), _yn(bool(j["layer_overstated"]))])
	w("- 预告两次一致 %s、存档不动 %s、随机流不动 %s" % [_yn(bool(op["preview_same"])), _yn(bool(op["preview_save_same"])), _yn(bool(op["preview_rng_same"]))])
	w("- 实际：走了 %d 步，停在 %d；行动 %d、倒计时 %d、体力 −%d、道具侵蚀层数变化 %+d、损毁 %d 件；战败信号 %d 次；结束 %s %s" % [int(op["steps"]), int(op["stop_node"]),
		int(op["actions"]), int(op["countdown"]), int(op["vit_spent"]), int(op["layers_added"]), int(op["items_lost"]), int(op["defeats"]), op["phase_end"], op["reason_end"]])
	if op.has("stop_ok"):
		w("- 停点 = 逐段推的 %s；行动 %s；倒计时 %s；体力 %s" % [_yn(bool(op["stop_ok"])), _yn(bool(op["actions_ok"])), _yn(bool(op["countdown_ok"])), _yn(bool(op["vit_ok"]))])
	w("- 战败之后还发生的：%s" % ("、".join(op["after_defeat"]) if not (op["after_defeat"] as Array).is_empty() else "无"))
	if op.has("walking_after_call"):
		w("- walk_to 返回时还在连走：%s；之后 _walk_next 调用 %s" % [_yn(bool(op["walking_after_call"])), str(op["clicks"])])
	else:
		w("- 逐个点：%s" % str(op["clicks"]))
	w("- 信号：")
	for e: Dictionary in op["log"]:
		w("  - %s %s（%s，在 %d，体力 %d，时钟 %d，被侵蚀道具 %d 件）" % [e["sig"], e["what"], e["phase"], int(e["at"]), int(e["vit"]), int(e["clock"]), int(e["layers"])])
	if op.has("copy"):
		var c: Dictionary = op["copy"]
		if not bool(c["made"]):
			w("- 存档副本：读不回来")
			return
		w("- 存档副本（走前的档读回；只读回时侵蚀接上 %s，补难度后 %s）：同路 step_to 走了 %d 步，停点 / 体力 / 件数与原局一致 %s / %s / %s，阶段 %s" % [_yn(bool(c["raw_wired"])), _yn(bool(c["erosion_wired"])), int(c["walked"]),
			_yn(bool(c["same_stop"])), _yn(bool(c["same_vit"])), _yn(bool(c["same_items"])), c["phase"]])
		if c.has("to"):
			w("  - 战败后再走 %d → %d（目的地在侵蚀里 %s）：step_to %s（挪了 %s）；直接 travel.apply %s → 在 %d，行动 +%d，体力 −%d，侵蚀结算 %d 次，战败信号 +%d %s，道具侵蚀层数变化 %+d、损毁 %d 件，阶段 %s；原局不动 %s" % [
				int(c["from"]), int(c["to"]), _yn(bool(c["dest_eroded"])), _yn(bool(c["step_to"])), _yn(bool(c["step_to_moved"])), _yn(bool(c["apply"])), int(c["at_after"]), int(c["actions"]),
				int(c["vit_spent"]), int(c["applied"]), int(c["defeats"]), str(c["defeat_why"]), int(c["layers_added"]), int(c["items_lost"]), c["phase_after"], _yn(bool(c["orig_same"]))])


static func _yn(b: bool) -> String:
	return "是" if b else "否"
