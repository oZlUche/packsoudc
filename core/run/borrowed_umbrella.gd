## CHAIN-03 借了一把伞（docs/plans/2026-12-24-borrowed-umbrella.md）：三段事件分在三张不同的主图上，跨趟接着走。
##
## - 遇到过哪几段记在局外旗标里（事件里的 `set_flag` 立，战败也留着），每段一辈子一次；在哪张图上遇到的由 [method note] 记，那张图不再来后一段。
## - 第一段开局按 [constant CHANCE] 掷，掷中顶掉一则普通事件。能去的主图不到三张时故事走不完，先不借。
## - 后两段用 [EventChain] 直接标在地图上：带着伞来第二段；第二段过了来第三段。伞丢了也算借着，直接来第三段。
##   伞（或那颗扣子）留在仓库里没带，这一趟就先不来，免得人在檐下说「丢了」。
## - 第三段手里有什么，走到那个点的时候才看（[method version]）。
class_name BorrowedUmbrella
extends RefCounted

const LENT_UMBRELLA := &"lent_umbrella"
const KEPT_UMBRELLA := &"kept_umbrella"
const BUTTON := &"child_button"

## 旗标：遇到过第几段；没借，故事到此为止；在哪张图上遇到过（后面接章节 id）
const LENT := &"umbrella_lent"
const OTHER := &"umbrella_other"
const RETURNED := &"umbrella_returned"
const CLOSED := &"umbrella_closed"
const SEEN_ON := "umbrella_on_"

const LEND_EVENT := &"event_umbrella_lend"
const OTHER_EVENT := &"event_umbrella_other"
const RETURN_EVENT := &"event_umbrella_return"
const RETURN_BUTTON_EVENT := &"event_umbrella_return_button"
const RETURN_LOST_EVENT := &"event_umbrella_return_lost"
const PARTS: Array[StringName] = [LEND_EVENT, OTHER_EVENT, RETURN_EVENT, RETURN_BUTTON_EVENT, RETURN_LOST_EVENT]

const CHANCE := 0.2
const FAR := 1 << 20
## 带着伞，侵蚀和雷云少算几步
const STEPS := 1


#region 走到哪一段
## 这一局该来哪一段；没有返回空
static func due(run: RunState, meta: MetaState) -> StringName:
	if run == null or run.chapter == null or run.board == null or meta == null or not EventChain.CHAPTERS.has(run.chapter.id):
		return &""
	if meta.flag(RETURNED) > 0 or meta.flag(CLOSED) > 0 or meta.flag(_seen_key(run.chapter.id)) > 0:
		return &""
	if meta.flag(LENT) == 0:
		return LEND_EVENT if _maps_open(meta) >= 3 else &""
	if meta.flag(OTHER) == 0 and EventChain.carries(run, [LENT_UMBRELLA]):
		return OTHER_EVENT
	var left_home := not EventChain.carries(run, [LENT_UMBRELLA, BUTTON]) \
		and (UniqueItems.owned(LENT_UMBRELLA, meta, run, run.items) or UniqueItems.owned(BUTTON, meta, run, run.items))
	return &"" if left_home else RETURN_EVENT


static func _maps_open(meta: MetaState) -> int:
	return EventChain.CHAPTERS.filter(func(id: StringName) -> bool: return id == EventChain.CHAPTERS[0] or meta.has_unlock(StringName("main:%s" % id))).size()


static func _seen_key(chapter: StringName) -> StringName:
	return StringName(SEEN_ON + String(chapter))


## 新开的一局。返回放没放。地图上已经标了别的连环事件，这一趟就先不来
static func place(run: RunState, meta: MetaState) -> bool:
	var event := due(run, meta)
	if event == &"" or not run.event_chain.is_empty():
		return false
	match event:
		LEND_EVENT:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("borrowed_umbrella:%s:%d" % [run.chapter.id, run.run_seed])
			return rng.randf() < CHANCE and EventChain.put(run, event, rng) >= 0
		OTHER_EVENT:
			EventChain.reserve(run, event, FAR, "蹲着的孩子", {"en": "Crouching child"}, [LENT_UMBRELLA])
		_:
			EventChain.reserve(run, event, FAR, "檐下的人", {"en": "Someone under the eaves"}, [])
	return true


## 第三段按手里有什么换成哪一则；别的事件原样
static func version(run: RunState, event: StringName) -> StringName:
	if event != RETURN_EVENT or EventChain.carries(run, [LENT_UMBRELLA]):
		return event
	return RETURN_BUTTON_EVENT if EventChain.carries(run, [BUTTON]) else RETURN_LOST_EVENT


## 选过了其中一段：记下是在哪张图上。返回这是不是伞的那几段
static func note(run: RunState, meta: MetaState, event: StringName) -> bool:
	if run == null or run.chapter == null or meta == null or not PARTS.has(event):
		return false
	meta.set_flag(_seen_key(run.chapter.id))
	return true
#endregion


#region 伞
## 带着伞：侵蚀和雷云少算几步
static func saved_steps(run: RunState) -> int:
	return STEPS if run != null and EventChain.carries(run, [LENT_UMBRELLA, KEPT_UMBRELLA]) else 0


## 悬浮窗里的规则
static func tip_lines(inst: ItemInstance) -> Array[String]:
	var out: Array[String] = []
	if inst == null or inst.def == null or not inst.def.id in [LENT_UMBRELLA, KEPT_UMBRELLA]:
		return out
	out.append(UiText.t("tip.umbrella") % STEPS)
	return out
#endregion
