## MOD-133：背包口粮的资格预览、一次食用与已生效条目读取（候选，不改宿主）。
##
## 原 [FoodModule]：棋盘上能吃的（eat_steps > 0 的口粮、酒水，或生吃的水果）【吃】一次就拿走，挂一份饱食；
## 时长 = 基数 ± SPREAD，种子 = 本局种子 + 第几次吃（[member FoodModule.eaten_total]）；在对口的包里吃，数值 × 包的倍率；
## 每走一步各份少一步，到 0 没了（[method FoodModule.tick]）；开战时 [method FoodModule.compile_into] 把生效的份加进基线。
## 这里在外面分开三样：
## - 只读预览 [method look]：资格（进食没装 / 停着 / 局已结束 / 不能吃 / 不在棋盘）、种类（水果 / 口粮）、所在包与倍率、
##   预计步数（照原种子算「下一次」，不推进 eaten_total）、预计属性 / 轴层 / 回血、吃后负重；附凭据。
## - 一次食用 [method eat]：按真实背包实例复核凭据（实例、定义、位置、所在包与倍率、食用序号、进食状态），变了 = stale
##   交回新预览；通过才调原 eat 一次，核：这件离开棋盘、序号 +1、多一份、步数与倍率 = 预览、负重 = 预览。
## - 已生效条目 [method active]：逐份读剩余步数、给的属性、轴层、回血，及按原 compile_into 编出的基线与轴（只读，不 tick）。
## 不调用营地开饭（[MealModule]）；营地餐食单停不影响这里，进食关了一件不吃。
class_name Mod133Ration
extends RefCounted

const WHY_NO_FOOD := "no_food"
const WHY_PAUSED := "paused"
const WHY_OVER := "over"
const WHY_NOT_EDIBLE := "not_edible"
const WHY_NOT_ON_BOARD := "not_on_board"
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"


## 进食能不能用：空串 = 能
static func status(run: RunState) -> String:
	if run == null:
		return WHY_NO_FOOD
	if run.module_paused(FoodModule.ID) and run.modules.get(FoodModule.ID) is FoodModule:
		return WHY_PAUSED
	var food := FoodModule.of(run)
	if food == null:
		return WHY_NO_FOOD
	if food.paused:
		return WHY_PAUSED
	if run.is_over():
		return WHY_OVER
	return ""


## 只读预览这一件
static func look(run: RunState, uid: int) -> Dictionary:
	var out := {"uid": uid, "why": status(run)}
	var inst := run.board.get_item(uid) if run != null and run.board != null else null
	var food: FoodModule = run.modules.get(FoodModule.ID) as FoodModule if run != null else null     # 停着也照读（只读）
	if inst == null:
		if out["why"] == "":
			out["why"] = WHY_NOT_ON_BOARD
		out["ticket"] = _ticket(run, out)
		return out
	var def := inst.def
	out["def"] = String(def.id)
	out["origin"] = [inst.origin.x, inst.origin.y]
	out["rot"] = inst.rotation
	out["edible"] = FoodModule.is_edible(def)
	out["fruit"] = FoodModule.is_fruit(def)
	if out["why"] == "" and not bool(out["edible"]):
		out["why"] = WHY_NOT_EDIBLE
	var bag_uid := run.board.bag_of(uid)
	var bag := BattleCompiler.bag_fx_of(run.board, uid)
	out["bag"] = bag_uid if bag_uid != GridInventory.EMPTY_UID else -1
	out["bag_def"] = String(bag.id) if bag != null else ""
	out["mult"] = bag.bag_amount_mult if bag != null else 1.0
	var seq := (food.eaten_total if food != null else 0) + 1
	out["seq"] = seq
	if bool(out["edible"]):
		out["steps"] = FoodModule.roll_steps(def, hash("%d:food:%d" % [run.run_seed, seq]))
		if food != null:
			var entry := {"id": String(def.id), "left": out["steps"], "steps": out["steps"], "mult": out["mult"], "fruit": out["fruit"]}
			out["stats"] = _keys_str(food.stats_of(entry))
			out["axes"] = _keys_str(food.axes_of(entry))
			var rg := food.fruit_regen_of(entry)
			out["regen"] = [rg.x, rg.y]
	out["weight"] = run.carry_weight()
	var copy := GridInventory.from_dict(run.board.to_dict(), run.items)
	copy.remove(uid)
	out["weight_after"] = ItemWeight.total_scaled(copy, run.buff_context().weight_pct) + EarthHeavenPerk.extra_weight(run)
	out["ticket"] = _ticket(run, out)
	return out


