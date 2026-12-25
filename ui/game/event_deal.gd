## 事件选项的字拆成三栏（作者 12-25，草图 event.html）：做什么、付出、得到。
## 只拆选项末尾括号里写着的那几样，括号里没说的不补；认不出是付出还是得到的原样留在下面一行小字里
class_name EventDeal
extends RefCounted

## 选项名（去掉括号）
var title := ""
## 每样 {icon: 图名（空 = 不画）, text}
var pay: Array[Dictionary] = []
var gain: Array[Dictionary] = []
## 认不出来的那几句
var note := ""

const HEART := "hud/topbar2/heart_full"
const COIN := "hud/topbar2/coin"
const TIME := "cost_time"
## 这么短的一句不另起一行
const SHORT := 6
const FIGHT := "@battle"     # 地图上「战斗」点的图标


## [param spends] = 这个选项的钱是花出去的（字里只写数，不写正负）；[param lose] = 会被拿走的那件的名字
static func read(label: String, spends: bool = false, lose: String = "") -> EventDeal:
	var out := EventDeal.new()
	out.title = label.strip_edges()
	var rest: Array[String] = []
	while true:     # 搜索那一项后面可能再跟一对括号（赌徒押的那一手）
		var tail := _find("^(.+?)\\s*[（(]([^（()）]*)[）)]$", out.title)
		if tail == null:
			break
		out.title = tail.get_string(1)
		for raw: String in tail.get_string(2).replace("；", "，").replace("; ", "，").replace(", ", "，").split("，", false):
			if not out._take(raw.strip_edges(), spends, lose):
				rest.append(raw.strip_edges())
	out.note = UiText.t("event.deal_sep").join(rest)
	if out.pay.is_empty() and out.gain.is_empty() and out.note.length() <= SHORT:
		out.title = label.strip_edges()     # 「（60%）」这样短的留在名字后面
		out.note = ""
	return out


func _take(s: String, spends: bool, lose: String) -> bool:
	var m := _find("^(?:倒计时|Countdown) ([−\\-+])(\\d+)$", s)
	if m != null:
		return _add(m.get_string(1) != "+", TIME, m.get_string(2))
	m = _find("^(?:体力|Vitality) ([−\\-+])(\\d+)$", s)
	if m != null:
		return _add(m.get_string(1) != "+", HEART, m.get_string(2))
	m = _find("^([−\\-+]?)(\\d+)(?: ?(?:金|gold))?$", s)
	if m != null:
		return _add(m.get_string(1) in ["−", "-"] or (m.get_string(1) == "" and spends), COIN, m.get_string(2))
	if _find("^(?:立刻打一场|打一场|会遇敌|fight right now|you will be seen)$", s) != null:
		return _add(true, FIGHT, s)
	m = _find("^(?:交出：?|give up: |hand over )(.+)$", s)
	if m != null:
		return _add(true, "", m.get_string(1).strip_edges())
	if lose != "" and s == lose:
		return _add(true, "", s)
	m = _find("^(.+) −(\\d+)$", s)
	if m != null:
		return _add(true, "", "%s −%s" % [m.get_string(1), m.get_string(2)] if s.contains("声望") or s.contains("standing") else "%s ×%s" % [m.get_string(1), m.get_string(2)])
	if _find("^.{1,24} (?:×\\d+|\\+\\d+)$", s) != null:
		return _add(false, "", s)
	return false


func _add(cost: bool, icon: String, text: String) -> bool:
	(pay if cost else gain).append({"icon": icon, "text": text})
	return true


static func _find(pattern: String, s: String) -> RegExMatch:
	return RegEx.create_from_string(pattern).search(s)
