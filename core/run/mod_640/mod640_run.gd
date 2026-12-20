## MOD-640 真实游戏屏的驱动：主菜单 → 基地（flow.show_meta）→ 科技页（meta 屏 show_tab("tech")），拿到它真实建的科技面板。
## 布置只改局外存档：科技等级（前置直接记上）、已交、仓库里放几件材料、追踪项；面板、按钮、上交入口都是宿主原样。
## 三种按法分开记：
## - live：真实点击（视口 push_input 按下 + 松开，打在按钮此刻的屏幕位置上；要真实帧排版，工具里用）；
## - now：此刻右板上那颗按钮的 pressed（与玩家点到它等价，测试里用）；
## - old：先前留住的旧按钮的 pressed（人工调用：右板重画后它已不在树上，玩家点不到）。
## 每一步记：页签、选中、树上可见节点、右板按钮（文字 / 灰 / 在不在树上）、两边节点的已交、仓库件数、追踪项；
## 副本（Mod640Target）在旧按钮按下时拿画按钮那一刻的凭据对照，算有效目标并在存档拷贝上交。界面对象只按方法名调。
class_name Mod640Run
extends RefCounted

const KEY := "mod640"

const HOST_POINTS := [
	{"at": "ui/game/tech_panel.gd show_tree", "use": "换页签：重建树、_selected 清空再落到这棵树第一个能点的节点（切回原页不回到先前选的那个）"},
	{"at": "ui/game/tech_panel.gd select / _on_tree_selected", "use": "选中节点；换树时先 show_tree"},
	{"at": "ui/game/tech_panel.gd _refresh", "use": "每次重画右板：【交 k】= submit_many.bind(道具 id, k)，只绑道具与件数，不绑节点"},
	{"at": "ui/game/tech_panel.gd submit_many", "use": "交给按下那一刻的 _selected；逐件 flow.submit_tech"},
	{"at": "core/run/game_flow.gd submit_tech → core/meta/tech_service.gd submit", "use": "还差才收（can_submit），收一件从仓库移走、已交 +1、发 changed（右板重画）"},
	{"at": "core/run/game_flow.gd track_tech", "use": "追踪项写在 meta.tracked_tech，与选中无关"},
	{"at": "save / load", "use": "Mod640Run.save / restore（开关）"},
]

var game: Object = null
var flow: GameFlow = null
var meta: MetaState = null
var screen: Object = null
var panel: Object = null
var notes: Array[String] = []
var adjust: Array[String] = []
var rows: Array = []
## 留住的旧按钮：名字 → {button, ticket, at}
var held: Dictionary = {}
## 盯着看的两个节点
var watch: Array[StringName] = []
var item: StringName = &""
var _pending: Dictionary = {}


static func save(cfg: Mod640Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod640Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod640Config.from({})
	return Mod640Config.from(m["cfg"])


static func look(cfg: Mod640Config, p_rows: Array) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "rows": p_rows.duplicate(true)}


#region 开局
## [param setup]：{levels: {id: 级}, deposits: {id: {道具: 件}}, items: {道具: 件}, track: id}；[param p_watch] 盯着的节点；[param p_item] 盯着的材料
static func open(make: Callable, prefix: String, setup: Dictionary, p_watch: Array, p_item: StringName) -> Mod640Run:
	var r := Mod640Run.new()
	r.game = make.call(prefix)
	r.flow = r.game.get("flow")
	r.meta = r.flow.meta
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
	for w in p_watch:
		r.watch.append(StringName(String(w)))
	r.item = p_item
	r.arrange(setup)
	r.enter()
	return r


