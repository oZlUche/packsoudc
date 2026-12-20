## MOD-642 基地屏驱动（测试与工具共用）：新档、教程过了、门控开着；关心的设施 = 科技（《第一份勘察记录》开）。
## 每一步记：中列页、说明板在不在 / 几张、【去办】几颗、科技面板在不在、焦点在哪颗键上、告示、开放状态、副本对不对、资源差。
## 输入分三种：真实鼠标（root.push_input，要等帧排版，只在工具里）、真实键盘（Tab 走焦点 + Enter）、按键发 pressed（同一帧的测试用，标【按键】）。
## 直接调用（flow.report_commission）单列为【直接调用】。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const FACILITY := &"tech"
const OTHER := &"market"

var root: Window = null
var game: Object = null
var flow: GameFlow = null
var screen: Object = null
var prefix := ""
var changed := 0
## 键盘每次按 Enter 之前按了几下 Tab（-1 = 走不到）
var tabs: Array[int] = []
var rows: Array = []
var _base := {}
var _size_before := Vector2i.ZERO


## [param grant] 真 = 【直接置位】科技先开着（「已开放」那一种）
static func open(r: Window, p_prefix: String, lang: String, grant: bool = false) -> Object:
	var d = new()
	d.root = r
	d.prefix = p_prefix
	d._size_before = r.size
	r.size = Vector2i(1600, 900)
	var p := Support.paths(p_prefix)
	Support.cleanup(p_prefix)
	var g = load(GAME).instantiate()
	g.save_path = String(p["run"])
	g.meta_path = String(p["meta"])
	g.settings_path = String(p["settings"])
	r.add_child(g)
	d.game = g
	d.flow = g.flow
	Support.pass_tutorials(d.flow)
	var dir := DirAccess.open(CoachOverlay.DIR)
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".json") and not d.flow.meta.coach_seen.has(f.get_basename()):
				d.flow.meta.coach_seen.append(f.get_basename())
	GameDirector.fades_allowed = false
	if d.flow.settings != null:
		d.flow.settings.ui_fades = false
		d.flow.settings.language = lang
	UiText.lang = lang
	d.flow.sync_commissions()
	if grant:
		d.flow.meta.commissions.grants[String(FACILITY)] = true
	d.flow.meta.changed.connect(func() -> void: d.changed += 1)
	if d.flow.screen != GameFlow.Screen.META:
		d.flow.show_meta()
	d.screen = g.call("base")
	d._base = Mod642RouteCheck.snap(d.flow.meta)
	return d


func close() -> void:
	UiText.lang = "zh"
	if game != null and is_instance_valid(game):
		(game as Node).get_parent().remove_child(game)
		(game as Node).free()
	if _size_before != Vector2i.ZERO:
		root.size = _size_before
	Support.cleanup(prefix)


func opener() -> StringName:
	return Mod642RouteCheck.opener(FACILITY)


#region 看
func _visible(name_: String) -> Array:
	var out: Array = []
	for n in (screen as Node).find_children(name_, "", true, false):
		if n is CanvasItem and (n as CanvasItem).is_visible_in_tree() and not n.is_queued_for_deletion():
			out.append(n)
	return out


func _all(name_: String) -> int:
	var k := 0
	for n in (screen as Node).find_children(name_, "", true, false):
		if not n.is_queued_for_deletion():
			k += 1
	return k


## 中列实际显示：说明板 → "locked"；科技面板 → "panel"；别的 → 页名
func shown() -> String:
	var locked: Control = screen.call("locked_page")
	if locked != null and locked.is_visible_in_tree():
		return Mod642RouteCheck.SHOW_LOCKED
	var tech: Variant = screen.get("_tech")
	if screen.call("page") == "tech" and tech != null and (tech as Control).is_visible_in_tree():
		return Mod642RouteCheck.SHOW_PANEL
	return String(screen.call("page"))


