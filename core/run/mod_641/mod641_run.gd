## MOD-641 真实游戏屏的驱动：自由模式开局 → 地图 → 升一级弹出普通选牌窗（地图屏 show_level_pick 建的遮罩 + 面板 + 压在遮罩上的说明窗）。
## 布置只有两处：重选次数（faith_rerolls，万神院才给）、关猎手；牌由宿主自己抽（种子决定）。
## 动作分两套：
## - 同步（测试）：按宿主信号的顺序发（牌按下 button_down → 富文本 meta_clicked → 牌 pressed；说明窗自己那步 click_at 先跑，与真实点击时 _input 先于界面输入一致）；
## - 真实（工具）：视口 push_input 鼠标与按键，要真实帧排版，工具里用。
## 每一步记：屏、选牌窗开没开、牌面（牌 id、词条、控件实例号）、说明窗（开 / 钉 / 词 / 窗数 / 锚点 / 正文头）、焦点、面板记着的停留词、
## 剩余重选、抽牌次数、选牌与等级信号次数、副本对照。界面对象只按方法名 / 属性名调。
class_name Mod641Run
extends RefCounted

const KEY := "mod641"
const CHAPTER := &"free_mode"

const HOST_POINTS := [
	{"at": "ui/game/map_screen.gd show_level_pick / close_level_pick / escape", "use": "开选牌：遮罩 + 面板 + 新的一扇说明窗（压在遮罩上）；Esc 先收起选牌窗（欠的次数记下，点经验值管再开）"},
	{"at": "ui/game/level_pick_panel.gd _card", "use": "每张牌是一颗按钮：button_down 清点词标记，pressed 时没点词才 choose；牌面说明的富文本 meta_hover_started / ended / clicked 接到面板"},
	{"at": "ui/game/level_pick_panel.gd _term_entered / hover_tick", "use": "停在词上记词、记牌、计时；满说明窗的停留门槛（0.25 秒）开说明窗，锚在牌的全局矩形"},
	{"at": "ui/game/level_pick_panel.gd _term_clicked", "use": "点词：记下这次不选牌；说明窗没钉就开这个词并钉住，已钉就什么也不做"},
	{"at": "ui/game/level_pick_panel.gd rebuild", "use": "换批 / 选了 / 禁用：清停留词与牌、收说明窗、旧牌 remove_child + queue_free，按 offer() 重画"},
	{"at": "ui/inventory/hover_tip.gd _input / click_at", "use": "钉住时：Esc 收整串并吃掉这次按键；鼠标按在窗外收整串，但不吃掉这次点击（底下的牌 / 键照样响应）"},
	{"at": "core/run/modules/level_module.gd offer / reroll / pick", "use": "抽牌按 run_seed 与 draws 计数定种；reroll 记一次、重抽；pick 发 picked、level_changed"},
	{"at": "core/text/ui_text.gd apply", "use": "切语言：牌面文字与词条按当时语言重找（只在重画时）"},
	{"at": "save / load", "use": "Mod641Run.save / restore（开关）"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var lv: LevelModule = null
var rows: Array[Dictionary] = []
var notes: Array[String] = []
var adjust: Array[String] = []
var picked: Array[String] = []
var level_changes := 0
## 副本：说明窗开 / 钉那一刻的凭据
var ref: Dictionary = {}


static func save(cfg: Mod641Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod641Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod641Config.from({})
	return Mod641Config.from(m["cfg"])


static func look(cfg: Mod641Config, p_rows: Array) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "rows": p_rows.duplicate(true)}


#region 开局
## 种子 [param sd]、起点 [param entry]；[param rerolls] 布置的重选次数（0 = 不布置）
static func open(p_make: Callable, p_prefix: String, sd: int, entry: int, rerolls: int) -> Mod641Run:
	var r := Mod641Run.new()
	r.make = p_make
	r.prefix = p_prefix
	r.game = p_make.call(p_prefix)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
	r.flow.next_run_seed = sd
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	setup.call("depart")
	if r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		r.notes.append("没开成局")
		return r
	r.lv = LevelModule.of(r.run)
	r.run.set_module_enabled(&"hunters", false)
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry if r.run.map.entry_ids.has(entry) else r.run.map.entry_ids[0])
	r.tick()
	if ms.get("_level_pick") != null and r.lv.offer_qual:
		ms.call("_drop_level_pick")     # 开局那次质变（不是本卡的普通选牌）
		r.lv.qual_done = maxi(r.lv.qual_done, r.lv.rules().qual_slots_at(1) - (1 if r.lv.opening_skipped() else 0))
		r.lv.offer_ids.clear()
		r.lv.offer_qual = false
	if rerolls > 0:
		r.run.faith_rerolls = rerolls
		r.adjust.append("重选次数 %d（万神院才给，这里直接记上）" % rerolls)
	r.lv.picked.connect(func(cid: StringName): r.picked.append(String(cid)))
	r.lv.level_changed.connect(func(): r.level_changes += 1)
	r.adjust.append("自由模式种子 %d、起点 %d、关猎手" % [sd, r.here()])
	return r


## 升一级（只加经验，宿主自己弹选牌窗）
func level_up() -> bool:
	var lv0 := lv.level()
	var guard := 0
	while lv.level() == lv0 and guard < 50:
		guard += 1
		lv.gain(10.0, &"mod641")
	tick()
	map().call("_maybe_level_pick")
	tick()
	return panel() != null


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func panel() -> Object:
	var ms := map()
	return ms.call("level_pick_panel") if ms != null and ms.has_method("level_pick_panel") else null


func tip() -> Object:
	var p := panel()
	return p.get("tip") if p != null else null


func viewport() -> Viewport:
	return (game as Node).get_viewport()


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)


