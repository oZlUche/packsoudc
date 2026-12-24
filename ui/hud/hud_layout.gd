## 150：一屏的读数摆法 —— 每件一条 `{id, anchor, offset, line, tier, visible, debug_only}`。
##
## - `anchor`：九宫锚点（[constant ANCHORS]），`offset` 相对锚点（像素）；166：或者顶端栏的三个槽（[constant BAR_ANCHORS]）——
##   排进 `hud_bar` 那条栏里（左槽贴左、中槽居中、右槽贴右，竖向居中），偏移不用。
## - 锚点与偏移都一样的几件是**一组**：按 `line` 分行（同一行按列表顺序横排，行与行往下排），整组按锚点对齐 ——
##   「倒计时在最上一行、读数一排在它下面」就是同一组的第 0 行与第 1 行；没内容的行收起来，下面的往上补。
##   拖开的一件拿到自己的偏移，就自成一组。
## - `debug_only`（150 补 2）：只在调试模式（[member GameSettings.debug_mode]）下造；关着时宿主跳过它（不造、不占地上）。
##   文件里没写就按默认布局里这件的值（日志是 true）。
## - 文件：`data/authoring/ui_layouts/<屏>.json`（开发版「保存布局」写这里，作者提交）；导出版写 `user://ui_layouts/<屏>.json`，先读它。
##   都没有 = [method default_for] 里写死的默认（就是 150 之前的样子）。不走内容管线：这份文件是游戏自己写的，存了立刻生效
class_name HudLayout
extends RefCounted

## 锚点 → 在宿主里的相对位置（也是组对齐的支点：左上对齐左上、居中对齐中心、右下对齐右下）
const ANCHORS := {
	"top_left": Vector2(0, 0), "top": Vector2(0.5, 0), "top_right": Vector2(1, 0),
	"left": Vector2(0, 0.5), "center": Vector2(0.5, 0.5), "right": Vector2(1, 0.5),
	"bottom_left": Vector2(0, 1), "bottom": Vector2(0.5, 1), "bottom_right": Vector2(1, 1),
}
## 166：顶端栏的三个槽 → 槽里一组的对齐支点（横向：左 / 中 / 右；竖向在栏里居中）
const BAR_ANCHORS := {"bar_left": Vector2(0, 0.5), "bar_center": Vector2(0.5, 0.5), "bar_right": Vector2(1, 0.5), "bar_growth": Vector2(0, 0.5)}
## 382 A（作者定）：日晷右边那一组 —— 紧挨着中槽右沿往右排（等级、信仰徽记 + 神赐小图标）
const BAR_GROWTH := "bar_growth"
const TIERS := {"large": HudWidget.Tier.LARGE, "small": HudWidget.Tier.SMALL, "double": HudWidget.Tier.DOUBLE}
## 布局文件的版本：默认布局改了就加一，旧版本存的那份不用（回默认）。2 = 作者 2026-10-12：提示行进调试台、去掉行动点与距离、顶栏 200%；
## 3 = 160：腰带挪到右下角；4 = 166：顶端栏三个槽、右列取消（撤离 / 回主菜单删掉，日志与地上件数进调试台）、左下图例；
## 6 = 179：「行动点」读数删掉（玩家面前只说步，倒计时就是它）；7 = 186：顶端栏正下方居中的提示行；
## 8 = 382 A：饱腹收进栏左槽第一行，等级与信仰挪到日晷右边（`bar_growth`），栏下沿一根全屏宽的经验值条；
## 9 = 作者 11-27（85 A）：buff 挪出栏、和委托小牌合成左上一块可收起的石板（`status_slate`）；
## 10 = 473（作者 12-12 排版 A）：栏左槽按「生存（体力、饱腹）| 钱（货币、星辰）」排；
## 11 = ROLE-ACTIONS-01：右槽本局回放旁边多一格「角色操作」（10 版存的照读，补上这一格，其余位置不变）
const VERSION := 11
## 这些旧版本存的布局照读（不回默认）：缺的件按 [constant ADDED_LATER] 补上
const MIGRATES: Array[int] = [10]
## 「摆读数」松手时吸附的网格
const GRID := 8
const DEV_DIR := "res://data/authoring/ui_layouts"
const USER_DIR := "user://ui_layouts"

var screen: String = "map"
## 每件一条（顺序 = 同一组里的排列顺序）
var entries: Array[Dictionary] = []