func look(what: String) -> Dictionary:
	var fo: Control = root.gui_get_focus_owner()
	var nl: Object = screen.call("notice_layer")
	var notes: Array = []
	if nl != null:
		notes.append_array(nl.call("lines"))
		notes.append_array(nl.call("pending"))
	var page: String = screen.call("page")
	var open_now := flow.facility_open(FACILITY)
	var viewing := String(FACILITY) if page == String(FACILITY) else page
	var s := shown()
	var row := {
		"step": what, "page": page, "shown": s, "open": open_now,
		"papers": _visible("LockedPaper").size(), "papers_all": _all("LockedPaper"),
		"go_keys": _visible("LockedGo").size(), "go_all": _all("LockedGo"),
		"focus": String(fo.name) if fo != null else "-",
		"notice": " / ".join(notes),
		"agree": Mod642RouteCheck.agrees(viewing, FACILITY, open_now, s),
		"changed": changed,
		"res": _step_diff(),
	}
	rows.append(row)
	return row
#endregion


## 和上一步比的资源差（委托状态只列变了的那几份）
func _step_diff() -> String:
	var now := Mod642RouteCheck.snap(flow.meta)
	var dd := Mod642RouteCheck.diff(_base, now)
	_base = now
	var parts: Array[String] = []
	for k in dd:
		if k == "states":
			var a: Dictionary = dd[k][0]
			var b: Dictionary = dd[k][1]
			for id in b:
				if str(a.get(id, "")) != str(b[id]):
					parts.append("%s→%s" % [id, b[id]])
		else:
			parts.append("%s %s" % [k, str(dd[k])])
	return "; ".join(parts) if not parts.is_empty() else "-"


#region 键
## 中列里叫 [param name_] 的那颗（看得见的第一颗）
func key(name_: String) -> Button:
	var v := _visible(name_)
	return v[0] as Button if not v.is_empty() else null


## 【按键】发 pressed（和鼠标点一样走按键的回调）；键不在 / 灰着返回 false
func press(name_: String) -> bool:
	var b := key(name_)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true


func tab(name_: String) -> void:
	screen.call("toggle_tab", name_)
#endregion


#region 真实输入（工具里等帧排版之后用）
func frames(n: int) -> void:
	for i in n:
		await root.get_tree().process_frame


func _push(ev: InputEvent) -> void:
	root.push_input(ev)


func click_global(at: Vector2) -> void:
	var p := root.get_final_transform() * at
	var mm := InputEventMouseMotion.new()
	mm.position = p
	mm.global_position = p
	_push(mm)
	for pressed in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.position = p
		mb.global_position = p
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = pressed
		_push(mb)


## 真实鼠标点 [param b] 的中心
func click(b: Control) -> bool:
	if b == null or not b.is_visible_in_tree():
		return false
	click_global(b.get_global_rect().get_center())
	return true


func key_event(code: Key, shift: bool = false) -> void:
	for pressed in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.shift_pressed = shift
		k.pressed = pressed
		_push(k)


## 真实键盘：按 Tab 走焦点直到落在 [param b] 上（最多 [param cap] 下），再按 Enter。返回按了几下 Tab（-1 = 走不到）
func keyboard(b: Control, cap: int = 60) -> int:
	if b == null or not b.is_visible_in_tree():
		return -1
	for i in cap:
		if root.gui_get_focus_owner() == b:
			key_event(KEY_ENTER)
			tabs.append(i)
			return i
		key_event(KEY_TAB)
		await frames(1)
	tabs.append(-1)
	return -1
#endregion


#region 场景
const KINDS := ["pending", "opens", "already", "other", "direct"]
const ABOUT := {
	"pending": "未结案：科技页说明板 →【去办】→ 剧情页不办 → 回科技页签",
	"opens": "恰好开放：科技页说明板 →【去办】→ 剧情页【完成】《第一份勘察记录》→ 跳回科技；再按住的旧键",
	"already": "已开放（【直接置位】）：科技页签直接是面板；剧情页设施行【去看看】",
	"other": "办理其他委托：科技页说明板 →【去办】→ 办开集市的那份 → 回科技页签",
	"direct": "【直接调用】看着科技说明板时 flow.report_commission 办成开科技那份（玩家点不到）→ 切走切回",
}


