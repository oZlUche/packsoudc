## MOD-608 工具：体力、倒计时与重进节点同时限制连走时的首个停点与中英分段预览。真实游戏屏（自由模式、进阶九、种子 7、关猎手）。
## godot --headless --path . --script res://tools/mod_608_combined_walk_preview.gd -- --out <文件>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
## [名字, 说明, 体力第几步, 倒计时第几步, 重进第几步, 放道具]
const CASES := [
	["vit_first", "体力先到（1 / 重进 2 / 倒计时 3）", 1, 3, 2, true],
	["revisit_first", "重进先到（重进 1 / 体力 2 / 倒计时 3）", 2, 3, 1, true],
	["countdown_first", "倒计时先到（倒计时 1 / 重进 2 / 体力 3）", 3, 1, 2, true],
	["all_at_2", "同一步撞线：三类都在第 2 步", 2, 2, 2, true],
	["vit_cd_at_2", "同一步撞线：体力 + 倒计时（第 2 步）", 2, 2, 0, true],
	["rev_cd_at_2", "同一步撞线：重进 + 倒计时（第 2 步）", 0, 2, 2, true],
	["vit_rev_at_2", "同一步撞线：体力 + 重进（第 2 步）", 2, 0, 2, true],
	["no_item", "无可侵蚀道具（体力第 1 步，开局背包原样）", 1, 0, 0, false],
]
## 三类都在第 2 步，各解除一项再看、再走
const RELAX := [["relax_vitality", "vitality"], ["relax_countdown", "countdown"], ["relax_revisit", "revisit"]]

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
	w("# MOD-608 体力、倒计时与重进节点同时限制连走时的预览")
	w()
	w("真实游戏屏：自由模式、进阶九、种子 7、关猎手。路的中间点标走过、侵蚀推到满档（布置）；三类限制各摆到第几步到线。")
	w("每一场：地图屏真实悬停（中英，原浮窗 = 截断前）→ 本卡分段预览（中英 = 截断后）→ 再预览一次 → 地图屏点击连走（walk_to / _walk_next）。")
	for c in CASES:
		var r := Mod608Run.scene(mk, String(c[0]), int(c[2]), int(c[3]), int(c[4]), bool(c[5]))
		_block(r, String(c[1]), r.go(String(c[0]), String(c[1])))
		r.close()
		await process_frame
	var rs := Mod608Run.scene_shop(mk, "shop", 0, 3, 2)
	_block(rs, "重进 = 路上走过的商店（第 2 步）；倒计时第 3 步；终点没去过", rs.go("shop", "商店"))
	rs.close()
	await process_frame
	var rb := Mod608Run.scene_back(mk, "back", 3, 0, 2)
	_block(rb, "回头路：先真走完三步，再沿原路往回；重进第 2 步、体力第 3 步", rb.go("back", "回头路"))
	rb.close()
	await process_frame
	for x in RELAX:
		var r := Mod608Run.scene(mk, String(x[0]), 2, 2, 2, true)
		var q0 := Mod608Stops.plan(r.run, r.line)
		r.relax(String(x[1]))
		var q1 := Mod608Stops.plan(r.run, r.line)
		w()
		w("### 解除一项再看 · %s" % x[1])
		w()
		w("- 解除前：第 %d 步 %s（到线 %s）" % [int(q0["stop"]), q0["first"], str(q0["hits"])])
		w("- 解除后：第 %d 步 %s（到线 %s）" % [int(q1["stop"]), q1["first"], str(q1["hits"])])
		w("- 解除前中文：`%s`" % Mod608Text.segment(q0, "zh").replace("\n", " // "))
		_block(r, "三类都在第 2 步，解除 %s 后" % x[1], r.go(String(x[0]), "解除 " + String(x[1])))
		r.close()
		await process_frame
	w()
	w("## 开关")
	w()
	var r2 := Mod608Run.scene(mk, "cfg", 2, 2, 2, true)
	for cfg in [{}, {Mod608Config.KEY: true}, {Mod608Config.KEY: false}, {Mod608Config.KEY: "yes"}, {Mod608Config.KEY: false, "other.key": 3}]:
		var c := Mod608Config.from(cfg)
		var lk := Mod608Run.look(c, r2.run, r2.line)
		var back := Mod608Run.restore(Mod608Run.save(c))
		w("- `%s` → why `%s`，明细 %s；存读回 why `%s`、未知键 %s" % [JSON.stringify(cfg), lk["why"], "有" if lk.has("plan") else "无", back.why(), str(c.unknown)])
	var hover_on := r2.hover(r2.line[r2.line.size() - 1], "zh")
	w("- 开关不碰原浮窗：悬停文字 `%s`" % hover_on.replace("\n", " // "))
	r2.close()
	await process_frame
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit()


