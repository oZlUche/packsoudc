class_name P07EarthAvoid
extends RefCounted
## P07-L1-01 万神院暂避与真实出征（docs/collaboration/推进/发布/P07-L1-01.md，裁定 acceptance#pack-pool）。
##
## 三层分开：
## - 默认：账号没有偏好 = 不暂避，原路发牌。
## - 下次出发：[member MetaState.earth_avoid]（{神 id: [牌 id]}，现在只有大地、最多一张）。万神院大地页改它，保存成功才算数。
## - 本趟：出征确认那一刻按开局奉的神复制一次（[method start]，1Q 的 [P07EarthPoolPlan.Trip]），存在
##   [member RunState.earth_avoid]。本趟继续、读档都不再读偏好；旧局没有这个键 = 原路。
## 每批：[LevelModule] 真要抽普通选牌（发牌或重选）时问 [method exclude]，按 1Q 的逐批判定（[method P07EarthPoolPlan.verdict]：
## 先查真实资格与保护，质变、甄选批、初种、补选、最后一张、保底、短池都不动）。判定为「避开」时把这一张作为仅当次有效的
## 排除项交给原抽法（[method LevelModule._draw] 的 skip，先过滤再按原权重抽一次），不写永久移除列表、不加重抽、不改已发出的批次。
## 离开大地后本趟停用。没有本趟快照、本批没资格或暂停时不排除任何牌，抽法与随机消耗和原来一样。

const GOD := &"earth"

