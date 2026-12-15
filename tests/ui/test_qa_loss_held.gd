## QA-Loss-Ledger（暂缓提示）：编号撞车结算暂缓时，撤离、战败都只提示暂缓和未入账（局内档写成才提示可读档重试），
## 不摆账单 / 保险箱 / 见识；只有「回主菜单」；暂缓期间不许另开一局覆盖待结算档；双语
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const LostPack := preload("res://tests/run/test_p06_lost_pack.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


## 开一局、地上放一件和棋盘某件同编号，按 [param extract] 撤离或战败 → 结算暂缓。返回流程（开不了 null）
static func _held(c, extract: bool, save_ok: bool = true) -> GameFlow:
	var s := Protect._start(c)
	var f: GameFlow = s["f"]
	if f == null:
		return null
	var run: RunState = s["run"]
	f.lost_pack_rules = {"eligible": [String(LostPack._gear(c)[0].id)], "chances": 3}
	var on_board: ItemInstance = null
	for raw in run.board.items():
		if not (raw as ItemInstance).def.is_bag and not run.board.keeps((raw as ItemInstance).uid):
			on_board = raw
			break
	if on_board == null:
		return null
	var dup := ItemInstance.create(LostPack._gear(c)[0], 0)
	dup.uid = on_board.uid
	run.storage.insert(dup)
	if not save_ok:
		f.save_path = "user://qa_loss_held_no_dir/deeper/run.json"
	if extract:
		run.force_extract()
	else:
		run.fail(&"qa_loss_held")
	f.resume()
	return f


static func _texts(n: Node, out: Array) -> Array:
	if n is Label and (n as Label).is_visible_in_tree():
		out.append((n as Label).text)
	for ch in n.get_children():
		_texts(ch, out)
	return out


static func frame_held_page(t: TestCase, root: Window) -> void:
	t.begin("QA-Loss-Ledger：撤离 / 战败暂缓页 —— 只说暂缓、未入账、可读档重试；没有账单；只有回主菜单；中英")
	var c = NodeScreens._content()
	var keep := UiText.lang
	for extract in [false, true]:
		for lang in ["zh", "en"]:
			UiText.lang = lang
			var tag := "%s/%s" % ["撤离" if extract else "战败", lang]
			var f := _held(c, extract)
			if f == null or f.result == null:
				t.check(false, "%s：做出暂缓" % tag)
				continue
			t.check(f.result.held and f.result.held_saved, "%s：暂缓、局内档写成" % tag)
			var screen = Bare._open("result_screen", f, root, {"result": f.result})
			var texts := _texts(screen, [])
			t.check(screen.is_held(), "%s：暂缓页" % tag)
			t.check(texts.has(UiText.t("result.held")) and texts.has(UiText.t("result.held_retry")), "%s：暂缓 + 可重试两句" % tag)
			t.eq(screen.ledger(), null, "%s：没有账单" % tag)
			t.eq(screen.continue_button().text, UiText.t("result.held_menu"), "%s：唯一按钮 = 回主菜单" % tag)
			t.eq(Bare.audit(screen, "result"), [] as Array[String], "%s：没有裸字" % tag)
			screen.continue_button().pressed.emit()
			t.eq(f.screen, GameFlow.Screen.MAIN_MENU, "%s：回到主菜单" % tag)
			t.check(f.held_pending(), "%s：暂缓档还在" % tag)
			t.eq(f.begin(c.chapter, NodeScreens._kit(c), 2), null, "%s：暂缓期间不许另开一局" % tag)
			t.check(RunSave.exists(f.save_path), "%s：待结算档没被覆盖" % tag)
			screen.queue_free()
			Support.cleanup(Protect.PREFIX)
	UiText.lang = keep


static func frame_held_save_failed(t: TestCase, root: Window) -> void:
	t.begin("QA-Loss-Ledger：暂缓时局内档写不进 —— 只说暂缓、未入账，不承诺可读档重试")
	var c = NodeScreens._content()
	var f := _held(c, false, false)
	if f == null or f.result == null:
		t.check(false, "做出暂缓")
		return
	t.check(f.result.held and not f.result.held_saved, "暂缓、档没写成")
	var screen = Bare._open("result_screen", f, root, {"result": f.result})
	var texts := _texts(screen, [])
	t.check(texts.has(UiText.t("result.held")) and not texts.has(UiText.t("result.held_retry")), "只有暂缓那句")
	screen.queue_free()
	Support.cleanup(Protect.PREFIX)
