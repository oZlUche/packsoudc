## MAP05-E 手炉的自动添火：寒意要升级（满级时要扣体力）那一刻，烧掉手炉指着的那件燃料，抵掉这一次。
## 接在 [member ChillModule.spare] 上，不花行动钟；一次只烧一件，烧了什么由 [signal RunState.item_destroyed]（原因 [constant REASON]）报给界面。
## 能不能烧跟火堆同一个判断（[method ChillModule.why_not]）：玩家上了锁的、借来的、没付钱的不会被自动烧掉，但照样让手炉热着
class_name HandWarmer
extends RefCounted

const Bundle := preload("res://core/run/scavenger_bundle.gd")
const REASON := &"hand_warmer"


static func attach(run: RunState) -> void:
	var chill := run.module(ChillModule.ID) as ChillModule if run != null else null
	if chill == null:
		return
	var ref: WeakRef = weakref(run)     # 模块挂在这一局上，别反过来抓住它
	chill.spare = func(nth: int, commit: bool) -> bool: return spare(ref.get_ref() as RunState, nth, commit)


## 棋盘上的手炉能烧的燃料，按手炉的先后排；两只手炉顶着同一件只算一件
static func fuel_of(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	var chill := ChillModule.of(run)
	if chill == null:
		return out
	for raw in run.board.items():
		var warmer := raw as ItemInstance
		if not warmer.def.needs_fuel_above:
			continue
		for it in Fuel.above(run.board, warmer):
			if chill.why_not(it) == "":
				if not out.has(it):
					out.append(it)
					break     # 一只手炉一次只供一件
	return out


## [param commit] = false 是走路预告：假定前 [param nth] 次各烧了一件，这一次还有没有。true = 真走到了，烧掉最前面那件
static func spare(run: RunState, nth: int, commit: bool) -> bool:
	if run == null:
		return false
	var fuel := fuel_of(run)
	if not commit:
		return nth < BootsRun.rain_left(run) + fuel.reduce(func(n: int, it: ItemInstance) -> int: return n + Bundle.units(it), 0)
	if BootsRun.spend_rain(run):     # FUSE-01：踩水靴先抵，烧的留到后面
		return true
	var one: ItemInstance = Bundle.take_one(run.board, fuel[0].uid) if not fuel.is_empty() else null     # CHK-1225-150：一捆只烧一件
	if one != null:
		run.item_destroyed.emit(one, REASON)
	return one != null
