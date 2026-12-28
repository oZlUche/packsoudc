## P07-1N 神坛改信前先看取舍（docs/collaboration/推进/发布/P07-1N.md）。
##
## 真实神坛的改信行：开发试用开关 `earth_convert_preview` 开着、本局允许改信、此刻能改、来源或目标是大地且目标合法时，
## 原「改信」键换成「查看改信」（[method applies]）。点下去先在这一块里看取舍，再确认或取消；其余情况原操作一步完成。
## - 摘要：当前局的隔离副本（存档形式，[method P07EarthConvert.clone_run]）上走现有神坛逻辑改一次，
##   对照前后（[method P07EarthConvert.state_of] / [method P07EarthConvert.compare]），副本随即丢掉。
##   物品编号借 [constant P07EarthConvert.UID_BASE] 一段、用完还回去；副本自带随机流，本局的不动；不抽牌、不写档、不显示新候选。
## - 确认：先按本局、神坛、来源、目标、开放条件和预览用到的状态重新核对（[method signature]），变了就作废旧预览、要求重看。
##   核对串在确认这一刻现取所在的点、开着的神坛、这块神坛屏、下拉里选的目标和存档位，打开以后换了哪一样都算变了。
##   核对过了只调一次神坛屏原有的 `convert_to(目标)`（真实提交、保存、刷新，接回原补选流程）。连点、旧回调、换场景都挡住。
## - 取消、返回、关闭：只收起这一块，不写存档。焦点还给打开前拿着焦点、仍可见、仍在这块神坛屏上的那一个；
##   原来没有焦点就不给；焦点已经到了别处（新页面）也不抢。
## - 摆法：变化清单在滚动区里，「本趟只能改一次」和「确认前不显示补选」固定在确认键上方，和确认键同屏。
class_name P07AltarPreview
extends Control

signal closed(converted: bool)

## 不能预览 / 不能确认的原因（神坛自己的拒绝原样带回它的话）
const R_OFF := "preview.off"
const R_NOT_TARGET := "preview.not_target"
const R_STALE := "preview.stale"
const R_BUSY := "preview.busy"
const R_FAILED := "preview.failed"
const WIDTH := 600.0

## 这一块的文字（中 / 英）。只写玩家看得到的结果
const TEXT := {
	"look": {"zh": "查看改信", "en": "Review change"},
	"title": {"zh": "改信前先看取舍", "en": "Before you change faith"},
	"head": {"zh": "%s → %s", "en": "%s → %s"},
	"lose": {"zh": "拿掉：%s", "en": "Remove: %s"},
	"keep": {"zh": "保留：%d 级、经验、%s", "en": "Keep: level %d, XP, %s"},
	"items": {"zh": "保留物品 %d 件", "en": "Items kept · %d"},
	"gone": {"zh": "消失：%s", "en": "Gone: %s"},
	"keep_cards": {"zh": "通用牌（%s）", "en": "generic cards (%s)"},
	"stop": {"zh": "停掉：%s的【%s】", "en": "Stop: %s's %s"},
	"share_stop": {"zh": "改信后，本趟的【分担防护】停止生效。", "en": "Changing faith ends [Share the Guard] for this run."},
	"share_keep": {"zh": "发现记录和偏好保留。再奉大地时仍需手动选用。", "en": "Your discovery and preference are kept. Choose it again when you return to Earth."},
	"void": {"zh": "作废：正摆着的 %s", "en": "Drop: the cards on display (%s)"},
	"clear": {"zh": "清空：跟着%s攒下的进度", "en": "Clear: progress built up with %s"},
	"redraw": {"zh": "补选：%s", "en": "Redraws: %s"},     # 只有一类：只报类别与次数（QA-Earth-Convert 答复 2）
	"redraw_two": {"zh": "补选：%s，先质变后基础", "en": "Redraws in order: %s"},     # 两类都有才写先后
	"redraw_qual": {"zh": "质变 %d 次", "en": "Transformations ×%d"},
	"redraw_base": {"zh": "基础牌 %d 次", "en": "base cards ×%d"},
	"owed": {"zh": "补选完照常还欠：普通选牌 %d 次", "en": "Regular picks still owed after that, as before: %d"},
	"once": {"zh": "本趟只能改一次，改了不能改回", "en": "Once per run; no changing back"},
	"no_peek": {"zh": "确认前不显示补选会抽到什么", "en": "What the redraws hold is not shown before you confirm"},
	"confirm": {"zh": "确认改信", "en": "Convert"},
	"cancel": {"zh": "取消", "en": "Cancel"},
	"again": {"zh": "重新查看", "en": "Review again"},
	"stale": {"zh": "情况变了，请重新查看。", "en": "Things have changed. Please review again."},
	"failed": {"zh": "这次没有改成，请重新查看。", "en": "The change didn't go through. Please review again."},
	"cant": {"zh": "现在没法预览：%s", "en": "Can't preview right now: %s"},
	"none": {"zh": "无", "en": "none"},
	"sep": {"zh": "、", "en": ", "},
	"times": {"zh": "%s ×%d", "en": "%s ×%d"},
}

