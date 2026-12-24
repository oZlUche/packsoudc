## TECH-NEW-01：【预演】【活结】【换柄】这一局各几级、这张图用了几次。规则分别在 [Rehearsal]、本文件、[SpareHandle]；【夹层】在出发前就定了，记在包上（[FalseBottom]）。
##
## 活结：开战前把一件东西先放地上。东西仍在原来的格子里（谁也占不了），只是这一场的摆法里没有它：
## [method RunState.battle_board] 给的那份棋盘不含它，编译、敌情、称包都看那一份；打完记号去掉，就还在原处
class_name KnackModule
extends RunModule

const ID := &"knacks"
const REHEARSE := "rehearse"
const LOOSE := "loose"
const HANDLE := "handle"
## 哪项科技给哪一样
const TECHS := {REHEARSE: &"rehearsal", LOOSE: &"quick_release", HANDLE: &"spare_handles"}
const MAX_LEVEL := 2
## 每张图几次，按级
const USES := {REHEARSE: [0, 1, 2], LOOSE: [0, 1, 3]}

## 几级：{哪一样: 级}，整趟不变
var levels: Dictionary = {}
## 这张图用了几次：{哪一样: 次}
var used: Dictionary = {}
## 放在地上的那一件，和是哪一场：{"uid", "fight"}；没有 = 空
var aside: Dictionary = {}
## 预演算过的：{"fight": 哪一场, "rows": [[秒, 对方剩几成], …]}
var shown: Dictionary = {}

var _fighting := false


static func of(run: RunState) -> KnackModule:
	var m := run.module(ID) as KnackModule if run != null else null
	return m if m != null and not m.paused else null


static func level_of(run: RunState, what: String) -> int:
	var m := of(run)
	return int(m.levels.get(what, 0)) if m != null else 0


static func input_of(meta: MetaState) -> Dictionary:
	var out := {}
	for what: String in TECHS:
		var lv := TechService.level(meta, TECHS[what]) if meta != null else 0
		if lv > 0:
			out[what] = mini(lv, MAX_LEVEL)
	return out


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	_run = run
	if run != null and not run.modules_saved.has(String(ID)):
		levels = _clean(run.module_input(ID), MAX_LEVEL)


func to_dict() -> Dictionary:
	var out := {"levels": levels.duplicate(), "used": used.duplicate()}
	if not aside.is_empty():
		out["aside"] = aside.duplicate()
	if not shown.is_empty():
		out["shown"] = shown.duplicate(true)
	return out


func restore(d: Dictionary) -> void:
	levels = _clean(d.get("levels"), MAX_LEVEL)
	used = _clean(d.get("used"), 99)
	aside = {}
	shown = {}
	var a: Variant = d.get("aside")
	if a is Dictionary and a.get("fight") is String and (a.get("uid") is int or a.get("uid") is float):
		aside = {"uid": int(a["uid"]), "fight": a["fight"]}
	var s: Variant = d.get("shown")
	if s is Dictionary and s.get("fight") is String and s.get("rows") is Array:
		var rows := []
		for r: Variant in s["rows"]:
			if r is Array and (r as Array).size() == 2:
				rows.append([float(r[0]), int(r[1])])
		shown = {"fight": s["fight"], "rows": rows}


static func _clean(raw: Variant, top: int) -> Dictionary:
	var out := {}
	for what: String in (raw if raw is Dictionary else {}):
		if TECHS.has(what) and (raw[what] is int or raw[what] is float):
			out[what] = clampi(int(raw[what]), 0, top)
	return out


func left(what: String) -> int:
	return maxi(0, int((USES[what] as Array)[clampi(int(levels.get(what, 0)), 0, MAX_LEVEL)]) - int(used.get(what, 0)))


func spend(what: String) -> void:
	used[what] = int(used.get(what, 0)) + 1


## 等着开打的这一场的记号；没有等着的 = 空
func fight_key() -> String:
	var p := _run.events.pending_battle if _run != null and _run.events != null else {}
	return "%d:%s:%s" % [int(p.get("node", -1)), String(p.get("kind", "")), String((p.get("content", {}) as Dictionary).get("enemy", ""))] if not p.is_empty() else ""


#region 活结
## 现在放在地上的那一件（没有 = [constant GridInventory.EMPTY_UID]）
func aside_uid() -> int:
	if aside.is_empty() or _run == null or _run.board == null or not _run.board.has_item(int(aside["uid"])):
		return GridInventory.EMPTY_UID
	return int(aside["uid"]) if _fighting or String(aside["fight"]) == fight_key() else GridInventory.EMPTY_UID


static func is_aside(run: RunState, uid: int) -> bool:
	var m := of(run)
	return m != null and uid != GridInventory.EMPTY_UID and m.aside_uid() == uid


## 不含地上那一件的棋盘；没放东西就是原来那块。副本里的东西和原件共用 [member ItemInstance.state]
static func fight_board(run: RunState, board: GridInventory) -> GridInventory:
	var m := of(run)
	var uid := m.aside_uid() if m != null else GridInventory.EMPTY_UID
	if uid == GridInventory.EMPTY_UID or not board.has_item(uid):
		return board
	var out := board.layout_copy()
	for inst: ItemInstance in out.items():
		inst.state = board.get_item(inst.uid).state
	out.remove(uid)
	return out


## 这一件能不能先放地上（空 = 能；"no" = 不用提；别的是文案键）
func aside_why(inst: ItemInstance) -> String:
	if int(levels.get(LOOSE, 0)) <= 0 or inst == null or inst.def == null or fight_key() == "" or _run.board.get_item(inst.uid) != inst:
		return "no"
	if _run.board.acts_as_bag(inst.def) or inst.is_pinned() or inst.is_staked():
		return "no"
	if aside_uid() == inst.uid:
		return ""
	if left(LOOSE) <= 0:
		return "knack.aside_used"
	if BoardStack.in_stack(_run.board, inst.uid):
		return "knack.aside_stack"
	return ""


## 放下去；已经放着的那件再按一下拿回来。一场只放一件，再放别的就换成它
func toggle_aside(inst: ItemInstance) -> bool:
	if aside_why(inst) != "":
		return false
	aside = {} if aside_uid() == inst.uid else {"uid": inst.uid, "fight": fight_key()}
	_run.board.touch()
	return true


func action(inst: ItemInstance) -> ItemActions.Action:
	var why := aside_why(inst)
	if why == "no":
		return null
	var on := aside_uid() == inst.uid
	var a := ItemActions.make(&"aside", UiText.t("knack.aside_back") if on else UiText.t("knack.aside") % left(LOOSE), func(): toggle_aside(inst))
	return a if why == "" else ItemActions.disable(a, UiText.t(why))


## 开打（true）那一刻记一次；打完（false）原样拿回来
func fight_span(on: bool) -> void:
	if on:
		if aside_uid() == GridInventory.EMPTY_UID:
			aside = {}
			return
		_fighting = true
		spend(LOOSE)
	else:
		_fighting = false
		aside = {}
#endregion
