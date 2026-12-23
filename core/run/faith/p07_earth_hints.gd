## P07-1G: on-demand hints for the earth "share the guard" trial (the 1C demo boards).
## Three pure reads. None of them changes the board, an instance, the uid counter, a save or the random
## stream, and none sends a battle report or a discovery event:
## - [method status]: conditions and state of ONE source shield, straight from the 1A preview
##   ([P07EarthShare]) with the trial off and on: the 1A reason, the real receiver, and this source's own
##   contribution table before / after the move. Base block and other sources are left out.
## - [method gap]: only what is missing right now (cells on the outer ring, cells on the centre ring,
##   corner-only contact, a touching item that cannot receive, the other shield set aside or nowhere)
##   and whether moving can fix it at all ([code]solvable[/code]).
## - [method examples]: layouts ONE plain move away in which the source would pass its guard on. Each
##   candidate moves one item on a layout copy: in bounds, no overlap, no blocked cell, nothing displaced;
##   then the 1A preview on that copy must answer "disabled" (would move with the trial on). An empty
##   list only means none was found in one move, never that no layout exists.
class_name P07EarthHints
extends RefCounted

#region gap kinds
const GAP_READY := "ready"                    # nothing missing: the 1A preview would move the guard
const GAP_OFF_BOARD := "off_board"            # the source is set aside
const GAP_NO_LAYER := "no_layer"              # no earth guard layer (moving cannot fix)
const GAP_BENCHED := "benched"                # marked not fighting (moving cannot fix)
const GAP_DORMANT := "dormant"                # dormant this battle (moving cannot fix)
const GAP_EDGE := "edge"                      # some cells on the outer ring: counts as ground
const GAP_CENTRE := "centre"                  # covers the deepest ring: counts as dome
const GAP_DIAGONAL := "diagonal"              # only corner contact with a shield that could receive
const GAP_CANNOT_RECEIVE := "cannot_receive"  # shares an edge only with items that cannot receive
const GAP_NO_CONTACT := "no_contact"          # another shield could receive but shares no edge
const GAP_SET_ASIDE := "set_aside"            # the only shields that could receive are set aside
const GAP_ALONE := "alone"                    # no other shield could receive at all
const GAP_UNKNOWN := "unknown"                # invalid input: nothing safe to say
#endregion

## Why a touching item cannot receive (mirror of the filter in [method BuildLayers.pillar_target])
const WHY_NOT_SHIELD := "not_shield"
const WHY_BENCHED := "benched"
const WHY_DORMANT := "dormant"

const DIAGONALS: Array[Vector2i] = [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]
## A move out of the set-aside tray sorts after every move on the board
const FROM_TRAY := 1000


## Conditions and state of [param source] on [param board].
## {reason (1A, trial off), ready, source_uid, target_uid, role, before, after, loss, gain}:
## ready = the 1A preview would move the guard ("disabled" with the trial off); then target_uid is the
## receiver the rule already picked, before / after are this source's contribution with the trial off /
## on, loss = what the source gives up, gain = what the receiver gets. Not ready: after == before.
static func status(board: GridInventory, dormant: Dictionary, source: int) -> Dictionary:
	var fighters := P07EarthDemo.fighters_of(board)
	var off := P07EarthShare.preview(board, fighters, dormant, source, false)
	var reason := String(off["reason"])
	var ready := reason == P07EarthShare.REASON_DISABLED
	var before: Dictionary = off["before"]
	var after: Dictionary = before
	var target := GridInventory.EMPTY_UID
	if ready:
		var on := P07EarthShare.preview(board, fighters, dormant, source, true)
		after = on["after"]
		target = int(off["target_uid"])
	var role: StringName = EarthHeaven.roles(board, true).get(source, &"") if board != null else &""
	return {"reason": reason, "ready": ready, "source_uid": source, "target_uid": target, "role": role,
		"before": before, "after": after,
		"loss": int(before.get(source, 0)) - int(after.get(source, 0)),
		"gain": int(after.get(target, 0)) - int(before.get(target, 0)) if ready else 0}