## 左列页签键（[param name_] 是 tech / commissions …）
func tab_button(name_: String) -> Button:
	var tb: Dictionary = screen.get("_tab_btns")
	return tb.get(name_) as Button


## 按一颗键：[param mode] mouse / keyboard / press。返回是否按出去了
func act(b: Control, mode: String) -> bool:
	if b == null or not b.is_visible_in_tree():
		return false
	match mode:
		"mouse":
			click(b)
		"keyboard":
			if await keyboard(b) < 0:
				return false
		_:
			(b as Button).pressed.emit()
	await frames(3)
	return true


## 剧情页上那份委托的键：能完成 = Finish_，交货 = Report_
func story_key(id: StringName) -> Button:
	var b := key("Finish_" + String(id))
	return b if b != null else key("Report_" + String(id))


static func scenario(r: Window, kind: String, mode: String, lang: String) -> Dictionary:
	var d: Object = open(r, "mod642_%s_%s_%s" % [kind, mode, lang], lang, kind == "already")
	await d.frames(4)
	var res := {"kind": kind, "mode": mode, "lang": lang, "rows": d.rows, "notes": []}
	await d.act(d.tab_button("tech"), mode)
	d.look("左列【科技】")
	match kind:
		"already":
			await d.act(d.tab_button("commissions"), mode)
			d.look("左列【委托】")
			var go: Button = d.key("Go_" + String(FACILITY))
			res["notes"].append("剧情页设施行【去看看】%s" % ("在" if go != null else "不在"))
			await d.act(go, mode)
			d.look("【去看看】")
		"direct":
			var rep: Dictionary = d.flow.report_commission(d.opener())
			res["notes"].append("【直接调用】report_commission → ok %s done %s" % [str(rep.get("ok")), str(rep.get("done"))])
			await d.frames(3)
			d.look("【直接调用】办成之后（没切页）")
			await d.act(d.tab_button("commissions"), mode)
			d.look("切到【委托】")
			await d.act(d.tab_button("tech"), mode)
			d.look("切回【科技】")
		_:
			var go: Button = d.key("LockedGo")
			res["notes"].append("说明板【去办】%s" % ("在" if go != null else "不在"))
			await d.act(go, mode)
			d.look("【去办】")
			if kind == "opens":
				var fin: Button = d.story_key(d.opener())
				res["notes"].append("《%s》的键：%s" % [String(d.opener()), String(fin.name) if fin != null else "没有"])
				await d.act(fin, mode)
				d.look("【完成】")
				var before: Dictionary = Mod642RouteCheck.snap(d.flow.meta)
				if fin != null and is_instance_valid(fin):
					fin.pressed.emit()     # 旧键：上一份卡上的【完成】再发一次
					await d.frames(2)
				d.look("旧【完成】键再发 pressed")
				res["notes"].append("旧【完成】键再发：资源差 %s" % str(Mod642RouteCheck.diff(before, Mod642RouteCheck.snap(d.flow.meta))))
				if go != null and is_instance_valid(go):
					go.pressed.emit()     # 旧键：开放前说明板上那颗【去办】
					await d.frames(2)
				d.look("旧【去办】键再发 pressed")
				await d.act(d.tab_button("tech"), mode)
				d.look("回左列【科技】")
			elif kind == "other":
				var oid := Mod642RouteCheck.opener(OTHER)
				var ob: Button = d.story_key(oid)
				res["notes"].append("《%s》的键：%s" % [String(oid), String(ob.name) if ob != null else "没有"])
				await d.act(ob, mode)
				d.look("办开集市那份")
				await d.act(d.tab_button("tech"), mode)
				d.look("回左列【科技】")
			else:
				await d.act(d.tab_button("tech"), mode)
				d.look("回左列【科技】")
	if mode == "keyboard":
		res["notes"].append("键盘：每次 Enter 前按 Tab %s 下" % str(d.tabs))
	d.close()
	return res
#endregion