func card(i: int) -> Control:
	var p := panel()
	if p == null:
		return null
	var live: Array = []
	for c in (p.get("_cards") as Node).get_children():
		if not c.is_queued_for_deletion():
			live.append(c)
	return live[i] if i < live.size() else null


func body(i: int) -> RichTextLabel:
	var c := card(i)
	return c.find_child("Body", true, false) as RichTextLabel if c != null else null


func face() -> Array:
	return Mod641Ref.face_of(panel())


## 第一张带词条 / 不带词条的牌（-1 = 没有）
func first_with_term() -> int:
	for f: Dictionary in face():
		if not (f["terms"] as Array).is_empty():
			return int(f["i"])
	return -1


func first_plain() -> int:
	for f: Dictionary in face():
		if (f["terms"] as Array).is_empty():
			return int(f["i"])
	return -1


func term_of(i: int) -> String:
	for f: Dictionary in face():
		if int(f["i"]) == i and not (f["terms"] as Array).is_empty():
			return String(f["terms"][0])
	return ""


func snap() -> Dictionary:
	var p := panel()
	var tp := Mod641Ref.tip_of(tip())
	var fc := face()
	var hc: Variant = p.get("_hover_card") if p != null else null
	var focus := viewport().gui_get_focus_owner()
	return {"screen": String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower(), "open": p != null, "face": fc, "sig": Mod641Ref.signature(fc),
		"tip": tp, "focus": str(focus.name) if focus != null else "", "hover_term": String(p.get("_hover_term")) if p != null else "",
		"hover_live": p != null and is_instance_valid(hc) and hc != null and not (hc as Node).is_queued_for_deletion(), "rerolls_left": lv.rerolls_left(), "draws": lv.draws,
		"pending": lv.pending(), "picked": picked.size(), "level_changes": level_changes, "check": Mod641Ref.check(ref, fc, tp),
		"lang": UiText.lang}
#endregion


#region 动作（同步，按宿主信号的顺序）
func act(label: String, kind: String, fn: Callable) -> Dictionary:
	var before := snap()
	var ret: Variant = fn.call()
	tick(1)
	var after := snap()
	var row := {"k": rows.size() + 1, "label": label, "kind": kind, "ret": ret, "before": before, "after": after}
	rows.append(row)
	return row


## 停在第 [param i] 张牌的词 [param term] 上（富文本 meta_hover_started），走 [param sec] 秒
func hover(i: int, term: String, sec: float) -> Dictionary:
	return act("停在第 %d 张「%s」%.2f 秒" % [i + 1, term, sec], "hover", func() -> Variant:
		var b := body(i)
		if b == null:
			return "no_card"
		b.meta_hover_started.emit("term:" + term)
		return _wait_now(sec))


## 只走时间（鼠标不动）
func wait(sec: float) -> Dictionary:
	return act("再停 %.2f 秒" % sec, "wait", func() -> Variant: return _wait_now(sec))


func _wait_now(sec: float) -> Variant:
	var p := panel()
	if p == null:
		return "no_panel"
	var c := card(0)
	var at := c.get_global_rect().get_center() if c != null else Vector2.ZERO
	var step := 1.0 / 60.0
	var t := 0.0
	while t < sec - 0.0001:
		p.call("hover_tick", step, at)
		t += step
	_note_ref()
	return "%.2f" % sec


