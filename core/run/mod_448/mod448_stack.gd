## MOD-448：同步受伤前派发的嵌套隔离。
## 独立模型：根包从第 1 层起，每层派发前若同步层数已到上限 → 该包不派发、记一次溢出、之后不再往下；
## 实际：从根包同步派发，读探针账本、复原记录、回放日志的溢出标记、结算后同步栈与普通队列。
class_name Mod448Stack
extends RefCounted

const K := preload("res://core/run/mod_448/mod448_keys.gd")


## 当前同步层数（宿主伤害栈长度，只读）
static func depth(b: BattleContext) -> int:
	return b._damage_stack.size()


## 模型：根标签 [param root]，计划嵌 [param levels] 层，上限 [param limit]（取宿主常量）。
## 返回 {ran: [[tag, depth]], blocked: tag 或 ""}
static func model(root: String, levels: int, limit: int = BattleContext.MAX_DAMAGE_DEPTH) -> Dictionary:
	var ran: Array = []
	var tag := root
	for lv in range(1, levels + 1):
		if lv > limit:
			return {"ran": ran, "blocked": tag}
		ran.append([tag, lv])
		tag += ".1"
	return {"ran": ran, "blocked": ""}


static func overflows(b: BattleContext) -> Array:
	var out: Array = []
	for e in b.log:
		var be := e as BattleEvent
		if be.name == BattleEvent.DISPATCH_OVERFLOW and String(be.payload.get("where", "")) == "before_damage":
			out.append(int(be.payload["limit"]))
	return out


## 同步派发一个根包，再排空普通队列。返回分列的结果
static func round_of(b: BattleContext, book: Array, root: String, victim: int, raw: int) -> Dictionary:
	var start := book.size()
	var of_before := overflows(b).size()
	var p := DamagePacket.create(DamageTypes.PHYSICAL, raw, b.sides[victim])
	p.origin = root
	b.dispatch_before_damage(p)
	var rows := book.slice(start)
	var ran: Array = []
	var back: Array = []
	for r in rows:
		if r["at"] == "probe":
			ran.append([r["tag"], r["depth"]])
		elif r["at"] == "back":
			back.append(r)
	var queued := b.pending()
	var after_sync := depth(b)
	var mark := book.size()
	b.drain()
	var notes: Array = book.slice(mark).map(func(r: Dictionary) -> Array: return [r["tag"], r["depth"]])
	return {"ran": ran, "back": back, "rows": rows, "notes": notes, "packet": p, "overflow": overflows(b).slice(of_before),
		"stack_after": after_sync, "queued": queued, "queue_after": b.pending()}


## 对照：已派发的层（标签 + 层数）、被拦的包（不出现在账本里）、每一层回来都复原、外层改动没被内层带走
static func compare(m: Dictionary, got: Dictionary) -> Dictionary:
	var leak: Array = []
	var restore_bad: Array = []
	for r in got["back"]:
		if not bool(r["restored"]):
			restore_bad.append(r["tag"])
		var lv := String(r["tag"]).count(".") + 1
		if int(r["flat"]) != lv * 1000:
			leak.append(r["tag"])
	var blocked_ran := false
	for x in got["ran"]:
		if x[0] == m["blocked"]:
			blocked_ran = true
	return {"same": got["ran"] == m["ran"], "blocked_ran": blocked_ran, "restore_bad": restore_bad, "leak": leak}


## 明细：开关关了只给开关结果
static func detail(m: Dictionary, got: Dictionary, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := compare(m, got)
	out.merge(k)
	return out