func _block(r: Mod608Run, title: String, op: Dictionary) -> void:
	w()
	w("### %s" % title)
	w()
	for n in r.notes:
		w("- " + n)
	if not op.has("plan"):
		w("- 没布成")
		return
	var q: Dictionary = op["plan"]
	w("- 路 %s；地图屏连走的路 %s（一致 %s）" % [str(op["path"]), str(op["walk_path"]), op["path_same"]])
	w("- 体力 %d，倒计时剩 %d" % [int(q["vit_now"]), int(q["left"])])
	w()
	w("| 步 | 点 | 类型 | 走过 | 累计行动 | 累计倒计时 | 累计体力 | 到线 | 可能 |")
	w("| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
	for row: Dictionary in q["rows"]:
		w("| %d | %d | %s | %s | %d | %d | %d | %s | %s |" % [row["k"], row["id"], row["type"], row["visited"], row["cum_actions"], row["cum_countdown"], row["cum_vit"],
			", ".join(row["hits"]), ", ".join(row["maybe"])])
	w()
	w("- 预测：第 %d 步停，说了算的是 %s；同一步到线 %s；不计入的 %s" % [int(q["stop"]), q["first"], str(q["hits"]), str(q["dropped"])])
	if q.has("item_targets"):
		w("- 可被侵蚀的道具 %d 件%s" % [int(q["item_targets"]), "；最快 %d 层到上限，这一段侵蚀道具的步 %d" % [int(q["item_room"]), int(q["item_steps"])] if q.has("item_room") else ""])
	w("- 截断前 · 原悬停（中）：`%s`" % String(op["hover_zh"]).replace("\n", " // "))
	w("- 截断前 · 原悬停（英）：`%s`" % String(op["hover_en"]).replace("\n", " // "))
	w("- 截断后 · 本卡（中）：`%s`" % String(op["zh"]).replace("\n", " // "))
	w("- 截断后 · 本卡（英）：`%s`" % String(op["en"]).replace("\n", " // "))
	w("- 预览两次一致 %s，存档不变 %s，随机流不变 %s，语言还原 %s" % [op["preview_same"], op["preview_save_same"], op["preview_rng_same"], op["lang_kept"]])
	var s1: Dictionary = op["after"]
	w("- 点击连走：走了 %d 步，停在 %d；阶段 %s、屏 %s、原因 `%s`" % [int(op["steps"]), int(op["stop_node"]), s1["phase"], s1["screen"], s1["reason"]])
	w("- 实际：行动 %d、倒计时 %d、体力 −%d、道具侵蚀 %+d 层、损毁 %d 件" % [int(op["actions"]), int(op["spent"]), int(op["vit_spent"]), int(op["layers_added"]), int(op["items_lost"])])
	w("- 核：停点 %s，行动 %s，倒计时 %s，体力 %s" % [op["stop_ok"], op["actions_ok"], op["countdown_ok"], op["vit_ok"]])
	w("- 信号先后：%s" % " → ".join(op["order"]))