## 挂在哪一块神坛屏上（有 `flow`、`convert_to(god)`）
var screen: Node = null
var god: StringName = &""
var info: Dictionary = {}
## 看的那一刻的核对串
var sig := ""
var reason := ""
var _node_id := -1
## 看的那一刻用的存档位（换了位就作废）
var _slot := ""
var _busy := false
var _done := false
var _lines: VBoxContainer = null
## 固定在确认键上方的那两行（不随清单滚走）
var _tail: VBoxContainer = null
var _note: Label = null
var _confirm: Button = null
var _again: Button = null
var _cancel: Button = null
var _panel: PanelContainer = null
## 打开前拿着焦点的那一个（收起时还给它）
var _focus_before: Control = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 规则
## 这一刻、选中 [param target] 时，改信行要不要换成「查看改信」
static func applies(flow: GameFlow, target: StringName) -> bool:
	if flow == null or flow.settings == null or not flow.settings.earth_convert_preview or flow.run == null:
		return false
	var run := flow.run
	var altar := AltarModule.of(run)
	if not run.faith_convert or altar == null or altar.convert_refusal() != "" or not altar.convert_targets().has(target):
		return false
	return run.active_faith_id() == TempLayers.EARTH or target == TempLayers.EARTH


## 改奉 [param target] 会怎样：{reason, info}（reason 空 = 看得到）。只在隔离副本上改，本局、编号、随机流都不动
static func summary(run: RunState, target: StringName) -> Dictionary:
	var altar := AltarModule.of(run) if run != null else null
	if altar == null:
		return {"reason": R_OFF, "info": {}}
	if altar.convert_refusal() != "":
		return {"reason": altar.convert_refusal(), "info": {}}
	if not altar.convert_targets().has(target):
		return {"reason": R_NOT_TARGET, "info": {}}
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = P07EarthConvert.UID_BASE
	var copy := P07EarthConvert.clone_run(run)
	var out := {}
	if copy != null:
		var a := P07EarthConvert.state_of(copy)
		if AltarModule.of(copy).convert_faith(target) != "":
			out = P07EarthConvert.compare(a, P07EarthConvert.state_of(copy), copy)
		copy.dispose()
	ItemInstance._next_uid = saved
	if out.is_empty():
		return {"reason": R_FAILED, "info": {}}
	return {"reason": "", "info": out}


## 核对串：本局（连同这一份局的对象：读档后就是另一份）、这块神坛屏的点 [param node_id]、此刻走到的点、开着神坛的点、
## 来源、目标、开放条件、能改成谁，和预览用到的那些状态（牌、等级、经验、物品、用过的神坛、正摆着的牌）
static func signature(run: RunState, node_id: int, target: StringName) -> String:
	if run == null:
		return ""
	var altar := AltarModule.of(run)
	var targets: Array = altar.convert_targets() if altar != null else []
	var parts := [run.run_id, run.get_instance_id(), node_id, run.travel.current_id if run.travel != null else -1,
		altar.node if altar != null else -1, String(run.active_faith_id()), String(target), run.faith_convert, run.faith_converted,
		targets.map(func(g: StringName) -> String: return String(g)), altar.convert_refusal() if altar != null else "x",
		run.is_over(), P07EarthConvert.state_of(run), run.earth_trial]     # P07-1S：本趟试用的状态变了也要重看
	return JSON.stringify(parts).sha256_text()
#endregion


