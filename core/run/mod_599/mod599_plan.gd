## MOD-599 连走的侵蚀预告逐段拆开（只读）：同一起点按前缀 1..n 各问一次 ActionPreview.of，差出每一步的行动、倒计时、体力、道具侵蚀；
## 再按「体力扣到 0 = 战败、之后不再走」推出该停在第几步，与整条路的一次预告比：多报了几步的行动 / 倒计时、
## 战败之后的路段有没有把「一定侵蚀道具」报进来。预告不推进随机流、不动存档（调用方核）。
class_name Mod599Plan
extends RefCounted

const P := preload("res://core/run/action_preview.gd")


## 逐段：{rows: [{k, to, actions, countdown, vit, vit_maybe, item_layer, cum_*}], full, defeat_at（-1 = 走得完）, vit_now}
static func rows(run: RunState, path: Array[int]) -> Dictionary:
	var out: Array = []
	var prev := {P.ACTIONS: 0, P.COUNTDOWN: 0, P.VITALITY: 0, P.VITALITY_MAYBE: 0, P.ITEM_LAYER: 0}
	var vit_now := run.vitality.current if run.vitality != null else 0
	var defeat_at := -1
	for k in range(1, path.size() + 1):
		var pre := ActionPreview.of(run, path.slice(0, k) as Array[int])
		if pre.is_empty():
			break
		var row := {"k": k, "to": path[k - 1],
			"actions": int(pre[P.ACTIONS]) - int(prev[P.ACTIONS]),
			"countdown": maxi(-1, int(pre[P.COUNTDOWN]) - int(prev[P.COUNTDOWN])) if int(pre[P.COUNTDOWN]) >= 0 else -1,
			"vit": int(pre[P.VITALITY]) - int(prev[P.VITALITY]), "vit_maybe": int(pre[P.VITALITY_MAYBE]) - int(prev[P.VITALITY_MAYBE]),
			"item_layer": int(pre[P.ITEM_LAYER]), "cum_actions": int(pre[P.ACTIONS]), "cum_countdown": int(pre[P.COUNTDOWN]), "cum_vit": int(pre[P.VITALITY]),
			"left_vit": vit_now - int(pre[P.VITALITY])}
		# 前缀的道具侵蚀是 max：这一步把档抬高了才看得出是它带来的
		row["layer_raised"] = int(pre[P.ITEM_LAYER]) > int(prev.get(P.ITEM_LAYER, 0))
		out.append(row)
		if defeat_at < 0 and vit_now - int(pre[P.VITALITY]) <= 0 and int(pre[P.VITALITY]) > 0:
			defeat_at = k
		prev = pre
	var full := ActionPreview.of(run, path)
	return {"rows": out, "full": full, "defeat_at": defeat_at, "vit_now": vit_now, "text": ActionPreview.lines(full)}


## 整条路预告 vs「该停在第 defeat_at 步」：多报的步数、行动、倒计时；战败之后的路段把道具侵蚀抬到「一定」没有
static func judge(plan: Dictionary) -> Dictionary:
	var rows_: Array = plan["rows"]
	var full: Dictionary = plan["full"]
	var at := int(plan["defeat_at"])
	if full.is_empty() or rows_.is_empty():
		return {}
	var n := rows_.size()
	var upto: Dictionary = rows_[at - 1] if at > 0 else rows_[n - 1]
	var extra_steps := n - at if at > 0 else 0
	var layer_upto := int(upto["item_layer"])
	return {"stop": at if at > 0 else n, "extra_steps": extra_steps,
		"extra_actions": int(full[P.ACTIONS]) - int(upto["cum_actions"]),
		"extra_countdown": (int(full[P.COUNTDOWN]) - int(upto["cum_countdown"])) if int(full[P.COUNTDOWN]) >= 0 else -1,
		"vit_full": int(full[P.VITALITY]), "vit_upto": int(upto["cum_vit"]),
		"layer_full": int(full[P.ITEM_LAYER]), "layer_upto": layer_upto,
		"layer_overstated": int(full[P.ITEM_LAYER]) > layer_upto}