const TEXT := {
	"title": {"zh": "下次暂避", "en": "Avoid next time"},
	"none": {"zh": "不暂避", "en": "None"},
	"default": {"zh": "恢复默认", "en": "Reset"},
	"may_change": {"zh": "本趟尽量避开这张牌，其他选项也可能变化", "en": "Avoid this card when possible. Other choices may change."},
	"next": {"zh": "下次出发尽量避开%s", "en": "Next trip: avoid %s when possible"},
	"next_none": {"zh": "下次出发不暂避", "en": "Next trip: no card avoided"},
	"protected": {"zh": "不能暂避：%s还要先拿到它", "en": "Can't avoid: %s needs it first"},
	"save_failed": {"zh": "没能保存，账号没有改动", "en": "Couldn't save. Nothing was changed."},
	"retry": {"zh": "重试", "en": "Retry"},
	"batch_applied": {"zh": "本趟尽量避开%s，其他选项也可能变化", "en": "Avoiding %s when possible. Other choices may change."},
	"batch_paused": {"zh": "本批暂不避开%s，保留足够选项", "en": "%s kept this time to leave enough choices."},
	"batch_miss": {"zh": "%s本批原本就不可选", "en": "%s can't be drawn in this batch anyway."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 账号偏好（下次出发）
## 读档：只认 {神 id: [牌 id 字符串]}；坏值、旧档缺字段 = 没有偏好
static func prefs_of(raw: Variant) -> Dictionary:
	var out := {}
	if not (raw is Dictionary):
		return out
	for k in raw:
		var v: Variant = raw[k]
		if not (v is Array):
			continue
		var ids: Array = []
		for x in v:
			if x is String or x is StringName:
				ids.append(String(x))
		if not ids.is_empty():
			out[String(k)] = ids
	return out


## 大地的下次暂避（&"" = 默认）
static func draft(meta: MetaState) -> StringName:
	if meta == null:
		return &""
	var ids: Array = meta.earth_avoid.get(String(GOD), [])
	return StringName(String(ids[0])) if not ids.is_empty() else &""


## 点一张：同一张再点 = 取消；另一张可暂避的 = 替换；&"" = 恢复默认。只改内存里的账号，落盘归 [GameFlow]。
## 返回 {reason: "" = 改了 / 没变, changed: bool}；不能暂避的返回 1Q 的原因（N_*），账号不动
static func choose(meta: MetaState, cid: StringName, r: LevelRules) -> Dictionary:
	if meta == null:
		return {"reason": P07EarthPoolPlan.N_BAD, "changed": false}
	var old := draft(meta)
	if cid == &"" or cid == old:
		if old == &"":
			return {"reason": "", "changed": false}
		meta.earth_avoid.erase(String(GOD))
		return {"reason": "", "changed": true}
	var s := P07EarthPoolPlan.sanitize(GOD, [cid], r)
	var ban: Array[StringName] = s["ban"]
	if ban.is_empty():
		var notes: Array = s["notes"]
		return {"reason": String(notes[0]["why"]) if not notes.is_empty() else P07EarthPoolPlan.N_UNKNOWN, "changed": false}
	meta.earth_avoid[String(GOD)] = [String(ban[0])]
	return {"reason": "", "changed": true}


## 万神院大地页那几行：1Q 的准备页口径（普通可选的大地牌；被别的大地牌当前置的受保护）。
## [{id, state (OPTION / PROTECTED), name, text, needed_by: [名字]}]，牌表顺序
static func rows(r: LevelRules, buff_defs: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in P07EarthPoolPlan.prep_rows(r):
		var cid: StringName = row["id"]
		var by: Array[String] = []
		for other in row["needed_by"]:
			by.append(card_name(buff_defs, other))
		out.append({"id": cid, "state": String(row["state"]), "name": card_name(buff_defs, cid), "text": card_text(buff_defs, cid), "needed_by": by})
	return out


## 牌名（加【】，英文不加）
static func card_name(buff_defs: Dictionary, cid: StringName) -> String:
	var def: RunBuffDef = buff_defs.get(cid, null)
	var shown := Names.of(def) if def != null else String(cid)
	return "【%s】" % shown if UiText.lang == "zh" else shown


## 真实普通牌说明（与 [method LevelModule.card_text] 同一来源：神的牌按牌值填，其余照 buff 说明），去掉富文本
static func card_text(buff_defs: Dictionary, cid: StringName) -> String:
	var def: RunBuffDef = buff_defs.get(cid, null)
	if def == null:
		return ""
	var gc := LevelModule.god_card_of(def)
	var text := gc.fill(UiText.t("gcard." + String(cid))) if gc != null else def.summary()
	return Glossary.strip_bbcode(text)
#endregion


#region 本趟（出发时固化一次）
## 出征确认：按开局奉的神复制一次偏好。没有可用的暂避（没偏好、不奉大地、偏好失效）就不写字段，原路
static func start(run: RunState, meta: MetaState) -> void:
	if run == null or meta == null:
		return
	run.earth_avoid = {}
	var lv := LevelModule.of(run)
	if lv == null or meta.earth_avoid.is_empty():
		return
	var tp := P07EarthPoolPlan.Trip.begin(meta.earth_avoid, lv.god(), lv.rules())
	if tp.ban == &"":
		return
	run.earth_avoid = _slim(tp)


## 读档：照 1Q 的 Trip 再核一遍牌表（失效的丢掉，本趟按默认）；缺字段、坏值 = 原路
static func load_state(raw: Variant, r: LevelRules) -> Dictionary:
	if not (raw is Dictionary) or (raw as Dictionary).is_empty():
		return {}
	var tp := P07EarthPoolPlan.Trip.restore(raw, r)
	if tp.ban == &"":
		return {}
	var out := _slim(tp)
	var last: Variant = (raw as Dictionary).get("last", null)
	if last is Dictionary:
		out["last"] = {"at": int(last.get("at", -1)), "state": String(last.get("state", "")), "reason": String(last.get("reason", ""))}
	return out


static func _slim(tp: P07EarthPoolPlan.Trip) -> Dictionary:
	var d := tp.to_dict()
	d.erase("batches")     # 本趟只留快照，不记每批流水
	return d


static func trip_of(run: RunState) -> P07EarthPoolPlan.Trip:
	if run == null or run.earth_avoid.is_empty():
		return null
	var lv := LevelModule.of(run)
	var tp := P07EarthPoolPlan.Trip.restore(run.earth_avoid, lv.rules() if lv != null else LevelRules.load_rules())
	return tp if tp.ban != &"" else null


## 本趟暂避的那张（&"" = 没有）
static func ban_of(run: RunState) -> StringName:
	var tp := trip_of(run)
	return tp.ban if tp != null else &""
#endregion


#region 每批（LevelModule 真抽之前问）
## 这一次发牌（[param for_reroll] 假）或重选（真）要交给原抽法的一次性排除项。没有本趟快照返回空，不读任何东西。
## 记下这一次的判定（[code]last[/code]：抽之前的抽取计数、状态、原因），选牌说明按它写
static func exclude(lv: LevelModule, for_reroll: bool) -> Array[String]:
	var none: Array[String] = []
	var run := lv.run_state() if lv != null else null
	if run == null or run.earth_avoid.is_empty():
		return none
	var tp := trip_of(run)
	if tp == null:
		return none
	if not tp.left and lv.god() != tp.god:
		run.earth_avoid["left"] = true     # 离开大地：本趟停用，不恢复、不带给新神
		tp.left = true
	var v := P07EarthPoolPlan.verdict(tp, lv, for_reroll)
	run.earth_avoid["last"] = {"at": lv.draws, "state": String(v["state"]), "reason": String(v["reason"])}
	if String(v["state"]) == P07EarthPoolPlan.V_APPLIED:
		var out: Array[String] = [String(tp.ban)]
		return out
	return none


## 正摆着的这一批是不是按暂避判过的那一次抽出来的；是就给选牌说明一行（避开 / 本批暂不避开 / 本批原本就不可选），否则空串
static func note(lv: LevelModule) -> String:
	var run := lv.run_state() if lv != null else null
	if run == null or run.earth_avoid.is_empty() or lv.offer_ids.is_empty():
		return ""
	var last: Dictionary = run.earth_avoid.get("last", {})
	if last.is_empty() or int(last.get("at", -1)) != lv.draws - 1:
		return ""
	var shown := card_name(run.buff_defs, ban_of(run))
	match String(last.get("state", "")):
		P07EarthPoolPlan.V_APPLIED:
			return tx("batch_applied") % shown
		P07EarthPoolPlan.V_PAUSED:
			return tx("batch_paused") % shown
		P07EarthPoolPlan.V_MISS:
			return tx("batch_miss") % shown
	return ""
#endregion