#region 打开、看
## 在 [param host]（神坛屏）上打开，看改奉 [param target]。不能预览也打开，写原因（不提交）
static func open(host: Node, target: StringName) -> P07AltarPreview:
	if host == null or not ("flow" in host):
		return null
	var p := P07AltarPreview.new()
	p.screen = host
	p.god = target
	p.name = "AltarPreview"
	p._focus_before = host.get_viewport().gui_get_focus_owner() if host.is_inside_tree() else null
	var layer := CanvasLayer.new()     # 盖在神坛屏（它自己的石碑也在一层画布上）之上，按窗口铺满
	layer.name = "AltarPreviewLayer"
	layer.layer = 60
	host.add_child(layer)
	layer.add_child(p)
	p._build()
	ModalFocus.open(p, false)     # 清单 85
	p.look()
	return p


func _flow() -> GameFlow:
	return screen.flow if screen != null and is_instance_valid(screen) else null


func _run() -> RunState:
	return _flow().run if _flow() != null else null


## 这块神坛屏的点（神坛屏给不出就用此刻走到的点）
func _here() -> int:
	if screen != null and is_instance_valid(screen) and screen.has_method(&"altar_node_id"):
		return int(screen.call(&"altar_node_id"))
	var run := _run()
	return run.current_node().id if run != null and run.current_node() != null else -1


## 神坛屏下拉里此刻选的那位（给不出 = 空）
func _picked() -> StringName:
	if screen != null and is_instance_valid(screen) and screen.has_method(&"convert_target"):
		return StringName(screen.call(&"convert_target"))
	return &""


func _save_slot() -> String:
	return _flow().save_path if _flow() != null else ""


## 「重新查看」：看下拉里此刻选的那位（下拉给不出就还看原来那位）
func look_again() -> void:
	if _picked() != &"":
		god = _picked()
	look()


## 重新算一遍摘要（第一次打开、「重新查看」都走这里）
func look() -> void:
	var run := _run()
	_node_id = _here()
	_slot = _save_slot()
	var r := summary(run, god) if applies(_flow(), god) else {"reason": R_OFF, "info": {}}
	reason = String(r["reason"])
	info = r["info"]
	sig = signature(run, _node_id, god) if reason == "" else ""
	_fill()


## 现在这份预览还算不算数：所在的点、神坛、下拉的目标、存档位、本局状态都按此刻现取
func still_valid() -> bool:
	if _done or sig == "" or not applies(_flow(), god):
		return false
	if (_picked() != &"" and _picked() != god) or _save_slot() != _slot:
		return false
	return signature(_run(), _here(), god) == sig


## 确认：核对过了才调一次神坛屏原有的改信。返回神坛那句话；空 = 没改（原因在 [member reason]）
func confirm() -> String:
	if _done or _busy:
		reason = R_BUSY
		return ""
	if not still_valid():
		reason = R_STALE     # 旧预览作废，要求重看
		sig = ""
		info = {}
		_fill()
		return ""
	_busy = true
	var line := String(screen.convert_to(god))
	_busy = false
	if line == "":
		reason = R_FAILED
		sig = ""
		info = {}
		_fill()
		return ""
	_close(true)
	return line


## 取消 / 返回 / 关闭：只收起这一块（焦点见 [method _give_focus_back]）
func cancel() -> void:
	if _done:
		return
	_close(false)


func _close(converted: bool) -> void:
	_done = true
	closed.emit(converted)
	visible = false     # 立刻收起；神坛屏只认没排队释放的那一块（神坛屏的 altar_preview）
	var layer := get_parent()
	if layer is CanvasLayer:
		layer.queue_free()
	_give_focus_back()
	queue_free()


## 焦点还给打开前那一个：它还在、可见、能取焦点、仍在这块神坛屏上，神坛屏也还在场；
## 焦点已经落到这一块以外（比如新页面）就不抢；原来没有就不给
func _give_focus_back() -> void:
	var b := _focus_before
	if b == null or not is_instance_valid(b) or b.is_queued_for_deletion() or not b.is_inside_tree() or not b.is_visible_in_tree():
		return
	if b.focus_mode == Control.FOCUS_NONE:
		return
	if screen == null or not is_instance_valid(screen) or screen.is_queued_for_deletion() or not screen.is_inside_tree():
		return
	if not screen.is_ancestor_of(b) or (screen is CanvasItem and not (screen as CanvasItem).is_visible_in_tree()):
		return
	var now := b.get_viewport().gui_get_focus_owner()
	if now != null and now != b and not is_ancestor_of(now):
		return
	b.grab_focus()


