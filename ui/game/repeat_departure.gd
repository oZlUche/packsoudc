## STEWARD-01【照上回再来】在开局屏上做的事：角色、图、规模、难度、信仰、预设照上回挑，包和道具照上回摆，
## 再把和上回不一样的地方收成 [member missing]（少的几件）与 [member notes]（一句一条）。规则在 [RepeatTrip]
extends RefCounted

const SetupScreenScript := preload("res://ui/game/setup_screen.gd")

var setup: SetupScreenScript
var flow: GameFlow
var trip: Dictionary
## [{row, why, bag?, links: 断开的名字, sub: 顶上来那件的 uid（没有 = 0）}]
var missing: Array[Dictionary] = []
var notes: Array[String] = []
## 照上回摆上了几件
var placed := 0


func _init(p_setup: SetupScreenScript) -> void:
	setup = p_setup
	flow = p_setup.flow
	trip = RepeatTrip.of(flow.meta)


func same() -> bool:
	return missing.is_empty() and notes.is_empty()


#region 去哪、谁去
func choose_where() -> void:
	var chapter_note := _choose_chapter()
	if chapter_note != "":
		notes.append(chapter_note)
	else:
		_choose_scale()
	_choose_difficulty()
	_choose_character()
	_choose_faith()


## 对局记录里从新到旧，第一个 [param ok] 认的
func _recent(key: String, ok: Callable) -> StringName:
	for row in flow.meta.history:
		var id := StringName(String(row.get(key, "")))
		if id != &"" and ok.call(id):
			return id
	return &""


func _choose_chapter() -> String:
	var want := StringName(String(trip.get("chapter", "")))
	var def := flow.chapter_of(want)
	var chapters: Array[ChapterDef] = setup._chapters
	var at := chapters.find(def)
	if at >= 0:
		setup.choose_chapter(at)
		return ""
	var found := func(id: StringName) -> bool: return chapters.has(flow.chapter_of(id))
	setup.choose_chapter(maxi(0, chapters.find(flow.chapter_of(_recent("chapter", found)))))
	var why := UiText.t("again.no_map") if def == null else UiText.t("again.map_shut") % Names.of(def)
	return UiText.t("again.swapped") % [why, Names.of(setup.chapter())]


func _choose_scale() -> void:
	var want := StringName(String(trip.get("scale", "")))
	if want == &"" or setup.scale_options().is_empty():
		return
	if setup.scale_options().has(want):
		setup.choose_scale(want)
		return
	var recent := _recent("scale", func(id: StringName) -> bool: return setup.scale_options().has(id))
	if recent != &"":
		setup.choose_scale(recent)
	for o in SetupScreenScript.scale_options_of(setup.chapter()):
		if o["id"] == setup.scale_id:
			notes.append(UiText.t("again.swapped") % [UiText.t("again.no_scale"), String(o["display_name"])])


## 466：上回是契约难度就摆回那份铜板选择；老记录里的进阶 N 摆成对应的选择
func _choose_difficulty() -> void:
	var want := StringName(String(trip.get("difficulty", "")))
	if want == &"":
		return
	var def := flow.difficulty_of(want)
	var sel := Pact.clean(flow.meta.last_pact) if want == Pact.ID else Pact.legacy(def.level if def != null else 0)
	setup.set_pact(sel)
	var why := ""
	if want != Pact.ID and def == null:
		why = UiText.t("again.no_difficulty")
	elif setup.pact_selection != sel:
		why = UiText.t("again.difficulty_shut") % Names.of(Pact.compose(sel))
	if why != "":
		notes.append(UiText.t("again.swapped") % [why, Names.of(setup.difficulty())])


func _choose_character() -> void:
	var list: Array[CharacterDef] = setup._characters
	var usable := func(id: StringName) -> bool:
		var ch := flow.character_of(id)
		return list.has(ch) and setup.lock_reason(ch) == ""
	var want := StringName(String(trip.get("character", "")))
	if usable.call(want):
		setup.choose_character(list.find(flow.character_of(want)))
		return
	setup.choose_character(maxi(0, list.find(flow.character_of(_recent("character", usable)))))
	var def := flow.character_of(want)
	var why := UiText.t("again.no_character")
	if def != null:
		why = UiText.t("again.character_barred") % [Names.of(def), Names.of(setup.chapter())] if flow.characters_for(null).has(def) \
			else UiText.t("again.character_shut") % Names.of(def)
	if setup.character() != null:
		notes.append(UiText.t("again.swapped") % [why, Names.of(setup.character())])


