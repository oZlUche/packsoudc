## MOD-602 工具：营地物件与事件选项按当前起点生成的中英文耗时说明（副本），与原文、实际按下对照。真实游戏屏。
## godot --headless --path . --script res://tools/mod_602_option_cost_display.gd -- --out <文件>
extends SceneTree

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const A9 := &"ascension_9"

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


## [[标题, 造法]…]：造法收 make_game、返回 Mod602Run
static func scenarios() -> Array:
	return [
		["休息营地 · 普通（篝火、灰帐篷、重开、路标取消）", func(mk: Callable) -> Mod602Run: return Mod602Run.camp(mk, &"")],
		["休息营地 · 进阶九（篝火、灰帐篷、重开、路标取消）", func(mk: Callable) -> Mod602Run: return Mod602Run.camp(mk, A9)],
		["帐篷 · 进阶九 · 取整前（起点不多扣，布置）", func(mk: Callable) -> Mod602Run: return Mod602Run.camp(mk, A9, 0)],
		["帐篷 · 进阶九 · 取整后（起点多扣一步，布置）", func(mk: Callable) -> Mod602Run: return Mod602Run.camp(mk, A9, 1)],
		["序章休息点（自然无倒计时）", func(mk: Callable) -> Mod602Run: return Mod602Run.camp(mk, &"", -1, &"prologue")],
		["搜索点 · 进阶九（之后另算：开搜索）", func(mk: Callable) -> Mod602Run: return Mod602Run.search(mk, A9)],
		["担架 · 进阶九 · 耗时项", func(mk: Callable) -> Mod602Run: return Mod602Run.event(mk, A9, &"event_field_stretcher", "wait", 30)],
		["担架 · 进阶九 · 体力满（耗时项禁用）", func(mk: Callable) -> Mod602Run: return Mod602Run.event(mk, A9, &"event_field_stretcher", "grey")],
		["上油机关 · 进阶九 · 不碰机关（取消）", func(mk: Callable) -> Mod602Run: return Mod602Run.event(mk, A9, &"event_clock_oiler", "free")],
		["补给包 · 普通 · 耗时项", func(mk: Callable) -> Mod602Run: return Mod602Run.event(mk, &"", &"event_supply_bundle", "wait")],
		["帐篷两个原地耗时 2 + 3（构造）", func(mk: Callable) -> Mod602Run: return Mod602Run.double_wait(mk, A9)],
		["倒计时暂停（构造，模块暂停）", func(mk: Callable) -> Mod602Run: return Mod602Run.no_countdown(mk)],
	]


func _go() -> void:
	var mk := make_game(root)
	w("# MOD-602 营地与普通事件按当前起点生成双语耗时说明")
	w()
	w("真实游戏屏：自由模式（序章另列）、种子 7、关猎手、体力 9999。")
	w("「原文」= 宿主同一条路渲染的选项字（中 / 英模板各一份）；「副本」= 同一模板、上下文副本里只换 {pass_time_actions}（有倒计时 = 实扣倒计时，几个原地耗时先合计；无倒计时 = 模板副本里「倒计时 −{…}」换成「耗时 {…}」）；")
	w("「说明行」= 分列：耗时（基础行动）· 倒计时（实扣，多扣另注）；无倒计时只列耗时；之后另算的单列。宽度：营地 = 悬停窗正文宽与字号折行；事件 = 选项按钮一行缩字号（最小 14），再放不下就裁。")
	for sc: Array in scenarios():
		var r: Mod602Run = (sc[1] as Callable).call(mk)
		_block(String(sc[0]), r)
		r.close()
		await process_frame
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	else:
		print("\n".join(md))
	quit(0)


func w(s: String = "") -> void:
	md.append(s)


func _block(title: String, r: Mod602Run) -> void:
	w()
	w("## " + title)
	w()
	for n in r.notes:
		w("- " + n)
	for lk: Dictionary in r.looks:
		_look(lk)
	var hv := 0
	var hv_ok := 0
	for c: Dictionary in r.checks:
		match String(c["kind"]):
			"hover":
				hv += 1
				if bool(c["still"]) and bool(c["same_text"]):
					hv_ok += 1
			"lang":
				w("- 切语言（%s）：英文重画后屏上字 = 英文原文 %s（%d 项）；切回中文 = 中文原文 %s（%d 项）；不扣时 %s" % [c["stage"], _yn(bool(c["en_is_orig"])), int(c["en_rows"]),
					_yn(bool(c["zh_is_orig"])), int(c["zh_rows"]), _yn(bool(c["still"]))])
			"reopen":
				w("- 原地重开（%s）：说明不变 %s；不扣时 %s" % [c["stage"], _yn(bool(c["same"])), _yn(bool(c["still"]))])
	if hv > 0:
		w("- 悬停（每项 3 次）：%d / %d 项字不变且不扣时" % [hv_ok, hv])
	for op: Dictionary in r.ops:
		_op(op)


