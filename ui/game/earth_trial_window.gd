## P07-0 大地免费试摆的窗口：沿用背包试摆窗（[LayoutTrialWindow] 的拖放、滚轮旋转、右键取消、悬停候选、撤销），
## 换成 [EarthTrial]：右栏写分层条件与离下一层还差几格、这一处与候选处的示例牌得失（磐石护甲、支柱增益、天光真实伤害）、
## 缺了哪张牌、盾自己的格挡（不随摆法变）；底下多【重置】和三张示例牌的开关，收尾键写【返回】。
## 【展开详情】才给示例格。零花费、零奖励，关掉整份丢掉
## P07-1K: a "try two shields" key opens the two-shield free trial ([P07EarthDemoWindow], free mode only) on the
## same host. This window hides meanwhile and keeps its board, card toggles and undo record; Back or Esc there
## comes back here with the focus on the key, and the next press opens a fresh trial. The X of either window
## closes both. No key when the demo shield is missing from content.
class_name EarthTrialWindow
extends "res://ui/game/layout_trial_window.gd"

## P07-1K key and its note (local text)
const PAIR_TEXT := {
	"key": {"zh": "再借一面盾", "en": "Try two shields"},
	"note": {"zh": "另开一份试摆 · 免费 · 无奖励", "en": "A separate trial · free · no rewards"},
}

var _items: ItemDatabase = null
## 示例牌开关（牌 id → 键）
var card_keys: Dictionary = {}
var reset_key: Button = null
## P07-1K: the two-shield trial on show (null = none), its key and note
var pair_window: P07EarthDemoWindow = null
var pair_key: Button = null
var pair_note: Label = null
var _pair_box: VBoxContainer = null
var _closing := false


## 开窗：[param host] 是挂窗口的节点（万神院页 / 独立场景的根）
static func open(host: Node, items: ItemDatabase) -> EarthTrialWindow:
	if host == null or not EarthTrial.available(items):
		return null
	var w := EarthTrialWindow.new()
	w._items = items
	w.demo = true
	w.done_key = "earth_trial.back"
	host.add_child(w)
	w.start(EarthTrial.scratch(items))     # 这份草稿局只给基类取名字用；试摆对象另建（[method _make_trial]）
	return w


func _make_trial(_run_unused: RunState) -> Trial:
	var made := EarthTrial.new(_items)
	_run = made._run     # 名字、来源都按试摆自己的草稿局取
	return made


func _title_key() -> String:
	return "earth_trial.title"


func _bench_key() -> String:
	return "earth_trial.bench"


func earth() -> EarthTrial:
	return trial as EarthTrial


func _more_controls(bg: Control) -> void:
	reset_key = UiTheme.make_stone_button(UiText.t("earth_trial.reset"), reset)
	controls.add_child(reset_key)
	controls.move_child(reset_key, 1)     # 撤销、重置挨着
	var scroll := _report.get_parent() as Control
	scroll.size.y = 520.0     # 右栏让出底下给示例牌开关（英文大字号放不下一行就折成两行）
	var row := HFlowContainer.new()
	row.name = "Cards"
	row.position = Vector2(682, 604)
	row.size = Vector2(470, 0)
	bg.add_child(row)
	for cid in EarthTrial.CARDS:
		var c: StringName = cid
		var b := StoneChip.toggle(_card_name(c), func(): _flip(c))
		(b as StoneChip).set_state_ink("on", UiTheme.STONE_INK)     # LIVE-EARTH-01：勾上和没勾用同一种刻字色，原来勾上的看不清
		b.set_pressed_no_signal(earth().has_card(c))
		card_keys[c] = b
		row.add_child(b)
	if pair_available(_items):     # P07-1K: the key and its note head the right column, the report starts below
		_pair_box = VBoxContainer.new()
		_pair_box.name = "Pair"
		_pair_box.position = Vector2(682, 72)
		_pair_box.size = Vector2(470, 0)
		bg.add_child(_pair_box)
		pair_key = UiTheme.make_stone_button(pair_tx("key"), open_pair)
		pair_key.name = "PairKey"
		pair_key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_pair_box.add_child(pair_key)
		pair_note = UiTheme.make_label(pair_tx("note"), 16, Color("f6e8cd"))
		_pair_box.add_child(pair_note)
		_place_report()


## P07-1K: the report starts under the key and its note (box sizes are read at once, no layout pass needed)
## and still ends above the card toggles
func _place_report() -> void:
	var scroll := _report.get_parent() as Control
	var top := 72.0
	if _pair_box != null and _pair_box.visible:
		var h := _pair_box.get_combined_minimum_size().y
		_pair_box.size = Vector2(470, h)
		top += h + 10.0
	scroll.position.y = top
	scroll.size.y = 592.0 - top


#region P07-1K two shields
static func pair_tx(key: String) -> String:
	return UiText.pick(PAIR_TEXT.get(key, null), key)


## The two-shield trial can open on [param items] (its lent shield is in content)
static func pair_available(items: ItemDatabase) -> bool:
	return P07EarthDemo.available(items)


## Open the two-shield free trial over this window (a drag in progress is dropped first, nowhere).
## Null when it cannot open: this window stays, and the key goes if the content is missing
func open_pair() -> P07EarthDemoWindow:
	if pair_window != null or pair_key == null or _closing or not visible or is_queued_for_deletion():
		return pair_window
	if _uid != 0:
		_cancel_drag()
	var host := get_parent()
	if host == null or not pair_available(_items):
		_pair_box.visible = false     # nothing that would do nothing
		_place_report()
		_refresh()
		return null
	pair_key.release_focus()
	exclusive = false     # one modal window at a time: this one steps aside while the other shows
	hide()
	pair_window = P07EarthDemoWindow.open(host, _items, "pantheon", true)
	if pair_window == null:
		_come_back()
		return null
	pair_window.on_end = _pair_ended
	pair_window.on_close_all = _close
	pair_window.grab_focus()
	return pair_window