func _unhandled_input(e: InputEvent) -> void:
	if not _done and e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		cancel()
#endregion


#region 文字
func lines() -> Array[String]:
	var out: Array[String] = []
	if info.is_empty():
		if not reason in [R_STALE, R_FAILED, ""]:
			out.append(tx("cant") % _why(reason))     # 作废 / 没改成写在底下那一行
		return out
	var run := _run()
	var lv := LevelModule.of(run) if run != null else null
	out.append(tx("head") % [god_name(info["old"]), god_name(info["new"])])
	out.append(tx("lose") % _cards(info["lost"]))
	out.append(tx("keep") % [lv.level() if lv != null else 0, tx("keep_cards") % _cards(info["kept"])])
	out.append(tx("items") % (info["items_kept"] as Array).size())     # 棋盘、暂存区、保险区合计；失效的效果另起一行
	var stopped := _item_counts(info["temp_stopped"])
	for k in stopped:
		out.append(tx("stop") % [_times(k, int(stopped[k])), UiText.t("build.guard")])
	if P07EarthTrial.active(run) and info["new"] != TempLayers.EARTH:     # P07-1S：本趟选用了分担，改走就停；发现与偏好在局外，不动
		out.append(tx("share_stop"))
		if _share_found():
			out.append(tx("share_keep"))
	var gone := _item_counts(info.get("items_gone", []))
	if not gone.is_empty():
		var names: Array[String] = []
		for k in gone:
			names.append(_times(String(k), int(gone[k])))
		out.append(tx("gone") % tx("sep").join(names))
	if not (info["old_offer"] as Array).is_empty():
		out.append(tx("void") % _names(info["old_offer"]))
	if bool(info["old_state"]):
		out.append(tx("clear") % god_name(info["old"]))
	var redraw := redraw_text(int(info["repick_qual"]), int(info["repick_base"]))
	if redraw != "":
		out.append(redraw)
	if int(info["regular"]) > 0:
		out.append(tx("owed") % int(info["regular"]))
	return out


## P07-1S：账号或本趟已经发现过分担防护
func _share_found() -> bool:
	var f := _flow()
	var run := _run()
	return (f != null and P07EarthMemory.discovered(f.meta)) or (run != null and bool(run.earth_trial.get("discovered", false)))


## 固定在确认键上方的两行（有预览才有）
func tail_lines() -> Array[String]:
	var out: Array[String] = []
	if not info.is_empty():
		out.append(tx("once"))
		out.append(tx("no_peek"))
	return out


## 补选那一行：只列有的那几类和先后（两类都没有 = 空，不写这一行）
static func redraw_text(qual: int, base: int) -> String:
	var parts: Array[String] = []
	if qual > 0:
		parts.append(tx("redraw_qual") % qual)
	if base > 0:
		parts.append(tx("redraw_base") % base)
	if parts.is_empty():
		return ""
	return tx("redraw_two" if parts.size() > 1 else "redraw") % tx("sep").join(parts)


func god_name(g: StringName) -> String:
	var run := _run()
	var def: FaithDef = run.faith_defs.get(g, null) if run != null else null
	return Names.of(def) if def != null else String(g)


func card_name(cid: StringName) -> String:
	var lv := LevelModule.of(_run()) if _run() != null else null
	var def := lv.card_def(cid) if lv != null else null
	return Names.of(def) if def != null else String(cid)


func item_name(uid: int) -> String:
	var run := _run()
	if run != null:
		for inst: ItemInstance in run._owned_now():
			if inst.uid == uid:
				return Names.of_item(inst)
	return str(uid)


## 一串物品编号按名字合计：名字 → 件数（同名同状态合一行）
func _item_counts(uids: Array) -> Dictionary:
	var out := {}
	for uid in uids:
		var n := item_name(int(uid))
		out[n] = int(out.get(n, 0)) + 1
	return out


func _times(label: String, n: int) -> String:
	return label if n <= 1 else tx("times") % [label, n]