## 一次食用（凭据复核后调原 eat 一次）
static func eat(run: RunState, ticket: Dictionary) -> Dictionary:
	if run == null or not (ticket.get("uid", null) is int) or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var now := look(run, int(ticket["uid"]))
	if String((now["ticket"] as Dictionary)["stamp"]) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "look": now}
	if String(now["why"]) != "":
		return {"ok": false, "why": String(now["why"]), "look": now}
	var food := FoodModule.of(run)
	var inst := run.board.get_item(int(ticket["uid"]))
	var n0 := food.entries.size()
	var got := food.eat(inst)
	var bad: Array = []
	if got.is_empty():
		bad.append("refused")
	if run.board.get_item(inst.uid) != null:
		bad.append("still on board")
	if food.eaten_total != int(now["seq"]):
		bad.append("seq")
	if food.entries.size() != n0 + 1:
		bad.append("entries")
	var entry: Dictionary = food.entries[food.entries.size() - 1] if food.entries.size() > n0 else {}
	if int(entry.get("steps", -1)) != int(now["steps"]):
		bad.append("steps")
	if not is_equal_approx(float(entry.get("mult", -1.0)), float(now["mult"])):
		bad.append("mult")
	if run.carry_weight() != int(now["weight_after"]):
		bad.append("weight")
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "uid": inst.uid, "def": String(inst.def.id),
		"seq": food.eaten_total, "steps": int(entry.get("steps", 0)), "mult": float(entry.get("mult", 1.0)),
		"fruit": bool(entry.get("fruit", false)), "weight": [int(now["weight"]), run.carry_weight()]}
	if not bad.is_empty():
		res["check"] = bad
	return res


## 已生效的每一份（只读，不走时）：剩几步、给几步、倍率、属性、轴层、回血；外加原 compile_into 编出的基线加值与轴
static func active(run: RunState) -> Dictionary:
	var food: FoodModule = run.modules.get(FoodModule.ID) as FoodModule if run != null else null
	var out := {"why": status(run), "entries": [], "eaten": food.eaten_total if food != null else 0}
	if food == null:
		out["compiled"] = {"mods": {}, "axes": {}}
		return out
	for e in food.entries:
		var rg := food.fruit_regen_of(e)
		(out["entries"] as Array).append({"id": String(e["id"]), "left": int(e["left"]), "steps": int(e["steps"]), "mult": float(e["mult"]),
			"fruit": bool(e["fruit"]), "stats": _keys_str(food.stats_of(e)), "axes": _keys_str(food.axes_of(e)), "regen": [rg.x, rg.y]})
	var ci := CompileInput.new()
	food.compile_into(ci)
	var mods := {}
	for m in ci.baseline_mods:
		var sm := m as StatModifier
		mods[String(sm.stat)] = float(mods.get(String(sm.stat), 0.0)) + sm.amount
	out["compiled"] = {"mods": mods, "axes": _keys_str(ci.axes)}
	return out


static func _keys_str(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d:
		o[String(k)] = d[k]
	return o


## 凭据：实例、定义、位置、所在包与倍率、下一次序号、进食状态、本局种子
static func _ticket(run: RunState, lk: Dictionary) -> Dictionary:
	var key := [lk.get("uid", -1), lk.get("def", ""), lk.get("origin", []), lk.get("rot", 0), lk.get("bag", -1), lk.get("bag_def", ""),
		str(lk.get("mult", 1.0)), lk.get("seq", 0), lk.get("why", ""), run.run_seed if run != null else 0]
	return {"uid": int(lk.get("uid", -1)), "stamp": str(hash(JSON.stringify(key)))}
