## CHAIN-02 没送到的信（docs/plans/2026-12-24-undelivered-letter.md）：三段事件分在三张主图上，跨趟接着走。
##
## - 走到哪一段记在局外旗标里（事件里的 `set_flag` 立，战败也留着）：每段一辈子一次，前一段没做完后一段不来。
## - 第一段照巡路员日志的办法：开局按 [constant CHANCE] 掷，掷中顶掉一则普通事件。答应了送、信却哪儿都找不到了，就再来一次。
## - 后两段身上带着信（或者那只信封）进图才有，用 [EventChain] 直接标在地图上；路上把信弄丢了，标记就撤，下一趟再说。
## - 灯添过油以后，每趟林海头一个休息点多回 1 点体力（[method rest_bonus]）。
class_name UndeliveredLetter
extends RefCounted

const MINE := &"sunken_mine"
const FORD := &"frozen_ford"
const WOOD := &"tangled_wood"
const LETTER := &"wet_letter"
const ENVELOPE := &"named_envelope"

## 旗标：遇到过第几段；故事断在半路；拆开看过；送到了（图鉴那一页）；灯添过油
const FOUND := &"letter_found"
const FERRY := &"letter_ferry"
const HOME := &"letter_home"
const CLOSED := &"letter_closed"
const READ := &"letter_read"
const LIT := &"letter_lit"

const FOUND_EVENT := &"event_letter_found"
const FERRY_EVENT := &"event_letter_ferry"
const HOME_EVENT := &"event_letter_home"
const HOME_READ_EVENT := &"event_letter_home_read"
const CHANCE := 0.25
const FAR := 1 << 20


## 这一局该来哪一段；没有返回空
static func due(run: RunState, meta: MetaState) -> StringName:
	if run == null or run.chapter == null or run.board == null or meta == null or meta.flag(HOME) > 0 or meta.flag(CLOSED) > 0:
		return &""
	match run.chapter.id:
		MINE:
			var lost := not UniqueItems.owned(LETTER, meta, run, run.items) and not UniqueItems.owned(ENVELOPE, meta, run, run.items)
			return FOUND_EVENT if meta.flag(FOUND) == 0 or lost else &""
		FORD:
			return FERRY_EVENT if meta.flag(FOUND) > 0 and meta.flag(FERRY) == 0 and EventChain.carries(run, [LETTER]) else &""
		WOOD:
			if meta.flag(FERRY) > 0 and EventChain.carries(run, [LETTER, ENVELOPE]):
				return HOME_READ_EVENT if meta.flag(READ) > 0 else HOME_EVENT
	return &""


## 新开的一局。返回放没放
static func place(run: RunState, meta: MetaState) -> bool:
	var event := due(run, meta)
	match event:
		&"":
			return false
		FOUND_EVENT:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("undelivered_letter:%d" % run.run_seed)
			return rng.randf() < CHANCE and EventChain.put(run, event, rng) >= 0
		FERRY_EVENT:
			EventChain.reserve(run, event, FAR, "邮筒", {"en": "Mailbox"}, [LETTER])
		_:
			EventChain.reserve(run, event, FAR, "亮着的窗口", {"en": "Lit window"}, [LETTER, ENVELOPE])
	return true


## 现在歇一次多回几点：添过油的灯只管每趟林海头一个休息点
static func rest_bonus(run: RunState) -> int:
	if run == null or run.meta == null or run.chapter == null or run.map == null or run.chapter.id != WOOD or run.meta.flag(LIT) == 0:
		return 0
	for id in run.map.node_ids():
		if NodeEvents.rest_part_used(run.map.get_node(id), &"rest"):
			return 0
	return 1