## 布置局外存档（不经界面）
func arrange(setup: Dictionary) -> void:
	var lv: Dictionary = setup.get("levels", {})
	for id in lv:
		meta.tech_levels[String(id)] = int(lv[id])
	var dep: Dictionary = setup.get("deposits", {})
	for id in dep:
		meta.tech_deposits[String(id)] = (dep[id] as Dictionary).duplicate()
	var its: Dictionary = setup.get("items", {})
	var n := 0
	for id in its:
		for i in int(its[id]):
			var def := flow.items.get_def(StringName(String(id)))
			if def != null and meta.warehouse.try_add(ItemInstance.create(def, meta.allocate_uid()), true):
				n += 1
	if not flow.facility_open(&"tech"):     # 新档要办成开科技的剧情才开：直接记上「办成了」（与剧情发放写同一处）
		meta.commissions.grants["tech"] = true
		adjust.append("科技设施记为已开放（commissions.grants.tech）")
	if String(setup.get("track", "")) != "":
		meta.tracked_tech = StringName(String(setup["track"]))
	adjust.append("局外存档：科技等级 %s、已交 %s、仓库放 %s（放下 %d 件）%s" % [JSON.stringify(lv), JSON.stringify(dep), JSON.stringify(its), n,
		"、追踪 %s" % setup["track"] if String(setup.get("track", "")) != "" else ""])
	meta.changed.emit()


## 进基地、打开科技页（再调 = 重开：离开基地再进，新的屏、新的面板）
func enter() -> bool:
	flow.show_meta()
	tick()
	screen = game.call("base")
	if screen == null or not screen.has_method("show_tab"):
		notes.append("没进到基地屏")
		return false
	screen.call("show_tab", "tech")
	tick()
	panel = screen.call("tech_panel")
	return panel != null


func reopen() -> bool:
	flow.new_run()     # 离开基地（去开局页），再回基地 —— 导演换屏，基地屏与科技面板重建
	tick()
	var ok := enter()
	adjust.append("重开：去开局页再回基地，科技页是新建的面板")
	return ok


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")
#endregion


#region 读数
func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)


func tree() -> Object:
	return panel.call("tree") if panel != null else null


func selected() -> StringName:
	return panel.call("selected") if panel != null else &""


func current_tree() -> StringName:
	return panel.call("current_tree") if panel != null else &""


func button(item_id: StringName) -> Button:
	return panel.call("submit_button", item_id) if panel != null else null


## 树上画着的节点
func visible_nodes() -> Array[String]:
	var out: Array[String] = []
	var tv := tree()
	if tv == null:
		return out
	for d in (tv.get("defs") as Array):
		out.append(String((d as TechDef).id))
	return out


func snap() -> Dictionary:
	var dep := {}
	for w in watch:
		dep[String(w)] = TechService.deposited(meta, w, item)
	var b := button(item)
	var tk := ""
	if panel != null and panel.call("upgrade_button", selected()) != null:
		tk = (panel.call("upgrade_button", selected()) as Button).text
	return {"tree": String(current_tree()), "selected": String(selected()), "nodes": visible_nodes().size(), "deposits": dep, "stock": Mod640Target.owned(meta, item),
		"button": ({"text": b.text, "disabled": b.disabled, "in_tree": b.is_inside_tree()} if b != null else {}), "upgrade": tk,
		"tracked": String(meta.tracked_tech), "said": String(panel.call("line_text")) if panel != null else "", "cost": String((panel.call("panel_texts") as Dictionary)["cost"]) if panel != null else ""}
#endregion


#region 动作
## 开一步：记前态。[param kind] live / now / old / copy / setup
func act(label: String, kind: String) -> void:
	_pending = {"label": label, "kind": kind, "before": snap(), "changed": 0}
	if not meta.changed.is_connected(_count):
		meta.changed.connect(_count)


func _count() -> void:
	if not _pending.is_empty():
		_pending["changed"] = int(_pending["changed"]) + 1


