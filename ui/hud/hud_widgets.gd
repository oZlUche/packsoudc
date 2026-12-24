## 150：读数组件的登记表 —— id → 脚本。新加一种读数 = 一个 [HudWidget] 子类 + 这里一行（布局文件按 id 引用）。
## 150 补 1：屏幕自己的按钮、列表也是组件 —— 都用 [HudPartWidget]，内容由所在屏的 `hud_part(id)` 给（名字在 [constant PART_TITLES]）
class_name HudWidgets
extends RefCounted

const KINDS := {
	&"countdown": "res://ui/hud/widgets/countdown_widget.gd",
	&"vitality": "res://ui/hud/widgets/vitality_widget.gd",
	&"wallet": "res://ui/hud/widgets/wallet_widget.gd",
	&"faith": "res://ui/hud/widgets/faith_widget.gd",
	&"belt": "res://ui/hud/widgets/belt_widget.gd",
	&"hud_bar": "res://ui/hud/widgets/hud_bar.gd",
	&"legend": "res://ui/hud/widgets/legend_widget.gd",
	&"status_slate": "res://ui/hud/widgets/status_slate_widget.gd",     # 作者 11-27（85 A）：左上一块石板 = 状态 + 委托（原 buffs、commissions 两件）
	&"meal": "res://ui/hud/widgets/meal_widget.gd",     # 355
	&"chill": "res://ui/hud/widgets/chill_widget.gd",     # MAP05-B：寒意几级（这一章没有寒意就不显示）
	&"hull": "res://ui/hud/widgets/hull_widget.gd",     # MAP07-A：船身歪哪边（这一章的地不会歪就不显示）
	&"stars": "res://ui/hud/widgets/stars_widget.gd",     # 作者 11-27：日神【众星】点亮几颗（没拿不显示）
	&"level": "res://ui/hud/widgets/level_widget.gd",     # 372 / 382：等级格（星 + 等级数，待选红点）
	&"xp_bar": "res://ui/hud/widgets/xp_bar_widget.gd",     # 381 / 382：栏下沿的透明经验值条
	&"dev_drawer": PART,
	&"replays_button": PART,     # 472
	&"role_actions": PART,     # ROLE-ACTIONS-01
	&"skills": PART,
	&"routes": PART,
}
const PART := "res://ui/hud/hud_part_widget.gd"
## 186：只在开发包里造的（[DevGate]）—— 玩家包里宿主跳过，不是藏起来
const DEV_ONLY: Array[StringName] = [&"dev_drawer"]
## 235：顶端栏两头（栏皮里的按钮，不是组件、不进布局）：教程目标 id → 哪一头（[method HudHost.rect_of]）
const BAR_ENDS := {&"menu_end": &"left", &"bag_end": &"right"}
## 屏幕那几块的中文名（摆读数时没内容的露这个名字）
const PART_TITLES := {
	&"dev_drawer": "调试台", &"replays_button": "回放", &"role_actions": "角色操作", &"skills": "技能", &"routes": "路线",
}


static func has(id: StringName) -> bool:
	return KINDS.has(id)


## 造一件。不认识的 id 返回 null
static func create(id: StringName) -> HudWidget:
	if not KINDS.has(id):
		return null
	PerfMark.begin()
	var script := load(KINDS[id]) as GDScript
	PerfMark.end(PerfMark.LOAD)
	var w := script.new() as HudWidget
	w.id = id
	w.name = "Hud_" + String(id)
	return w
