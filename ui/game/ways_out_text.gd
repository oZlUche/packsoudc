## EXTRACT-01 顺路的货车、信号烟给玩家看的字。规则在 [RoadWagon]、[SignalSmoke]
class_name WaysOutText
extends RefCounted

const TEXT := {
	"wagon": {"zh": "货车", "en": "Wagon"},
	"ride": {"zh": "搭车", "en": "Ride the wagon"},
	"go": {"zh": "搭车离开", "en": "Leave on the wagon"},
	"label": {"zh": "货车 · 还停 %d", "en": "Wagon · leaves in %d"},
	"tip": {"zh": "顺路的货车，倒计时再走 %d 就开走。搭车算成功撤离，不收钱，只带得走摆进 4×4 车厢的东西。",
		"en": "A wagon going your way. It leaves after %d more countdown. Riding it counts as extracting and is free, but you only keep what fits in its 4×4 bed."},
	"bed": {"zh": "只带得走摆进车厢的东西。", "en": "You only keep what you put in the bed."},
	"left": {"zh": "还没装上 %d 件，值 %d", "en": "%d not loaded, worth %d"},
	"all_in": {"zh": "都装上了", "en": "Everything is loaded"},
	"lose": {"zh": "这些会丢掉", "en": "You will lose these"},
	"total": {"zh": "合计", "en": "Total"},
	"lose_go": {"zh": "丢下，离开", "en": "Leave them behind"},
	"back": {"zh": "再理一理", "en": "Keep packing"},
	"gone": {"zh": "车已经走了", "en": "The wagon has left"},
	"readonly": {"zh": "这份存档只能看", "en": "This save is read-only"},
	"smoke": {"zh": "信号烟", "en": "Signal Smoke"},
	"light": {"zh": "点着", "en": "Light it"},
	"no": {"zh": "先不点", "en": "Not now"},
	"light_key": {"zh": "点信号烟 · 等 %d", "en": "Light Signal Smoke · wait %d"},
	"wait_key": {"zh": "接着等 · 还要 %d（走开就作废）", "en": "Keep waiting · %d to go (void if you leave)"},
	"x_core": {"zh": "离首领太近，点不了信号烟", "en": "Too close to the boss for Signal Smoke"},
	"x_time": {"zh": "时间不够等人来接", "en": "Not enough time left to wait for a pickup"},
	"ask": {"zh": "原地等 %d，有人来接，东西全带走。等的时候不能搜；走开就作废，烟也没了。一趟只能点一次。",
		"en": "Wait here for %d and someone picks you up with everything you carry. You can't search while waiting. Leaving voids it and the smoke is spent. Once per run."},
	"ask_hunters": {"zh": "猎手会立刻知道你在哪，每等 1 就朝你走一步。", "en": "Hunters learn where you are at once and take one step toward you for every 1 you wait."},
	"clock": {"zh": "倒计时 %d → %d", "en": "Countdown %d → %d"},
	"void": {"zh": "你离开了，信号烟作废", "en": "You left. The Signal Smoke is void."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key)


static func wagon_label(run: RunState) -> String:
	return tx("label") % RoadWagon.left(run)


static func wagon_tip(run: RunState) -> String:
	return tx("tip") % RoadWagon.left(run)


static func light_key(p: Dictionary) -> String:
	return tx("light_key") % int(p["wait"]) if p["why"] == "" else tx("x_" + String(p["why"]))


static func wait_key(run: RunState) -> String:
	return tx("wait_key") % int(run.smoke["left"])


static func smoke_ask(run: RunState, p: Dictionary) -> String:
	var lines: Array[String] = [tx("ask") % int(p["wait"])]
	if run.hunters != null and not run.hunters.paused():
		lines.append(tx("ask_hunters"))
	if int(p["left"]) >= 0:
		lines.append(tx("clock") % [int(p["left"]), int(p["after"])])
	return "\n".join(lines)