## 166（作者定）：地图屏 = 横贯顶部的顶端栏（`hud_bar`）+ 栏里三个槽：
## 左槽体力 / 货币 / 信仰（两倍档；11-27：buff 挪进左上石板；v5.62：负重与距离两件读数删了；11-30：侵蚀那行字删了，刻进日晷）；中槽倒计时（大档）；
## 右槽放大镜 / 主动技能 / 调试台箭头（235：背包并进栏的右头）。左下角路线在上、图例在下，右下角腰带。
## 日志与「地上 N 件」不再是部件（在调试台里），撤离按钮与「存档并回主菜单」删了（撤离点的事件屏里撤、进点自动存档）
static func default_for(p_screen: String) -> HudLayout:
	var l := HudLayout.new()
	l.screen = p_screen
	if p_screen == "map":
		l.entries.append(entry(&"hud_bar", "top", Vector2.ZERO))
		for id in [&"vitality", &"meal", &"chill", &"hull", &"wallet", &"stars"]:     # 473：生存一组在前，钱一组在后     # 382：饱腹收进栏里（没吃饭不显示）；星辰挨着货币（没拿众星不显示）
			l.entries.append(entry(id, "bar_left", Vector2.ZERO, 0, "double"))
		l.entries.append(entry(&"countdown", "bar_center", Vector2.ZERO, 0, "large"))
		for id in [&"level", &"faith"]:     # 382 A：成长一组紧挨日晷右边
			l.entries.append(entry(id, BAR_GROWTH, Vector2.ZERO, 0, "double"))
		for id in BAR_RIGHT:
			l.entries.append(entry(id, "bar_right", Vector2.ZERO, 0, "small", not hidden_by_default(id)))
		l.entries.append(entry(&"routes", "bottom_left", CORNER_OFFSET, 0))
		l.entries.append(entry(&"legend", "bottom_left", CORNER_OFFSET, 1))
		l.entries.append(entry(&"belt", "bottom_right", BELT_OFFSET))     # 160：腰带常驻右下角
		l.entries.append(entry(&"status_slate", "top_left", SLATE_OFFSET))     # 作者 11-27（85 A）：状态 + 委托一块石板（都没有不显示）
		l.entries.append(entry(&"xp_bar", "top", Vector2.ZERO))     # 381 / 382：栏下沿全屏宽的经验值条（宿主贴着栏摆）
	return l


## 166：顶端栏右槽（自左向右）；472：放大镜删了（作者 12-12），原位换成「本局回放」
## ROLE-ACTIONS-01：「角色操作」挨着回放（角色专属按钮：改星、拆分、取货……；旧的主动技能仍在「技能」那格，默认藏着）
const BAR_RIGHT: Array[StringName] = [&"replays_button", &"role_actions", &"skills", &"dev_drawer"]
## 退役的组件：旧布局文件里读到就静默丢掉（不算坏文件、不整份回默认）。235：右槽小背包钮并进顶端栏右头；
## v5.62：默认藏着的「距离」「负重」两件读数删了（负重看背包界面里的「负重 X / Y」那一行，[InventoryPanel]）
## 作者 11-27（85 A）：buff 一行与委托小牌合进左上的石板（`status_slate`）；作者 11-30（A）：侵蚀那行字刻进日晷（[code]countdown[/code]）
const RETIRED: Array[StringName] = [&"bag_button", &"distances", &"encumbrance", &"buffs", &"commissions", &"erosion", &"reopen_button"]


## 默认藏不藏：主动技能藏着（166 补充一，[constant RunSkills.ACTIVE_HIDDEN]）时的技能按钮
static func hidden_by_default(id: StringName) -> bool:
	return id == &"skills" and RunSkills.ACTIVE_HIDDEN
## 160：腰带在右下角；166：路线与图例在左下角
const BELT_OFFSET := Vector2(-8, -8)
## 作者 11-27（85 A）：状态 / 委托石板在左上（顶端栏下面，1600×900 下约 left 14、top 110）
const SLATE_OFFSET := Vector2(14, 12)
## 336：后来才加的件 —— 旧布局文件里没有就按默认补上（不升 [constant VERSION]，玩家摆过的别的件照旧）
const ADDED_LATER: Array[StringName] = [&"status_slate", &"meal", &"level", &"xp_bar", &"stars", &"replays_button", &"role_actions", &"chill", &"hull"]
## 补上的件插在谁后面（同一组里的顺序就是横排顺序）；没写的补在最后
const ADD_AFTER := {&"role_actions": &"replays_button", &"chill": &"meal", &"hull": &"chill"}
## 浮在地图上面的件：不算进地图要躲开的上边（[method HudHost.top_inset]）。382：经验值条贴着栏下沿，宿主自己摆（不进组）
const FLOATS: Array[StringName] = [&"xp_bar"]
const XP_BAR := &"xp_bar"
const CORNER_OFFSET := Vector2(16, -16)     # 作者 2026-10-13：图例往右上挪一点，说明文字不贴边框


## 这个锚点是不是顶端栏的槽
static func in_bar(anchor: String) -> bool:
	return BAR_ANCHORS.has(anchor)


static func entry(id: StringName, anchor: String, offset: Vector2, line: int = 0, tier: String = "small", visible: bool = true,
		debug_only: bool = false) -> Dictionary:
	return {"id": id, "anchor": anchor, "offset": offset, "line": line, "tier": tier, "visible": visible, "debug_only": debug_only}