func _choose_faith() -> void:
	if not trip.has("faith") or not setup.bar_shown(SetupScreenScript.BAR_FAITH):
		return
	var want := StringName(trip["faith"])
	if flow.faith_choice() != want and not flow.choose_god(want):
		notes.append(UiText.t("again.faith") % setup.faith_head_text())
	setup._sync_bar_heads()
#endregion


#region 带什么
func lay() -> void:
	var board: GridInventory = setup.board
	var m := flow.meta
	setup._lift_loan()
	if trip.has("bags") and setup._loans_box == null:
		setup._clear_preset()     # 补给、兜底的麻袋先收走，包才搬得动；下面挑预设时再放回来
		missing.append_array(RepeatTrip.lay_bags(m, board, trip["bags"]))
		if not missing.is_empty():
			_spare_bags()
	_choose_preset()
	var rows: Array = trip.get("carry", [])
	if rows.is_empty():
		pass
	elif not setup.chapter().allow_carry_in:
		notes.append(UiText.t("again.no_carry") % Names.of(setup.chapter()))
	else:
		var short := RepeatTrip.lay_carry(m, board, rows, setup.character())
		placed = rows.size() - short.size()
		missing.append_array(short)
	RepeatTrip.broken_links(board, missing, flow.items, _input)
	var hires := PackedStringArray()
	for id in String(trip.get("hires", trip.get("trial", ""))).split(",", false):
		var f := Commissions.faction(StringName(id))
		if f != null:
			hires.append(Specialties.name_of(f))
	if not hires.is_empty():     # FACTION-HIRE：要花钱，和收费预设一样不替玩家买
		notes.append(UiText.t("again.hires") % UiText.t("tip.list_sep").join(hires))


## 上回的包丢了：角色自己的初始包还在包架上就先用着
func _spare_bags() -> void:
	for id in setup.character().starting_bags:
		var inst := flow.meta.rack.first_of(id)
		if inst != null and RepeatTrip.movable(inst):
			flow.meta.rack.remove(inst.uid)
			if not setup.board.try_add(inst, true):
				flow.meta.put_bag(inst)


## 免费的照上回挑；要花钱、用券的不再买，只说一声
func _choose_preset() -> void:
	var id := StringName(String(trip.get("preset", "")))
	var sets: Array[LoadoutDef] = setup._preset_list()
	var at := -1
	for i in sets.size():
		if sets[i].id == id:
			at = i
	if at >= 0 and (sets[at].is_paid() or sets[at].is_advanced()):
		notes.append(UiText.t("again.preset_paid" if sets[at].is_paid() else "again.preset_ticket") % Names.of(sets[at]))
		at = -1
	elif at < 0 and id != &"":
		notes.append(UiText.t("again.preset_gone"))
	setup.choose_preset(at)


func _input() -> CompileInput:
	var ch: CharacterDef = setup.character()
	var inp := CompileInput.of(ch.baseline(), [] as Array[StatModifier], ch.combat_rules())
	inp.faith = FaithState.board_tag(setup.board)
	return inp
#endregion


#region 挑替代
func subs(i: int) -> Array[ItemInstance]:
	if missing[i].get("bag", false) or not setup.chapter().allow_carry_in:
		return [] as Array[ItemInstance]
	var defs: Array = setup.carried().map(func(inst: ItemInstance) -> ItemDef: return inst.def)
	return RepeatTrip.subs_for(flow.meta, setup.board, missing[i]["row"], flow.items, setup.character(), defs)


func can_sub() -> bool:
	for i in missing.size():
		if not subs(i).is_empty():
			return true
	return false


func take_sub(i: int, uid: int) -> bool:
	var inst := flow.meta.warehouse.get_item(uid)
	if inst == null or not RepeatTrip.movable(inst) or int(missing[i].get("sub", 0)) != 0 or not RepeatTrip.move_in(flow.meta, setup.board, inst, missing[i]["row"]):
		return false
	missing[i]["sub"] = uid
	return true


func drop_sub(i: int) -> void:
	if setup.carry_out(int(missing[i].get("sub", 0))):
		missing[i].erase("sub")
#endregion


## 出发前便条上写的
func summary(meal: String) -> String:
	var lines: Array[String] = []
	if placed > 0:
		lines.append(UiText.t("again.placed") % UiText.count(placed, "unit.item"))
	if meal != "":
		lines.append(meal)
	if flow.meta.last_carry_funds > 0:
		lines.append(UiText.t("again.cash") % flow.meta.last_carry_funds)
	return "\n".join(lines)
