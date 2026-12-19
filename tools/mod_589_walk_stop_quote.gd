## MOD-589 工具：连走遇到可重进节点时，预览报到哪里、实际走到哪里。真实游戏屏，动画关 / 开各一轮。
## godot --headless --path . --script res://tools/mod_589_walk_stop_quote.gd -- --out <文件>
## 动画开的一轮在这里真等棋子站定的计时器（测试里不等）。
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"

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


## 动画关：一次同步走完。返回 [[标题, Mod589Run]…]
static func scenarios_off(r: Window) -> Array:
	var mk := make_game(r)
	return [
		["A 普通点三步（对照）", Mod589Run.ordinary(mk, false)],
		["A2 普通点三步，第 1 步后右键打断", Mod589Run.ordinary(mk, false, 1)],
		["B 经商店（自然）", Mod589Run.shop(mk, false)],
		["C 经撤离点「再整理一下」（自然）", Mod589Run.extract(mk, false)],
		["D 经精英点、宝箱没开（构造）", Mod589Run.elite(mk, false, false)],
		["E 经精英点、宝箱已开（对照，构造）", Mod589Run.elite(mk, false, true)],
		["F 倒计时剩 2 连走三步（布置）", Mod589Run.countdown(mk, false)],
	]


func _go() -> void:
	w("# MOD-589 连走分段报价对照")
	w()
	w("真实游戏屏：自由模式、进阶九、种子 7、关猎手、体力 9999。路线、停点、行动、倒计时都由宿主真走得出；「报价」= Mod589Quote（只用玩家已知信息）；「浮窗」= 地图屏原浮窗（ActionPreview 整条路）。")
	w()
	w("## 动画关")
	for s: Array in scenarios_off(root):
		_block(String(s[0]), s[1])
		(s[1] as Mod589Run).close()
	w()
	w("## 动画开（真等棋子站定再走下一步）")
	for sc: Array in scenarios_on(root):
		var r: Mod589Run = sc[1]
		if not r.pending.is_empty():
			var pd: Dictionary = r.pending
			var op := r.begin_walk(String(pd["name"]), String(pd["tag"]), int(pd["dest"]), int(pd["interrupt"]))
			op = await _wait_walk(r, op, int(pd["interrupt"]))
			if bool(pd["back"]):
				r.after_back(op)
		_block(String(sc[0]), r)
		r.close()
	w()
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit(0)


func _wait_walk(r: Mod589Run, op: Dictionary, interrupt_after: int) -> Dictionary:
	var guard := 0
	while r.walking() and guard < 2000:
		guard += 1
		if interrupt_after > 0 and (op["trace"] as Array).size() >= interrupt_after:
			r.map().call("stop_walk")
			break
		await process_frame
	for i in 30:
		await process_frame
	return r.end_walk(op)


## 动画开：场景只布好（单步同步），连走留给 _go 真等计时器
static func scenarios_on(r: Window) -> Array:
	var mk := make_game(r)
	return [
		["A 普通点三步（对照）", Mod589Run.ordinary(mk, true, -1, true)],
		["A2 普通点三步，第 1 步后右键打断", Mod589Run.ordinary(mk, true, 1, true)],
		["B 经商店（自然）", Mod589Run.shop(mk, true, 2, true)],
		["C 经撤离点「再整理一下」（自然）", Mod589Run.extract(mk, true, 2, true)],
		["D 经精英点、宝箱没开（构造）", Mod589Run.elite(mk, true, false, 2, true)],
	]


func w(s: String = "") -> void:
	md.append(s)


func _block(title: String, r: Mod589Run) -> void:
	w()
	w("### " + title)
	w()
	for n in r.notes:
		w("- " + n)
	for op: Dictionary in r.ops:
		var q: Dictionary = op["quote"]
		var h: Dictionary = op["hover"]
		w("- 路线 %s；报价：%s" % [str(op["path"]), Mod589Quote.text(q)])
		w("- 浮窗（整条路）：%s" % String(op["host_full_text"]).replace("\n", " / "))
		w("- 报价那一段按原算法：%s" % String(op["host_seg_text"]).replace("\n", " / "))
		w("- 实走：%s；停在 %d（第 %d 步），屏 %s；行动 %d、倒计时 −%d、侵蚀档 %+d；阶段 %d" % [str(op["trace"]), int(op["stop_node"]), int(op["stop_actual"]) + 1,
			op["screen_name"], int(op["actions"]), int(op["countdown"]), int(op["bands"]), int(op["after"]["phase"])])
		if op.has("interrupt_match"):
			w("- 主动打断（右键，第 %d 步后）：打断生效 %s；走过那几步的代价 = 报价逐步前缀：%s（停点不比：玩家自己停）" % [int(op["interrupt_after"]),
				_yn(bool(op["interrupt_took"])), _yn(bool(op["interrupt_match"]))])
		w("- 报价停点 = 实际：%s；这一段代价 = 实际：%s；整条路浮窗 = 实际：%s" % [_yn(int(q["stop"]) == int(op["stop_actual"])), _yn(bool(op["seg_match"])), _yn(bool(op["full_match"]))])
		w("- 悬停三次：文字一致 %s、存档不动 %s、随机流不动 %s、重访标记不动 %s、店没开 %s" % [_yn(bool(h["repeat_same"])), _yn(bool(h["save_same"])), _yn(bool(h["rng_same"])),
			_yn(bool(h["flags_same"])), _yn(bool(h["shop_same"]))])
		if op.has("back"):
			var b: Dictionary = op["back"]
			w("- 切屏后回地图：%s；落点 %d；还在连走 %s；行动 / 倒计时 / 侵蚀没再动 %s / %s / %s；余路 %s 重新报价：%s" % [_yn(bool(b["back"])), int(b["at"]), _yn(bool(b["walking"])),
				_yn(bool(b["clock_same"])), _yn(bool(b["countdown_same"])), _yn(bool(b["bands_same"])), str(b["rest"]), Mod589Quote.text(b["rest_quote"]) if not (b["rest"] as Array).is_empty() else "已在终点"])


static func _yn(b: bool) -> String:
	return "是" if b else "否"