## What is missing now for [param source] to pass its guard on. [param spare] = instances set aside
## (not on the board) that could be put back. Returns
## {reason (1A), kind (GAP_*), solvable, alone, mine, theirs, edge, hole, names, why}:
## - mine / theirs: board cells to point at (the source's offending cells; the other shield's corner cells)
## - edge / hole: how many of the source's outer-ring cells touch the board edge / a blocked cell
## - names: uids the text names (receivers out of reach, or the touching items that cannot receive)
## - why: uid -> WHY_* for touching items that cannot receive
## - alone: no other shield could receive, on the board or set aside
## - solvable: moving items can change the answer (false for no layer, benched, dormant, ready, alone)
static func gap(board: GridInventory, dormant: Dictionary, source: int, spare: Array = []) -> Dictionary:
	var out := {"reason": "", "kind": GAP_UNKNOWN, "solvable": false, "alone": false, "mine": [], "theirs": [],
		"edge": 0, "hole": 0, "names": [], "why": {}}
	if board == null:
		return out
	var fighters := P07EarthDemo.fighters_of(board)
	var reason := String(P07EarthShare.preview(board, fighters, dormant, source, false)["reason"])
	out["reason"] = reason
	var receivers := _receivers(board, fighters, dormant, source, spare)
	out["alone"] = receivers.is_empty()
	var movable := true
	match reason:
		P07EarthShare.REASON_DISABLED, P07EarthShare.REASON_SHARED:
			out["kind"] = GAP_READY
			movable = false
		P07EarthShare.REASON_NO_LAYER:
			out["kind"] = GAP_NO_LAYER
			movable = false
		P07EarthShare.REASON_BENCHED:
			out["kind"] = GAP_BENCHED
			movable = false
		P07EarthShare.REASON_DORMANT:
			out["kind"] = GAP_DORMANT
			movable = false
		P07EarthShare.REASON_UNKNOWN_SOURCE:
			movable = _off_board(out, _spare_of(spare, source), dormant)
		P07EarthShare.REASON_GROUND:
			_edge(out, board, board.get_item(source))
		P07EarthShare.REASON_DOME:
			_centre(out, board, board.get_item(source))
		P07EarthShare.REASON_NO_NEIGHBOUR:
			_contact(out, board, fighters, dormant, board.get_item(source), receivers)
		_:
			movable = false
	if String(out["kind"]) == GAP_UNKNOWN:
		movable = false
	out["solvable"] = movable and not bool(out["alone"])
	return out


## Layouts one plain move away in which [param source] would pass its guard on, best first:
## fewest cells moved (a turn counts one), the source before other items, then row, column, turn.
## Each: {uid, at, rot, cells (board cells it would cover), target_uid, before (1A table on that copy),
## steps, from_tray}. Movers = every non-bag, unlocked item on the board plus [param spare]; turns
## that cover the same cells are tried once (the current turn first).
static func examples(board: GridInventory, dormant: Dictionary, source: int, spare: Array = []) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if board == null:
		return out
	var movers: Array[ItemInstance] = []
	for raw in board.items():
		var inst := raw as ItemInstance
		if not board.acts_as_bag(inst.def) and not board.is_locked(inst.uid):
			movers.append(inst)
	for raw in spare:
		var inst := raw as ItemInstance
		if inst != null and inst.def != null and not board.has_item(inst.uid) and not board.acts_as_bag(inst.def):
			movers.append(inst)
	movers.sort_custom(func(x: ItemInstance, y: ItemInstance) -> bool: return x.uid < y.uid)
	for m in movers:
		var on_board := board.has_item(m.uid)
		var now_key := _shape_key(m.def, m.rotation)
		var seen := {}
		for k in 4:
			var rot := (m.rotation + k) % 4
			var key := _shape_key(m.def, rot)
			if seen.has(key):
				continue
			seen[key] = true
			for y in board.size.y:
				for x in board.size.x:
					var at := Vector2i(x, y)
					if on_board and at == m.origin and key == now_key:
						continue     # not a move
					var copy := moved(board, m, at, rot)
					if copy == null:
						continue
					var p := P07EarthShare.preview(copy, P07EarthDemo.fighters_of(copy), dormant, source, false)
					if String(p["reason"]) != P07EarthShare.REASON_DISABLED:
						continue
					var steps := FROM_TRAY
					if on_board:
						steps = absi(at.x - m.origin.x) + absi(at.y - m.origin.y) + (0 if key == now_key else 1)
					out.append({"uid": m.uid, "at": at, "rot": rot, "cells": cells_at(m.def, at, rot),
						"target_uid": int(p["target_uid"]), "before": p["before"], "steps": steps, "from_tray": not on_board})
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return _before(x, y, source))
	return out


