## MOD-22：在真实演练服务 [P07AppraiserCheckPractice] 前面按两个键拦新操作（适配层，只读原服务、不复制规则）。
##
## 先后：待选限制优先（已揭晓待选时，预查、鉴定一律回原服务的 pending，不能拿预查开着绕开）→ 本键关 → 原服务自己的判定。
## 关预查：新的 check / check_look 拒绝，不扣次数、不写记录；已有预查记录随原实例保留（同名替换不继承，原服务按实例记）；
## 换装、加工、布局、换章、开打照常。关鉴定：新的 appraise / appraise_look / 08S3 另看一件拒绝，不抽、不占次数；
## 已揭晓的待选仍可按原件、原槽、原顺序保留或采用一次（appraise_take），不能重抽、退款或改同名另一件。
## 请求：[method request] 拿一张带当时动作数的请求单，[method submit] 时动作数变了（中间走过别的步、读回后重发旧单）就拒绝。
class_name Mod22AppraiserGate
extends RefCounted

const K := preload("res://core/run/mod_22/mod22_appraiser_keys.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")

const WHY_CHECK_OFF := "mod22:check_off"
const WHY_APPRAISE_OFF := "mod22:appraise_off"
const WHY_STALE := "mod22:stale"
const WHY_KIND := "mod22:kind"

const KINDS: Array[String] = ["check", "appraise", "appraise_take", "appraise_other", "appraise_end"]


static func _pending(p: P07AppraiserCheckPractice) -> bool:
	return A.state(p.record) == A.ST_SHOWN


#region 预查
static func check_look(p: P07AppraiserCheckPractice, res: Dictionary, uid: int, slots: Array, s4: Dictionary = {}) -> Dictionary:
	var look := p.check_look(uid, slots, s4)
	if not _pending(p) and not K.on(res, K.CHECK_KEY):
		look = look.duplicate(true)
		look["why"] = WHY_CHECK_OFF
		look["cost"] = 0
	return look


static func check(p: P07AppraiserCheckPractice, res: Dictionary, uid: int, slots: Array, s4: Dictionary = {}) -> String:
	if _pending(p):
		return A.X_PENDING
	if not K.on(res, K.CHECK_KEY):
		return WHY_CHECK_OFF
	return p.check(uid, slots, s4)
#endregion


#region 鉴定
static func appraise_look(p: P07AppraiserCheckPractice, res: Dictionary, uid: int, slot: int, opts: Dictionary = {}) -> Dictionary:
	var look := p.appraise_look(uid, slot, opts)
	if not _pending(p) and not K.on(res, K.APPRAISE_KEY):
		look = look.duplicate(true)
		look["why"] = WHY_APPRAISE_OFF
		look["n"] = 0
	return look


static func appraise(p: P07AppraiserCheckPractice, res: Dictionary, uid: int, slot: int, opts: Dictionary = {}) -> String:
	if _pending(p):
		return A.X_PENDING
	if not K.on(res, K.APPRAISE_KEY):
		return WHY_APPRAISE_OFF
	return p.appraise(uid, slot, opts)


## 保留（-1）或采用第 [param k] 条：已揭晓的待选不管开关都照原规则收尾一次
static func appraise_take(p: P07AppraiserCheckPractice, _res: Dictionary, k: int) -> String:
	return p.appraise_take(k)


## 08S3 另看一件：是一次新的抽取，关鉴定时拒绝
static func appraise_other(p: P07AppraiserCheckPractice, res: Dictionary, uid: int, slot: int) -> String:
	if not K.on(res, K.APPRAISE_KEY) and A.state(p.record) == A.ST_REFUSED:
		return WHY_APPRAISE_OFF
	return p.appraise_other(uid, slot)


static func appraise_end(p: P07AppraiserCheckPractice, _res: Dictionary) -> String:
	return p.appraise_end()
#endregion


#region 请求单
## 一张请求单：{kind, args, at（当时的动作数）, ch}
static func request(p: P07AppraiserCheckPractice, kind: String, args: Array = []) -> Dictionary:
	return {"kind": kind, "args": args.duplicate(true), "at": p.acts.size(), "ch": p.chapter()}


static func submit(p: P07AppraiserCheckPractice, res: Dictionary, req: Dictionary) -> String:
	if not KINDS.has(String(req.get("kind", ""))):
		return WHY_KIND
	if int(req.get("at", -1)) != p.acts.size() or int(req.get("ch", 0)) != p.chapter():
		return WHY_STALE
	var a: Array = req["args"]
	match String(req["kind"]):
		"check":
			return check(p, res, int(a[0]), a[1], a[2] if a.size() > 2 else {})
		"appraise":
			return appraise(p, res, int(a[0]), int(a[1]), a[2] if a.size() > 2 else {})
		"appraise_take":
			return appraise_take(p, res, int(a[0]))
		"appraise_other":
			return appraise_other(p, res, int(a[0]), int(a[1]))
	return appraise_end(p, res)
#endregion


## 次数与历史的可比样子：{left, checks, appraise, acts, pieces（uid → rolls / proc / hist）}
static func facts(p: P07AppraiserCheckPractice) -> Dictionary:
	var ps := {}
	for piece in p.pieces:
		ps[int(piece["uid"])] = {"rolls": (piece["rolls"] as Array).duplicate(true), "proc": int(piece.get("proc", 0)),
			"hist": (piece.get("hist", []) as Array).duplicate(true), "on": bool(piece["on"])}
	return {"left": p.left(), "checks": (p.record["checks"] as Array).duplicate(true), "appraise": (p.record["appraise"] as Dictionary).duplicate(true),
		"acts": p.acts.size(), "pieces": ps}
