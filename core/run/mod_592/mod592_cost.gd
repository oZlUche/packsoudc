## MOD-592：营地物件、事件选项按钮在确认前写的扣时，与实际执行后的行动账、倒计时差逐项对照。只读查询，不改单词表或选项。
## 基础行动耗时 = 选项里各「原地耗时」(PassTime) 的 actions 之和（宿主 ctx.wait_actions 累加）；
## 倒计时差 = CountdownModule.spent_at(起点 + 行动) − spent_at(起点)（进阶七起按累计行动 ×1.1 向下取整，同一选项在不同起点可多扣 0 或 1）。
## 可见文字里的数取「倒计时 −N」：占位符 {pass_time_actions} 只取第一个 PassTime（TextParams「同类型取第一个」）。
## 选项后面还会接别的事件、开搜索、开战的，只写「之后另算」，不写成确定扣时。
class_name Mod592Cost
extends RefCounted

const WORD := "倒计时"
## 之后另算的后果类（这一下之外还可能再耗时 / 被打断）
const FOLLOW := {"NextEvent": "接下一个事件", "NextEventRandom": "随机接下一个事件", "OpenSearch": "开搜索", "StartBattle": "开战",
	"HunterFight": "和猎手打", "OpenShop": "开店", "OpenAltar": "开神坛", "OpenForge": "开铸炉", "OpenSafe": "开保险箱", "Teleport": "传送"}


## 选项的原始耗时构成：{base, first, count, follow[]}
static func parts(opt: EventOption) -> Dictionary:
	var base := 0
	var first := -1
	var count := 0
	var follow: Array[String] = []
	if opt != null:
		for o in opt.outcomes:
			if o is PassTime:
				var a := maxi(0, (o as PassTime).actions)
				base += a
				count += 1
				if first < 0:
					first = a
			else:
				var cls := _cls(o)
				if FOLLOW.has(cls) and not follow.has(String(FOLLOW[cls])):
					follow.append(String(FOLLOW[cls]))
	return {"base": base, "first": maxi(0, first), "count": count, "follow": follow}


static func _cls(o: Object) -> String:
	var s: Script = o.get_script() if o != null else null
	return String(s.get_global_name()) if s != null else ""


## 可见文字里「倒计时 −N」的各个 N（没有 = 空）。BBCode 与全角负号都认
static func visible_numbers(text: String) -> Array[int]:
	var out: Array[int] = []
	var plain := text
	var re := RegEx.create_from_string("\\[[^\\]]*\\]")
	plain = re.sub(plain, "", true)
	var num := RegEx.create_from_string(WORD + "\\s*[−\\-]\\s*(\\d+)")
	for m in num.search_all(plain):
		out.append(int(m.get_string(1)))
	return out


## 同一起点要是现在原地耗 [param n] 个行动点：{actions, countdown（无倒计时 -1）, extra（多扣几步）, preview（ActionPreview.waiting）}
static func expect(run: RunState, n: int) -> Dictionary:
	var out := {"actions": n, "countdown": -1, "extra": 0, "preview": {}}
	if run == null or run.travel == null or run.travel.clock == null:
		return out
	var total := run.travel.clock.total
	var cd := CountdownModule.of(run)
	if cd != null and cd.has_countdown():
		out["countdown"] = cd.spent_at(total + n) - cd.spent_at(total)
		out["extra"] = int(out["countdown"]) - n
	out["preview"] = ActionPreview.waiting(run, n) if n > 0 else {}
	return out


## 从起点 [param total] 起，下一个让「耗 [param n]」多扣一步的起点还差几个行动点（没有多扣 = -1）
static func next_boundary(run: RunState, n: int) -> int:
	var cd := CountdownModule.of(run)
	if run == null or cd == null or not cd.has_countdown() or n <= 0:
		return -1
	var total := run.travel.clock.total
	for k in 100:
		if cd.spent_at(total + k + n) - cd.spent_at(total + k) > n:
			return k
	return -1


## 一个选项的确认前一行：原始效果 / 可见文字 / 能不能选 / 同一起点的期望
static func row(run: RunState, def: EventDef, i: int, visible: String, ok: bool, why: String) -> Dictionary:
	var opt := def.options[i] as EventOption if def != null and i >= 0 and i < def.options.size() else null
	var p := parts(opt)
	var nums := visible_numbers(visible)
	var e := expect(run, int(p["base"]))
	var shown := -1 if nums.is_empty() else nums[0]
	return {"i": i, "visible": visible, "ok": ok, "why": why, "base": p["base"], "first": p["first"], "count": p["count"], "follow": p["follow"],
		"shown": shown, "shown_all": nums, "text_says_base": shown == int(p["base"]) or (nums.is_empty() and int(p["base"]) == 0),
		"expect": e, "conditional": not (p["follow"] as Array).is_empty()}


## 执行前后的账：{actions, countdown, vit, money, bands, resolved}
static func diff(before: Dictionary, after: Dictionary) -> Dictionary:
	var out := {}
	for k in ["clock", "vit", "money", "bands", "resolved", "rest_used"]:
		out[k] = int(after.get(k, 0)) - int(before.get(k, 0))
	out["countdown"] = int(after["spent"]) - int(before["spent"]) if int(before.get("spent", -1)) >= 0 else -1
	return out


## 实际与确认前比：{actions_ok, countdown_ok, preview_ok, text_ok}。[param took] 假（灰的点了没接）= 什么都不该动
static func judge(r: Dictionary, d: Dictionary, took: bool = true) -> Dictionary:
	if not took:
		var still := int(d["clock"]) == 0 and int(d["countdown"]) <= 0 and int(d["resolved"]) == 0 and int(d["rest_used"]) == 0 and int(d["vit"]) == 0 and int(d["money"]) == 0
		return {"refused": true, "actions_ok": still, "countdown_ok": still, "preview_ok": still, "text_ok": still}
	var e: Dictionary = r["expect"]
	var pv: Dictionary = e["preview"]
	var pv_cd := int(pv.get(ActionPreview.COUNTDOWN, -1)) if not pv.is_empty() else (0 if int(e["countdown"]) >= 0 else -1)
	var pv_act := int(pv.get(ActionPreview.ACTIONS, 0)) if not pv.is_empty() else 0
	return {"refused": false, "actions_ok": int(d["clock"]) == int(r["base"]), "countdown_ok": int(d["countdown"]) == int(e["countdown"]),
		"preview_ok": pv_act == int(d["clock"]) and pv_cd == int(d["countdown"]),
		"text_ok": int(r["shown"]) == int(d["countdown"]) or (int(r["shown"]) < 0 and int(d["countdown"]) <= 0)}


## 全部事件定义里带原地耗时的选项（先列原始效果与可见文字的原样，不渲染局内数）
static func catalog(defs: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var ids: Array = defs.keys()
	ids.sort()
	for id in ids:
		var def := defs[id] as EventDef
		if def == null:
			continue
		for i in def.options.size():
			var opt := def.options[i] as EventOption
			var p := parts(opt)
			if int(p["count"]) == 0:
				continue
			out.append({"event": String(id), "i": i, "label": opt.label_for(), "base": p["base"], "first": p["first"], "count": p["count"],
				"follow": p["follow"], "requires": opt.requires.size(), "scene": String(def.scene)})
	return out
