## MOD-28：眼力选件与首件预告的门控（纯函数，只读 L2-15 的 [P07TheftPool] 与 [P07TheftPoolHand]，不复制抽取与成功率）。
##
## 预告：暗记键关时与「没有暗记」同样不给档位，也不透露名称、数量或池空；开着照原服务（无暗记、已开手、隐藏、空池同一句）。
## 预告只算不写：不推手序、不耗次数、不碰随机流。
## 一手：[method ticket] 记下遭遇、手序、状态版本和当时的有效眼力（持眼力且键开）；[method submit] 先重读资格，
## 版本或有效眼力变了就过期（不能按旧的二选一收费），同一请求号原样重发回原结果（不看键）。
## 选物：按原敌人、遭遇、手序在已确认的候选里选一次（按批次与实例号）；旧手、换敌、跨遭遇、伪造候选都拒。
class_name Mod28TheftRules
extends RefCounted

const K := preload("res://core/run/mod_28/mod28_theft_keys.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const HD := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const WHY_MARK_OFF := "mod28:mark_off"
const WHY_STALE := "mod28:stale"
const WHY_ENEMY := "mod28:enemy"
const WHY_FORGED := "mod28:forged"


#region 预告
## 暗记首件占格预告：{tier, why}；键关 = 不给，同时看不出有没有货
static func mark_look(res: Dictionary, s: Dictionary, marks: int, hidden: bool = false) -> Dictionary:
	if not K.on(res, K.MARK_KEY):
		return {"tier": "", "why": WHY_MARK_OFF}
	return P.mark_preview(s, marks, hidden)
#endregion


#region 一手
## 这一手实际用不用眼力：持眼力且键开（键不补牌）
static func eye_now(res: Dictionary, has_eye: bool) -> bool:
	return has_eye and K.on(res, K.EYE_KEY)


## 一张确认单：{req, enc, hand, ver, eye}
static func ticket(res: Dictionary, s: Dictionary, req: String, enc: int, has_eye: bool) -> Dictionary:
	return {"req": req, "enc": enc, "hand": HD.next_hand(s), "ver": int(s["ver"]), "eye": eye_now(res, has_eye)}


## 提交。[param ctx]：`left` 共享余量、`has_eye` 持眼力、`case` 踩点、`insight` 洞察。返回原服务同形的 {ok, why, state, res}
static func submit(res: Dictionary, s0: Dictionary, t: Dictionary, ctx: Dictionary) -> Dictionary:
	var req := String(t.get("req", ""))
	var q := {"req": req, "enc": int(t.get("enc", -1)), "hand": int(t.get("hand", -1)), "left": int(ctx.get("left", 0)),
		"eye": bool(t.get("eye", false)), "case": int(ctx.get("case", 0)), "insight": bool(ctx.get("insight", false))}
	for h in s0["offers"]:
		if String((s0["offers"][h] as Dictionary)["req"]) == req:
			return HD.request(s0, q)     # 原封重发：原服务按首次快照回原结果，换遭遇或手序它会判过期
	if int(t.get("ver", -1)) != int(s0["ver"]) or bool(t.get("eye", false)) != eye_now(res, bool(ctx.get("has_eye", false))):
		return P._no(s0, WHY_STALE, {"pay": 0})
	return HD.request(s0, q)
#endregion


#region 选物
## 在第 [param hand] 手的候选里选 [param batch] + [param uid]。[param ctx]：`enemy`、`enc` 当前敌人与遭遇
static func pick(s0: Dictionary, ctx: Dictionary, hand: int, batch: String, uid: int) -> Dictionary:
	if String(ctx.get("enemy", "")) != String(s0["enemy"]):
		return P._no(s0, WHY_ENEMY)
	var rec := HD.hand_rec(s0, hand)
	if not rec.is_empty() and int(rec["enc"]) != int(ctx.get("enc", -1)):
		return P._no(s0, WHY_STALE)
	if batch != String(s0["batch"]):
		return P._no(s0, WHY_FORGED)
	return HD.pick(s0, hand, P.key_of(batch, uid))
#endregion


## 可比事实：{hand, ver, pool, taken, dropped, offers（手 → [req, enc, eye, offer, state, pick]）, known_empty}
static func facts(s: Dictionary) -> Dictionary:
	var offers := {}
	for h in s["offers"]:
		var r: Dictionary = s["offers"][h]
		offers[int(h)] = [String(r["req"]), int(r["enc"]), bool(r["eye"]), (r["offer"] as Array).duplicate(), String(r["state"]),
			String(r.get("pick", ""))]
	var taken: Array = []
	for t in s["taken"]:
		taken.append(String((t as Dictionary)["key"]))
	return {"hand": int(s["hand"]), "ver": int(s["ver"]), "pool": (s["pool"] as Array).duplicate(), "taken": taken,
		"dropped": (s["dropped"] as Array).duplicate(), "offers": offers, "known_empty": P.known_empty(s)}