#region 文件
## 读一屏的布局：user 那份 → 仓库那份 → 默认。[param problems] 收坏掉的地方（坏文件整份不用，回默认）
static func load_for(p_screen: String, problems: Array[String] = []) -> HudLayout:
	for path in [user_path(p_screen), dev_path(p_screen)]:
		if not FileAccess.file_exists(path):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary and int((parsed as Dictionary).get("version", 1)) not in [VERSION] + MIGRATES:
			continue     # 旧版本存的：默认布局改过了，不用它
		var l := from_dict(parsed if parsed is Dictionary else {}, problems)
		if l != null and problems.is_empty():
			return l
		problems.append("%s 读不了，用默认布局" % path)
		break
	return default_for(p_screen)


static func dev_path(p_screen: String) -> String:
	return "%s/%s.json" % [DEV_DIR, p_screen]


static func user_path(p_screen: String) -> String:
	return "%s/%s.json" % [USER_DIR, p_screen]


## 「保存布局」写哪：开发版写仓库里那份（作者直接提交），导出版写 user
static func save_path(p_screen: String) -> String:
	return user_path(p_screen) if OS.has_feature("template") else dev_path(p_screen)


func save(path: String = "") -> bool:
	var p := path if path != "" else save_path(screen)
	DirAccess.make_dir_recursive_absolute(p.get_base_dir())
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "  ") + "\n")
	f.close()
	return true


## 「重置」：删掉保存的那份（回默认）
static func reset(p_screen: String) -> void:
	for p in [user_path(p_screen), save_path(p_screen)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
#endregion


#region 字典往返与校验
func to_dict() -> Dictionary:
	var out: Array = []
	for e in entries:
		var o: Vector2 = e["offset"]
		var d := {"id": String(e["id"]), "anchor": e["anchor"], "offset": [int(o.x), int(o.y)], "tier": e["tier"]}
		if int(e.get("line", 0)) != 0:
			d["line"] = int(e["line"])
		if not bool(e.get("visible", true)):
			d["visible"] = false
		if bool(e.get("debug_only", false)):
			d["debug_only"] = true
		out.append(d)
	return {"screen": screen, "version": VERSION, "widgets": out}


## 校验并读成布局；有错写进 [param problems] 并返回 null（只校验 id、锚点、档位、偏移的形状）
static func from_dict(d: Dictionary, problems: Array[String] = []) -> HudLayout:
	var before := problems.size()
	var l := HudLayout.new()
	l.screen = String(d.get("screen", "map"))
	var raw: Variant = d.get("widgets", null)
	if not (raw is Array):
		problems.append("widgets 得是一个列表")
		return null
	var seen := {}
	var fallback := default_for(l.screen)
	for i in (raw as Array).size():
		var w: Variant = raw[i]
		var at := "widgets[%d]" % i
		if not (w is Dictionary):
			problems.append(at + "：得是一个对象")
			continue
		var id := StringName(String(w.get("id", "")))
		if id in RETIRED:
			continue
		if not HudWidgets.has(id):
			problems.append("%s：没有这种读数 '%s'（有：%s）" % [at, id, ", ".join(HudWidgets.KINDS.keys())])
		elif seen.has(id):
			problems.append("%s：'%s' 写了两次" % [at, id])
		seen[id] = true
		var anchor := String(w.get("anchor", "top_left"))
		if not ANCHORS.has(anchor) and not BAR_ANCHORS.has(anchor):
			problems.append("%s：没有这个锚点 '%s'（九宫：%s；顶端栏：%s）" % [at, anchor, ", ".join(ANCHORS.keys()), ", ".join(BAR_ANCHORS.keys())])
		var tier := String(w.get("tier", "small"))
		if not TIERS.has(tier):
			problems.append("%s：档位只有 %s，写的是 '%s'" % [at, " / ".join(TIERS.keys()), tier])
		var off: Variant = w.get("offset", [0, 0])
		if not (off is Array and (off as Array).size() == 2 and (off[0] is float or off[0] is int) and (off[1] is float or off[1] is int)):
			problems.append("%s：offset 得是两个数 [x, y]" % at)
			off = [0, 0]
		var debug_default := bool(fallback.entry_of(id).get("debug_only", false))
		l.entries.append(entry(id, anchor, Vector2(float(off[0]), float(off[1])), int(w.get("line", 0)), tier, bool(w.get("visible", true)),
			bool(w.get("debug_only", debug_default))))
	for id in ADDED_LATER:
		if not seen.has(id) and not fallback.entry_of(id).is_empty():
			var at := l.entries.size()
			var after := StringName(ADD_AFTER.get(id, &""))
			for i in l.entries.size():
				if StringName(l.entries[i]["id"]) == after:
					var e: Dictionary = l.entries[i]
					var own: Dictionary = fallback.entry_of(id)
					if e["anchor"] == own["anchor"]:
						at = i + 1
			l.entries.insert(at, fallback.entry_of(id).duplicate())
	return l if problems.size() == before else null


func entry_of(id: StringName) -> Dictionary:
	for e in entries:
		if StringName(e["id"]) == id:
			return e
	return {}
#endregion