func _look(lk: Dictionary) -> void:
	var sn: Dictionary = lk["snap"]
	w()
	w("### %s（累计行动 %d，倒计时已扣 %s）" % [lk["stage"], int(sn["clock"]), str(sn["spent"]) if int(sn["spent"]) >= 0 else "无倒计时"])
	w()
	w("| 选项 | 能选 | 原文（中） | 副本（中） | 说明行（中） | 原文（英） | 副本（英） | 说明行（英） | 宽度（副本中 / 英） |")
	w("|---|---|---|---|---|---|---|---|---|")
	for d: Dictionary in lk["rows"]:
		w("| %s | %s | %s | %s | %s | %s | %s | %s | %s / %s |" % [d["key"], "是" if bool(d["enabled"]) else "否：" + String(d["why"]), _c(d["orig_zh"]), _c(d["copy_zh"]), _c(d["line_zh"]),
			_c(d["orig_en"]), _c(d["copy_en"]), _c(d["line_en"]), _fit(d["fit_copy_zh"]), _fit(d["fit_copy_en"])])
	for h: Dictionary in lk["hidden"]:
		w("- 未出按钮：第 %d 项「%s」（耗时 %d；%s）" % [int(h["i"]), String(h["label"]), int(h["base"]), String(h["why"]) if String(h["why"]) != "" else "同一件造物上另一个选项"])
	for d: Dictionary in lk["rows"]:
		if bool(d["conditional"]):
			w("- 条件后果：%s「%s」→ %s" % [d["key"], d["visible"], d["line_zh"]])


func _op(op: Dictionary) -> void:
	var row: Dictionary = op["row"]
	var c: Dictionary = row["cost"]
	var dd: Dictionary = op["diff"]
	var j: Dictionary = op["judge"]
	w()
	w("- **按下 %s**（%s）：副本「%s」/「%s」；同一起点 spent_at %s，预览 %s（两条路一致 %s）；重复读一致 %s" % [op["name"], op["tag"], row["copy_zh"], row["copy_en"],
		_cd(int(c["countdown"])), _cd(int(c["preview_cd"])) if not (c["preview"] as Dictionary).is_empty() else "无", _yn(bool(c["agree"])), _yn(bool(op["repeat_same"]))])
	w("  - 按下前 行动 %d、倒计时已扣 %s → 按下后 行动 %d、%s；宿主接了 %s；实际 行动 %+d、%s、体力 %+d、事件结算 %+d、营地已用份 %+d" % [int(op["before"]["clock"]), str(op["before"]["spent"]),
		int(op["after"]["clock"]), str(op["after"]["spent"]), _yn(bool(op["took"])), int(dd["clock"]), _cd(int(dd["countdown"])), int(dd["vit"]), int(dd["resolved"]), int(dd["rest_used"])])
	if bool(j["refused"]):
		w("  - 禁用：点了宿主不接，什么都没动 %s" % _yn(bool(j["actions_ok"])))
		return
	w("  - 行动 = 基础耗时 %s；倒计时 = spent_at %s；预览 = 实际 %s；副本的数 = 实际 中 %s / 英 %s；原文的数 = 实际 中 %s / 英 %s" % [_yn(bool(j["actions_ok"])), _yn(bool(j["countdown_ok"])),
		_yn(bool(j["preview_ok"])), _yn(bool(j["copy_ok_zh"])), _yn(bool(j["copy_ok_en"])), _yn(bool(j["orig_ok_zh"])), _yn(bool(j["orig_ok_en"]))])


static func _fit(f: Dictionary) -> String:
	if f.is_empty():
		return "—"
	match String(f["kind"]):
		"tip": return "%d 行（宽 %d，%d 号）" % [int(f["lines"]), int(f["width"]), int(f["px"])]
		"button": return "一行 %d 号（字宽 %d / 可用 %d）%s" % [int(f["px"]), int(f["w"]), int(f["width"]), "，裁" if bool(f["clipped"]) else ""]
	return "%d 号" % int(f["px"])


static func _c(s: Variant) -> String:
	return String(s).replace("|", "/").replace("\n", " / ") if String(s) != "" else "—"


static func _cd(n: int) -> String:
	return "倒计时 −%d" % n if n >= 0 else "无倒计时"


static func _yn(b: bool) -> String:
	return "是" if b else "否"