## 收一步：记后态（测试同步调；工具等真实帧后调）
func done(ret: Variant = null, extra: Dictionary = {}) -> Dictionary:
	if _pending.is_empty():
		return {}
	var row := _pending.duplicate()
	row["ret"] = ret
	row["after"] = snap()
	row["k"] = rows.size() + 1
	var dd := {}
	for w in watch:
		dd[String(w)] = int(row["after"]["deposits"][String(w)]) - int(row["before"]["deposits"][String(w)])
	row["deposit_diff"] = dd
	row["stock_diff"] = int(row["after"]["stock"]) - int(row["before"]["stock"])
	row.merge(extra)
	rows.append(row)
	_pending = {}
	return row


## 按一颗按钮：live = 视口真实点击（打在它此刻的屏幕位置）；其余 = pressed
func press(b: Button, live: bool) -> Variant:
	if b == null:
		return "no_button"
	if not live:
		if not is_instance_valid(b):
			return "freed"
		b.pressed.emit()
		return "pressed"
	if not is_instance_valid(b) or not b.is_inside_tree():
		return "not_on_screen"
	var at := b.get_global_rect().get_center()
	var vp: Viewport = (game as Node).get_viewport()
	var mv := InputEventMouseMotion.new()     # 先移过去（悬停），再按下 + 松开；坐标按画布送（push_input 第二个参数）
	mv.position = at
	mv.global_position = at
	vp.push_input(mv, true)
	for down in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.pressed = down
		ev.position = at
		ev.global_position = at
		vp.push_input(ev, true)
	return "clicked@%d,%d" % [int(at.x), int(at.y)]


## 点树上的节点
func pick(id: StringName, live: bool) -> Variant:
	var tv := tree()
	var b: Button = tv.call("node_button", id) if tv != null else null
	return press(b, live)


## 点页签
func tab(tree_id: StringName, live: bool) -> Variant:
	var b: Button = panel.call("tree_tab", tree_id) if panel != null else null
	return press(b, live)


## 留住此刻这颗【交 k】（与画它那一刻的凭据）
func hold(tag: String) -> bool:
	var b := button(item)
	if b == null:
		return false
	var k := int(b.text.to_int()) if b.text.is_valid_int() else _k_of(b.text)
	var bound := Callable()
	for c: Dictionary in b.pressed.get_connections():     # 宿主给这颗按钮绑的那一下（submit_many.bind(道具, k)）；音效那条不要
		if (c["callable"] as Callable).get_method() == &"submit_many":
			bound = c["callable"]
	held[tag] = {"button": b, "bound": bound, "ticket": Mod640Target.ticket(meta, flow.tech_of(selected()), item, k), "at": rows.size()}
	return true


## 人工调旧按钮：按钮还在 → 发它的 pressed；宿主重画右板后它已释放 → 直接调它当时绑的那一下（面板还在才调得动）
func press_old(tag: String) -> Variant:
	var h: Dictionary = held.get(tag, {})
	var b: Variant = h.get("button")
	if is_instance_valid(b):
		(b as Button).pressed.emit()
		return "pressed"
	var bound: Callable = h.get("bound", Callable())
	if bound.is_valid():
		return "bound:%s" % str(bound.call())
	return "freed"


static func _k_of(text: String) -> int:
	var digits := ""
	for c in text:
		if c >= "0" and c <= "9":
			digits += c
	return int(digits) if digits != "" else 0


## 副本：拿旧凭据对照此刻面板，在存档拷贝上交。返回 {verdict, result}
func copy_press(tag: String) -> Dictionary:
	var h: Dictionary = held.get(tag, {})
	var tk: Dictionary = h.get("ticket", {})
	var def := flow.tech_of(StringName(String(tk.get("node", ""))))
	var v := Mod640Target.check(meta, tk, selected(), current_tree(), def)
	var copy := MetaState.from_dict(meta.to_dict(), flow.items, meta.rules, flow.tech_defs)
	var res := Mod640Target.submit_on(copy, def, tk, v)
	var other := {}
	for w in watch:
		other[String(w)] = TechService.deposited(copy, w, item)
	res["copy_deposits"] = other
	res["copy_stock"] = Mod640Target.owned(copy, item)
	return {"verdict": v, "result": res}
#endregion
