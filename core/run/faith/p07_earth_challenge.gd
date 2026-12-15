## P07-1O: the optional question in the two-shield free trial: "can shield B get a little more
## protection, and where does it come from?" A pure read of results that already exist: the 1A preview
## ([P07EarthShare] through [method P07EarthDemo.share]) for shield A with the original rule and with the
## trial on the SAME layout, and the block numbers [method P07EarthDemo.blocks] shows. Zones, neighbours
## and amounts are never recomputed here; nothing is moved, compiled for battle, saved or drawn.
##
## Met only when all hold on the committed layout (never a hover candidate):
## - the trial rule is on;
## - by item identity, A's guard goes to B (the receiver the rule itself picked), and A really gives
##   up a positive amount of its own block;
## - B gains exactly that amount, B's own block is the same under both rules, and the two shields'
##   totals move by -loss / +gain.
##
## Call: P07EarthChallenge.evaluate(board, a_uid, b_uid, rule_on) ->
##   {state, met, reason (1A, trial off), a, b, target, loss, gain,
##    a_extra: [original, trial], b_extra: [original, trial], b_body: [original, trial], b_total: [original, trial]}
class_name P07EarthChallenge
extends RefCounted

#region states
const MET := "met"                # all of the above
const RULE_OFF := "rule_off"      # this layout would move A's guard to B, but the original rule is on
const OFF_BOARD := "off_board"    # A or B is not on the board (set aside)
const NOT_YET := "not_yet"        # A passes nothing on with this layout ([member reason] says why)
const OTHER := "other"            # anything else (another receiver, numbers that do not add up): claim nothing
#endregion


static func evaluate(board: GridInventory, a: int, b: int, rule_on: bool) -> Dictionary:
	var out := {"state": OTHER, "met": false, "reason": "", "a": a, "b": b, "target": GridInventory.EMPTY_UID,
		"loss": 0, "gain": 0, "a_extra": [0, 0], "b_extra": [0, 0], "b_body": [0, 0], "b_total": [0, 0]}
	var none := GridInventory.EMPTY_UID
	if board == null or a == none or b == none or a == b:
		return out
	if not board.has_item(a) or not board.has_item(b):
		out["state"] = OFF_BOARD
		return out
	var off := P07EarthDemo.share(board, a, false)
	out["reason"] = String(off["reason"])
	if String(off["reason"]) != P07EarthShare.REASON_DISABLED:
		out["state"] = NOT_YET
		return out
	var on := P07EarthDemo.share(board, a, true)
	var target := int(off["target_uid"])
	out["target"] = target
	if target != b or String(on["reason"]) != P07EarthShare.REASON_SHARED or int(on["target_uid"]) != b:
		return out
	var before: Dictionary = on["before"]
	var after: Dictionary = on["after"]
	var loss := int(before.get(a, 0)) - int(after.get(a, 0))
	var gain := int(after.get(b, 0)) - int(before.get(b, 0))
	out["loss"] = loss
	out["gain"] = gain
	var orig := P07EarthDemo.blocks(board, a, false)
	var tri := P07EarthDemo.blocks(board, a, true)
	if not orig.has(a) or not orig.has(b) or not tri.has(a) or not tri.has(b):
		return out
	out["a_extra"] = [int(orig[a]["extra"]), int(tri[a]["extra"])]
	out["b_extra"] = [int(orig[b]["extra"]), int(tri[b]["extra"])]
	out["b_body"] = [int(orig[b]["body"]), int(tri[b]["body"])]
	out["b_total"] = [int(orig[b]["total"]), int(tri[b]["total"])]
	var adds_up := loss > 0 and gain == loss and int(orig[b]["body"]) == int(tri[b]["body"]) \
		and int(tri[b]["total"]) - int(orig[b]["total"]) == gain and int(orig[a]["total"]) - int(tri[a]["total"]) == loss
	if not adds_up:
		return out
	out["state"] = MET if rule_on else RULE_OFF
	out["met"] = rule_on
	return out