## The two-shield trial went (Back, Esc, or its own close): it is still on show at this point, so it hands
## the modal slot back first
func _pair_ended(_changed := false) -> void:
	if pair_window != null:
		pair_window.exclusive = false
	pair_window = null
	if _closing or is_queued_for_deletion():
		return
	_come_back()


func _come_back() -> void:
	show()
	exclusive = true
	grab_focus()
	if pair_key != null and pair_key.is_visible_in_tree():
		pair_key.grab_focus()
	_refresh()


## Closing this window drops the two-shield trial too
func _close() -> void:
	_closing = true
	if pair_window != null and is_instance_valid(pair_window):
		var p := pair_window
		pair_window = null
		p.on_close_all = Callable()
		p._close()
	super._close()
#endregion


func _flip(cid: StringName) -> void:
	earth().set_card(cid, not earth().has_card(cid))
	(card_keys[cid] as Button).set_pressed_no_signal(earth().has_card(cid))
	_refresh()


func reset() -> void:
	if _uid != 0:
		return
	earth().reset()
	_refresh()


func _card_name(cid: StringName) -> String:
	var def := earth().level().card_def(cid)
	return Names.of(def) if def != null else String(cid)


func _role_word(role: StringName) -> String:
	return UiText.t("tip.role_%s" % role) if role != &"" else UiText.t("earth_trial.off_board")


## 右栏：条件与差距 → 这一处（悬停时：这一处 → 候选处）→ 三张示例牌的得失 → 缺的牌 → 盾自己的格挡 → 展开后的示例格
func describe(target: GridInventory) -> String:
	var et := earth()
	var uid := et.shield_uid()
	var now := et.measure(et.board)
	var next := et.measure(target)
	grid.earth_roles = next["roles"]     # 棋盘上的分层遮罩跟着候选走
	var shield := Names.of_item(et.item(uid))
	var lines: Array[String] = []
	lines.append(UiText.t("earth_trial.rules"))
	var a: StringName = (now["roles"] as Dictionary).get(uid, &"")
	var b: StringName = (next["roles"] as Dictionary).get(uid, &"")
	lines.append("\n" + (UiText.t("earth_trial.role") % [shield, _role_word(b)] if a == b else UiText.t("earth_trial.role_move") % [shield, _role_word(a), _role_word(b)]))
	lines.append(_gap(target, uid, b))
	lines.append("")
	var rock := _card_name(EarthHeavenPerk.ROCK)
	var pillar := _card_name(EarthHeavenPerk.PILLAR)
	var sky := _card_name(EarthHeavenPerk.SKY)
	lines.append(UiText.t("earth_trial.armor") % rock + "   " + arrow(float(now["armor"]), float(next["armor"])))
	var boons_a := int(now["pillars"]) if int(now["stacks"]) > 0 else 0
	var boons_b := int(next["pillars"]) if int(next["stacks"]) > 0 else 0
	lines.append(UiText.t("earth_trial.boons") % pillar + "   " + arrow(float(boons_a), float(boons_b)) + "  " + UiText.t("earth_trial.stacks") % int(next["stacks"] if int(next["stacks"]) > 0 else now["stacks"]))
	lines.append(UiText.t("earth_trial.sky") % sky + "   " + arrow(float(now["sky"]), float(next["sky"])))
	for pair in [[EarthHeavenPerk.ROCK, EarthHeaven.GROUND, rock], [EarthHeavenPerk.PILLAR, EarthHeaven.PILLAR, pillar], [EarthHeavenPerk.SKY, EarthHeaven.DOME, sky]]:
		if not et.has_card(pair[0]):
			lines.append(UiText.t("earth_trial.missing") % [pair[2], _role_word(pair[1])])
	var block := _block(et.item(uid))
	if block > 0:
		lines.append("\n" + UiText.t("earth_trial.block") % [shield, block])
	if _expanded:
		lines.append("\n" + UiText.t("earth_trial.examples") % [
			_cell(EarthTrial.EXAMPLES[EarthHeaven.GROUND]), _cell(EarthTrial.EXAMPLES[EarthHeaven.PILLAR]), _cell(EarthTrial.EXAMPLES[EarthHeaven.DOME])])
	lines.append("\n" + UiText.t("earth_trial.note"))
	return "\n".join(lines)


## 离下一层还差几格
func _gap(target: GridInventory, uid: int, role: StringName) -> String:
	var r := EarthTrial.reach(target, uid)
	if r.is_empty():
		return UiText.t("earth_trial.gap_off")
	match role:
		EarthHeaven.GROUND:
			return UiText.t("earth_trial.gap_ground") % maxi(1, 1 - int(r["near"]))
		EarthHeaven.PILLAR:
			return UiText.t("earth_trial.gap_pillar") % maxi(1, int(r["top"]) - int(r["far"]))
	return UiText.t("earth_trial.gap_dome")


static func _cell(c: Vector2i) -> String:
	return "(%d, %d)" % [c.x, c.y]


static func _block(inst: ItemInstance) -> int:
	if inst == null or inst.def == null or inst.def.combat == null:
		return 0
	var stats: Dictionary = inst.def.combat.base_stats
	return int(stats.get(BattleStats.BLOCK, stats.get(String(BattleStats.BLOCK), 0)))


func _refresh() -> void:
	super._refresh()
	if reset_key != null:
		reset_key.disabled = not earth().can_undo() and earth().board.to_dict() == earth()._run.board.to_dict()