## [param board] after moving [param inst] (on the board or set aside) to [param at] / [param rot] as a
## plain move: a layout copy, the item lifted and put down, nothing displaced. null when the spot is
## out of bounds, blocked or taken. Same steps as [method LayoutTrial.preview] for one item.
static func moved(board: GridInventory, inst: ItemInstance, at: Vector2i, rot: int) -> GridInventory:
	if board == null or inst == null or inst.def == null:
		return null
	var copy := board.layout_copy()
	var lead := copy.get_item(inst.uid)
	if lead != null:
		copy.remove(inst.uid)
		lead.container_id = copy.id
	else:
		lead = inst.layout_copy()
	if not copy.can_place_item(lead, at, rot) or not copy.place(lead, at, rot):
		return null
	return copy


## Board cells covered by [param def] at [param at] / [param rot]
static func cells_at(def: ItemDef, at: Vector2i, rot: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in def.cells_rotated(rot):
		out.append(at + c)
	return out


#region gap details
static func _off_board(out: Dictionary, inst: ItemInstance, dormant: Dictionary) -> bool:
	if inst == null:
		return false
	if StringName(String(TempLayers.of(inst).get("kind", ""))) != TempLayers.EARTH_GUARD:
		out["kind"] = GAP_NO_LAYER
		return false
	if inst.is_benched():
		out["kind"] = GAP_BENCHED
		return false
	if dormant.has(inst.uid):
		out["kind"] = GAP_DORMANT
		return false
	out["kind"] = GAP_OFF_BOARD
	return true


## Ground: the source's cells on the outer ring (depth 0), and what makes each one outer
static func _edge(out: Dictionary, board: GridInventory, src: ItemInstance) -> void:
	out["kind"] = GAP_EDGE
	var deep := EarthHeaven.depths(board)
	var mine: Array = []
	var edge := 0
	var hole := 0
	for c in _cells(src):
		if int(deep.get(c, 0)) != 0:
			continue
		mine.append(c)
		var by_edge := false
		var by_hole := false
		for d in EarthHeaven.DIRS:
			var n: Vector2i = c + d
			if not board.in_bounds(n):
				by_edge = true
			elif board.is_blocked(n):
				by_hole = true
		edge += 1 if by_edge else 0
		hole += 1 if by_hole else 0
	out["mine"] = _rows(mine)
	out["edge"] = edge
	out["hole"] = hole


## Dome: the source's cells on the deepest ring
static func _centre(out: Dictionary, board: GridInventory, src: ItemInstance) -> void:
	out["kind"] = GAP_CENTRE
	var deep := EarthHeaven.depths(board)
	var top := 0
	for c in deep:
		top = maxi(top, int(deep[c]))
	var mine: Array = []
	for c in _cells(src):
		if top > 0 and int(deep.get(c, -1)) == top:
			mine.append(c)
	out["mine"] = _rows(mine)


## A pillar with no receiver: what touches it, and where the receivers are
static func _contact(out: Dictionary, board: GridInventory, fighters: Array[int], dormant: Dictionary,
		src: ItemInstance, receivers: Array[int]) -> void:
	var mine := _cells(src)
	var touching := {}
	var corners := {}
	for c in mine:
		for d in EarthHeaven.DIRS:
			var u := board.cell_uid(c + d)
			if u != GridInventory.EMPTY_UID and u != src.uid:
				touching[u] = true
		for d in DIAGONALS:
			var u := board.cell_uid(c + d)
			if u != GridInventory.EMPTY_UID and u != src.uid:
				(corners.get_or_add(u, []) as Array).append([c, c + d])
	if not touching.is_empty():
		var why := {}
		var names: Array = touching.keys()
		names.sort()
		for u in names:
			var w := _why_not(board.get_item(int(u)), fighters, dormant)
			if w == "":
				out["kind"] = GAP_UNKNOWN     # the rule would have picked it: inputs disagree
				return
			why[u] = w
		out["kind"] = GAP_CANNOT_RECEIVE
		out["names"] = names
		out["why"] = why
		return
	var diag: Array = []
	for u in corners:
		if receivers.has(int(u)) and board.has_item(int(u)):
			diag.append(int(u))
	diag.sort()
	if not diag.is_empty():
		var a: Array = []
		var b: Array = []
		for u in diag:
			for pair in corners[u]:
				if not a.has(pair[0]):
					a.append(pair[0])
				if not b.has(pair[1]):
					b.append(pair[1])
		out["kind"] = GAP_DIAGONAL
		out["names"] = diag
		out["mine"] = _rows(a)
		out["theirs"] = _rows(b)
		return
	var on_board: Array = []
	var aside: Array = []
	for u in receivers:
		if board.has_item(u):
			on_board.append(u)
		else:
			aside.append(u)
	if not on_board.is_empty():
		out["kind"] = GAP_NO_CONTACT
		out["names"] = on_board
	elif not aside.is_empty():
		out["kind"] = GAP_SET_ASIDE
		out["names"] = aside
	else:
		out["kind"] = GAP_ALONE


## Other items that could receive this source's guard if they touched it: fighting (or set aside and
## not marked benched), not dormant, a shield with block. uid ascending.
static func _receivers(board: GridInventory, fighters: Array[int], dormant: Dictionary, source: int, spare: Array) -> Array[int]:
	var out: Array[int] = []
	for uid in fighters:
		if uid != source and _why_not(board.get_item(uid), fighters, dormant) == "":
			out.append(uid)
	for raw in spare:
		var inst := raw as ItemInstance
		if inst == null or inst.uid == source or board.has_item(inst.uid) or out.has(inst.uid):
			continue
		if inst.def != null and not board.acts_as_bag(inst.def) and _why_not(inst, [] as Array[int], dormant, true) == "":
			out.append(inst.uid)
	out.sort()
	return out


## "" when [param inst] could receive; else WHY_*. [param aside] = judged as if put back on the board.
static func _why_not(inst: ItemInstance, fighters: Array[int], dormant: Dictionary, aside: bool = false) -> String:
	if inst == null or inst.def == null or not inst.def.tags.has(&"shield") or ItemAffixes.stat_of(inst.def) != &"block":
		return WHY_NOT_SHIELD
	if inst.is_benched() or not (aside or fighters.has(inst.uid)):
		return WHY_BENCHED
	if dormant.has(inst.uid):
		return WHY_DORMANT
	return ""


static func _spare_of(spare: Array, uid: int) -> ItemInstance:
	for raw in spare:
		var inst := raw as ItemInstance
		if inst != null and inst.uid == uid:
			return inst
	return null


static func _cells(inst: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if inst == null:
		return out
	for local in inst.cells():
		out.append(inst.origin + local)
	return out
#endregion


## Cells by row, then column (stable text and drawing order)
static func _rows(cells: Array) -> Array:
	var out := cells.duplicate()
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return out


## Same covered cells = same key (a square shield turned is the same layout)
static func _shape_key(def: ItemDef, rot: int) -> String:
	var cells := def.cells_rotated(rot)
	cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	return var_to_str(cells)


static func _before(x: Dictionary, y: Dictionary, source: int) -> bool:
	var kx := [int(x["steps"]), 0 if int(x["uid"]) == source else 1, (x["at"] as Vector2i).y, (x["at"] as Vector2i).x, int(x["rot"]), int(x["uid"])]
	var ky := [int(y["steps"]), 0 if int(y["uid"]) == source else 1, (y["at"] as Vector2i).y, (y["at"] as Vector2i).x, int(y["rot"]), int(y["uid"])]
	for i in kx.size():
		if kx[i] != ky[i]:
			return kx[i] < ky[i]
	return false
