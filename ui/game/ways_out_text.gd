## 旧驿道的货车（WAGON-01）、信号烟（EXTRACT-01）给玩家看的字。规则在 [WagonModule]、[SignalSmoke]
class_name WaysOutText
extends RefCounted

const TEXT := {
	"wagon": {"zh": "货车", "en": "Wagon"},
	"post": {"zh": "驿站", "en": "Post Station"},
	"post_new": {"zh": "驿站 · 车夫在等人", "en": "Post Station · the driver needs help"},
	"foe": {"zh": "抢车轴的人", "en": "Axle thief"},
	"yard": {"zh": "车场", "en": "Wagon Yard"},
	"yard_axle": {"zh": "车场 · 装上车轴", "en": "Wagon Yard · fit the axle"},
	"yard_wait": {"zh": "货车 · 还要 %d", "en": "Wagon · ready in %d"},
	"yard_ready": {"zh": "货车 · 能走了", "en": "Wagon · ready to leave"},
	"yard_lost": {"zh": "车场 · 货车走不了", "en": "Wagon Yard · the wagon can't leave"},
	"key_take": {"zh": "和车夫说话", "en": "Talk to the driver"},
	"key_start": {"zh": "装上车轴 · 过 %d 能走", "en": "Fit the axle · ready in %d"},
	"key_leave": {"zh": "坐货车离开", "en": "Leave on the wagon"},
	"ask_take": {"zh": "「车轴让人抢了，车停在车场动不了。你帮我拿回来装上，我捎你一程，不要钱。」",
		"en": "\"Someone stole my axle, and the wagon's stuck in the yard. Bring it back and fit it, and I'll take you home for free.\""},
	"ask_leave": {"zh": "坐上货车回营地，东西全带走。", "en": "Ride back to camp with everything you carry."},
	"yes_take": {"zh": "我去拿", "en": "I'll get it"},
	"no_take": {"zh": "先不了", "en": "Not now"},
	"no_leave": {"zh": "再逛逛", "en": "Stay a while"},
	"said_take": {"zh": "抢车轴的人和车场都标在地图上了", "en": "The thief and the wagon yard are marked on your map"},
	"said_axle": {"zh": "拿回了车轴，送到车场去", "en": "You got the axle back. Take it to the wagon yard."},
	"said_lost": {"zh": "抢车轴的人跑了，货车走不了", "en": "The axle thief got away. The wagon can't leave."},
	"said_start": {"zh": "车轴装上了，过 %d 点倒计时就能走", "en": "The axle is on. The wagon can leave after %d countdown."},
	"said_ready": {"zh": "货车能走了，在车场等你", "en": "The wagon is ready and waiting in the yard"},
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


## 货车那三个点在地图上写什么：点 id → 字。抢车轴的人接了活才标，打赢、让他跑了就不标了
static func wagon_tags(m: WagonModule) -> Dictionary:
	var out := {}
	if m == null:
		return out
	out[int(m.spots[WagonModule.POST])] = tx("post" if m.taken or m.lost() else "post_new")
	if m.taken and not m.won and not m.lost():
		out[int(m.spots[WagonModule.FOE])] = tx("foe")
	var yard := tx("yard")
	if m.left() > 0:
		yard = tx("yard_wait") % m.left()
	elif m.left() == 0:
		yard = tx("yard_ready")
	elif m.taken and m.won:
		yard = tx("yard_axle")
	elif m.lost():
		yard = tx("yard_lost")
	out[int(m.spots[WagonModule.YARD])] = yard
	return out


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