## 移出词（meta_hover_ended）
func leave(i: int) -> Dictionary:
	return act("移出第 %d 张的词" % (i + 1), "leave", func() -> Variant:
		var b := body(i)
		if b == null:
			return "no_card"
		b.meta_hover_ended.emit("")
		return "left")


## 点第 [param i] 张的词：说明窗自己那步（click_at 牌面上的点）→ 牌 button_down → meta_clicked → 牌 pressed
func click_term(i: int, term: String) -> Dictionary:
	return act("点第 %d 张的词「%s」" % [i + 1, term], "click_term", func() -> Variant:
		var c := card(i) as Button
		var b := body(i)
		if c == null or b == null:
			return "no_card"
		_tip_click(c.get_global_rect().get_center())
		c.button_down.emit()
		b.meta_clicked.emit("term:" + term)
		c.pressed.emit()
		_note_ref(c, term)
		return "clicked")


## 点第 [param i] 张的普通文字（选牌）
func click_card(i: int) -> Dictionary:
	return act("点第 %d 张（普通文字）" % (i + 1), "click_card", func() -> Variant:
		var c := card(i) as Button
		if c == null:
			return "no_card"
		var cid := String(face()[i]["cid"])
		_tip_click(c.get_global_rect().get_center())
		c.button_down.emit()
		c.pressed.emit()
		return cid)


## 按【重选】键（说明窗那步先跑）
func press_reroll() -> Dictionary:
	return act("按【重选】", "reroll", func() -> Variant:
		var p := panel()
		var b: Button = p.get("_reroll") if p != null else null
		if b == null or not b.visible:
			return "no_key"
		_tip_click(b.get_global_rect().get_center())
		if b.disabled:
			return "disabled"
		b.pressed.emit()
		return "pressed")


## 点遮罩空处（不在牌、键、窗上）
func click_empty() -> Dictionary:
	return act("点遮罩空处", "empty", func() -> Variant:
		return _tip_click(Vector2(8, viewport().get_visible_rect().size.y - 8)))


## Esc：真实按键事件推进视口（说明窗的 _input 先接；没被吃掉就到地图屏的 Esc）
func esc() -> Dictionary:
	return act("按 Esc", "esc", func() -> Variant:
		for down in [true, false]:
			var k := InputEventKey.new()
			k.keycode = KEY_ESCAPE
			k.physical_keycode = KEY_ESCAPE
			k.pressed = down
			viewport().push_input(k)
		return "esc")


## 收起再开：地图屏 close_level_pick → show_level_pick（经验值管那条路）
func close_pick() -> Dictionary:
	return act("收起选牌窗", "close", func() -> Variant:
		map().call("close_level_pick")
		_flush()
		return "closed")


func reopen() -> Dictionary:
	return act("重开选牌窗", "reopen", func() -> Variant:
		var ok: bool = map().call("show_level_pick")
		return ok)


## 切语言（设置里那一项；选牌窗收着时切）
func set_language(lang: String) -> Dictionary:
	return act("切到 %s" % lang, "lang", func() -> Variant:
		if flow.settings == null:
			flow.settings = GameSettings.new()
		flow.settings.language = lang
		flow.save_settings()
		UiText.apply(flow.settings)
		return lang)


func _tip_click(at: Vector2) -> Variant:
	var tp := tip()
	if tp == null or not is_instance_valid(tp):
		return "no_tip"
	var was := bool(tp.call("is_pinned"))
	tp.call("click_at", at)
	return "tip_closed" if was and not bool(tp.call("is_showing")) else "tip_kept"


## 记凭据：点词时按那张牌记；停够时按面板记着的牌记
func _note_ref(c: Object = null, term: String = "") -> void:
	var tp := Mod641Ref.tip_of(tip())
	if not bool(tp["showing"]):
		return
	if c == null:
		var p := panel()
		c = p.get("_hover_card") if p != null else null
		term = String(tp["term"])
		if not ref.is_empty() and String(ref["term"]) == term and c != null and is_instance_valid(c) and int(ref["obj"]) == c.get_instance_id():
			return
	if c == null or not is_instance_valid(c):
		return
	var r := Mod641Ref.ref_of(face(), c, String(tp["term"]) if term == "" else term, lv.draws)
	if not r.is_empty():
		ref = r


## 同步驱动里排队释放的旧屏 / 旧遮罩：从树上摘下，免得它们接住输入
func _flush() -> void:
	var host := game as Node
	for n in host.find_children("*", "", true, false):
		if n.is_queued_for_deletion() and n.get_parent() != null:
			n.get_parent().remove_child(n)
#endregion
