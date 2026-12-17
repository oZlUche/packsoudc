## P07-T06 real entries for [P07TrialPickerWindow]. Each one opens a practice copy only (lent items, nothing of the
## player's): today the two-shield free trial of [P07EarthDemoWindow] (free-only mode, its own "try a goal" kept).
## Other gods join here later through their own tasks; test entries never live in this file.
class_name P07TrialPickerEntries
extends RefCounted

const EARTH_ID := "earth.share_guard"

const TEXT := {
	"earth_title": {"zh": "让另一面盾多拿一点防护", "en": "Give the other shield a little more protection"},
	"earth_t1": {"zh": "两面借来的盾，在一块 7×7 的空棋盘上", "en": "Two lent shields on an empty 7×7 board"},
	"earth_t2": {"zh": "支柱给自己 +1，也给贴着的一面盾 +1", "en": "A pillar gives itself +1 and one touching shield +1"},
	"earth_t3": {"zh": "可以试用规则「分担守护」，总数不变", "en": "You may try the rule \"share the guard\"; the total stays the same"},
	"earth_about": {"zh": "打开免费双盾试摆：先随便摆，想要题目时点「试一试」。返回或退出键回到这里；标题栏的关闭键结束整次试摆。",
		"en": "Opens the free two-shield trial: lay them out freely, press \"Try a goal\" when you want the question. Back or Esc comes back here; the title-bar close ends the whole trial."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


## Every real entry that exists for [param items] (availability is still asked by the picker each time)
static func all(items: ItemDatabase) -> Array:
	return [earth(items)]


## The two-shield free trial. [param tag] names its practice save (never written anywhere)
static func earth(items: ItemDatabase, tag := "picker") -> Dictionary:
	return {
		"id": EARTH_ID,
		"title": tx("earth_title"),
		"terms": [tx("earth_t1"), tx("earth_t2"), tx("earth_t3")],
		"about": tx("earth_about"),
		"available": func() -> bool: return P07EarthDemo.available(items),
		"open": func(host: Node, back: Callable, close_all: Callable) -> Window: return open_earth(host, items, tag, back, close_all),
	}


static func open_earth(host: Node, items: ItemDatabase, tag: String, back: Callable, close_all: Callable) -> Window:
	var w := P07EarthDemoWindow.open(host, items, tag, true)
	if w == null:
		return null
	w.on_end = func(_changed := false) -> void: back.call()
	w.on_close_all = close_all
	return w