func _cards(counts: Dictionary) -> String:
	var parts: Array[String] = []
	for k in counts:
		var n := int(counts[k])
		parts.append(card_name(StringName(String(k))) if n <= 1 else tx("times") % [card_name(StringName(String(k))), n])
	return tx("sep").join(parts) if not parts.is_empty() else tx("none")


## 正摆着的牌：同名合计（甄选 ×3）
func _names(ids: Array) -> String:
	var counts := {}
	for c in ids:
		var n := card_name(StringName(String(c)))
		counts[n] = int(counts.get(n, 0)) + 1
	var parts: Array[String] = []
	for n in counts:
		parts.append(_times(String(n), int(counts[n])))
	return tx("sep").join(parts) if not parts.is_empty() else tx("none")


func _why(why: String) -> String:
	match why:
		R_OFF, R_NOT_TARGET, R_FAILED:
			return tx("failed")
		R_STALE:
			return tx("stale")
	return why     # 神坛自己的话
#endregion


#region 界面
func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP     # 挡住底下的神坛屏
	z_index = 20
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.45)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	_panel = PanelContainer.new()
	_panel.name = "PreviewPanel"
	UiTheme.stone(_panel, UiTheme.ART_STONE_SLATE)
	center.add_child(_panel)
	var pad := UiTheme.margins(MarginContainer.new(), 28, 18, 28, 18)
	_panel.add_child(pad)
	var col := UiTheme.vbox(10)
	pad.add_child(col)
	var title := UiTheme.fixed_color(UiTheme.make_label(tx("title"), 22, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD)
	title.name = "PreviewTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.name = "PreviewScroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(WIDTH, 0)
	col.add_child(scroll)
	_lines = UiTheme.vbox(6)
	_lines.name = "PreviewLines"
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_lines)
	_tail = UiTheme.vbox(4)
	_tail.name = "PreviewTail"
	col.add_child(_tail)
	_note = UiTheme.fixed_color(UiTheme.make_wrapped("", 16, UiTheme.STONE_GOLD, WIDTH), UiTheme.STONE_GOLD)
	_note.name = "PreviewNote"
	_note.visible = false
	col.add_child(_note)
	var keys := UiTheme.hbox(16)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(keys)
	_confirm = StoneChip.make(tx("confirm"), func(): confirm())
	_confirm.name = "PreviewConfirm"
	_confirm.toggle_mode = false
	keys.add_child(_confirm)
	_again = StoneChip.make(tx("again"), look_again)
	_again.name = "PreviewAgain"
	_again.toggle_mode = false
	keys.add_child(_again)
	_cancel = StoneChip.make(tx("cancel"), cancel)
	_cancel.name = "PreviewCancel"
	_cancel.toggle_mode = false
	keys.add_child(_cancel)


func _fill() -> void:
	if _lines == null:
		return
	UiTheme.clear_children(_lines)
	var shown := lines()
	for i in shown.size():
		var l := UiTheme.fixed_color(UiTheme.make_wrapped(shown[i], 18, Color("f6e8cd"), WIDTH - 20), Color("f6e8cd"))
		l.name = "PreviewLine%d" % i
		_lines.add_child(l)
	UiTheme.clear_children(_tail)
	var tail := tail_lines()
	for i in tail.size():
		var l := UiTheme.fixed_color(UiTheme.make_wrapped(tail[i], 16, UiTheme.STONE_GOLD, WIDTH), UiTheme.STONE_GOLD)
		l.name = "PreviewTail%d" % i
		_tail.add_child(l)
	_tail.visible = not tail.is_empty()
	var ok := sig != ""
	_note.visible = not ok and reason in [R_STALE, R_FAILED]
	_note.text = tx("stale") if reason == R_STALE else (tx("failed") if reason == R_FAILED else "")
	_confirm.disabled = not ok
	_confirm.visible = ok
	_again.visible = not ok
	var scroll := _lines.get_parent() as ScrollContainer
	if scroll != null:
		scroll.visible = not shown.is_empty()
		var vh := get_viewport_rect().size.y if is_inside_tree() else 1000.0
		scroll.custom_minimum_size.y = minf(vh * 0.55, 40.0 + 34.0 * float(shown.size()))
#endregion
