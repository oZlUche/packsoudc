## 仅在开发设置中创建。开关表示跨存档的偏好，状态文字表示当前局实际提供的能力。
extends VBoxContainer

const MODULES := {
	&"safe": ["撤离点托付 / Safekeeping", "暂停收件。已托付的物品即使战败也能带回。", "Pause new deposits. Entrusted items still return to base on defeat."],
	&"node_storage": ["节点暂存 / Ground storage", "暂停按地点存取地面物品。原物留在原节点。", "Pause ground storage and retrieval. Stored items stay at their original nodes."],
	&"crafting": ["局内合成 / Crafting", "控制两件道具的配方合成，锻造不受影响。", "Toggle two-item recipes during a run. Forging is unaffected."],
	&"belt": ["腰带技能 / Belt skills", "暂停领取和使用腰带技能，保留剩余次数。", "Pause grants and use of belt skills. Keep remaining charges."],
	&"countdown": ["出征倒计时 / Run timer", "暂停超时判负和定时关闭出口，其他机制仍计步。", "Freeze the time limit and timed exit closures. Other action counters continue."],
	&"erosion": ["地图侵蚀 / Map erosion", "暂停侵蚀推进、预警和伤害，恢复时不补算步数。", "Freeze erosion, warnings and damage. Paused actions never count toward the next wave."],
	&"hunters": ["猎手追击 / Hunters", "暂停猎手生成、移动和遭遇，保留位置。普通敌人照常出现。", "Freeze hunter spawns, movement and encounters. Keep positions. Regular enemies remain."],
	&"commission": ["局内委托 / Commissions", "暂停记录新进度、查验和交信，保留已完成的记录。", "Pause new progress, inspections and letter deliveries. Completed records are kept."],
	&"growth": ["自然生长 / Item growth", "暂停按步生长和扎根。战斗胜利加点由军功控制。", "Pause growth and rooting per action. Victory points use the Honors switch."],
	&"honor": ["胜利军功 / Honors", "暂停获胜加点，军功牌已有点数和阶级保留。", "Stop awarding points for wins. Medals keep their points and ranks."],
	&"wear": ["耐久消耗 / Item wear", "暂停战后供给品扣次，不返还已消耗的次数。", "Stop post-battle charge loss on supplies. Spent charges stay spent."],
	&"level": ["局内升级 / Leveling", "暂停经验、升级选牌和祷告，保留等级和已选牌。", "Pause XP gains, card picks and prayers. Keep levels and chosen cards."],
	&"buff": ["地图增益 / Map buffs", "暂停地图增益的效果和计时，局外加成不受影响。", "Suspend map buffs and their timers. Base bonuses remain active."],
	&"altar": ["神坛与赐福 / Altars", "暂停献祭、赐福和神坛提供的信仰效果，保留信仰选择。", "Pause offerings, blessings and altar perks. Keep the selected faith."],
	&"meal": ["食堂餐 / Canteen meal", "暂停出征前用餐的加成和饱腹消耗。局内吃道具另设。", "Freeze pre-run meal bonuses and satiety. Eating items uses a separate switch."],
	&"food": ["局内进食 / Eating items", "暂停吃道具，已吃食物的效果和剩余步数一起冻结。", "Pause eating during a run. Freeze active food effects and their remaining duration."],
	&"garden": ["田地与野炊 / Gardening", "暂停园丁的田地、种子和料理，种下的、装着的都保留，停着的时候不长。", "Pause the gardener's fields, seeds and dishes. Everything planted or carried is kept and stops growing."],
	&"kits": ["局内器具 / Kits", "暂停餐套、封蜡秤和四件赶路器具，已用的次数、已封的价、标出的点都保留。", "Pause sleeves, seals and the four travel tools. Used charges, sealed prices and map marks are kept."],
	&"field_bags": ["路上用途的背包 / Field bags", "暂停带着走的步数和各自的用途，已走的步数和已用的次数保留。", "Pause their step counts and uses. Steps walked and uses spent are kept."],
	&"pack_bags": ["炼金、无底、日志、救援背包 / Utility packs", "暂停这四种背包的用途，已走的步数、折着的材料和已用的次数保留。", "Pause these four packs. Steps walked, folded materials and uses spent are kept."],
	&"trade_kits": ["换猎获和作物的器具 / Trading kits", "暂停分猎包、接穗剪和育苗匣，已走的步数、已用的次数和做过的标记保留。", "Pause the share pack, graft shears and seedling case. Steps walked, uses spent and marks are kept."],
}

var _flow: GameFlow
var _feedback: Label
var _grid: GridContainer
var _buttons := {}
var _states := {}


func build(flow: GameFlow) -> void:
	if not DevGate.on():
		return
	_flow = flow
	name = "ModuleSettings"
	set_meta(&"exempt_bare_text", "dev")
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.spacing(self, 10)
	var hint := UiTheme.make_wrapped("所有存档共用 · 修改立即生效并自动保存 · 开启后仍需章节或难度支持。\nShared across saves. Changes apply and save immediately. Availability depends on chapter and difficulty.", 14, UiPalette.FG, 320)
	add_child(hint)
	_feedback = UiTheme.make_wrapped("", 14, UiPalette.DIM, 320)
	add_child(_feedback)
	var export_key := StoneChip.make("复制有效清单 / Copy effective list", copy_manifest)     # MOD-04：配置值、运行值、原因、依赖、生效点
	export_key.name = "ManifestCopy"
	add_child(export_key)
	var scroll := UiTheme.vscroll()
	scroll.follow_focus = true
	add_child(scroll)
	_grid = GridContainer.new()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.gaps(_grid, 28, 18)
	var gutter := MarginContainer.new()
	gutter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UiTheme.margins(gutter, 0, 0, 12, 0)
	scroll.add_child(gutter)
	gutter.add_child(_grid)
	for mid in MODULES:
		var info: Array = MODULES[mid]
		var card := UiTheme.vbox(4)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_grid.add_child(card)
		var toggle := StoneChip.toggle(info[0], _toggle.bind(mid))
		toggle.name = String(mid)
		ModalFocus.ring(toggle)
		toggle.tooltip_text = "%s\n%s\n%s" % [mid, info[1], info[2]]
		card.add_child(toggle)
		_buttons[mid] = toggle
		var state := UiTheme.make_label("", 14, UiPalette.VAL)
		card.add_child(state)
		_states[mid] = state
		card.add_child(UiTheme.make_wrapped(info[1], 15, UiPalette.FG, 300))
		card.add_child(UiTheme.make_wrapped(info[2], 14, UiPalette.DIM, 300))
	scroll.resized.connect(func(): _grid.columns = 2 if scroll.size.x >= 1040 else 1)
	if flow.run != null:
		flow.run.module_enabled_changed.connect(_on_changed)
	refresh()


func _on_changed(_mid: StringName, _enabled: bool) -> void:
	refresh()


func _toggle(mid: StringName) -> void:
	if not DevGate.on():
		return
	var enabled := not (_flow.module_switches.get(String(mid), true) is bool and bool(_flow.module_switches.get(String(mid), true)))
	_flow.settings.module_switch_bad.erase(String(mid))     # MOD-04：面板写入的是布尔值，坏值记录作废
	var saved := _flow.set_module_enabled(mid, enabled)
	refresh()
	if saved:
		_feedback.text += "     ·     已保存 / Saved   %s" % mid
	else:
		_feedback.text = "保存失败，未更改 / Save failed. No change · %s" % mid
	UiTheme.retone_label(UiTheme.label(_feedback, 14, UiPalette.HEAL if saved else UiPalette.HP))


## MOD-04：有效清单（Markdown 表）放进剪贴板，返回表文
func copy_manifest() -> String:
	var text := RunModuleManifest.table(RunModuleManifest.rows(_flow.settings, _flow.run))
	DisplayServer.clipboard_set(text)
	_feedback.text = "已复制有效清单 / Effective list copied   v%d" % RunModuleManifest.VERSION
	return text


func refresh() -> void:
	var run := _flow.run
	var playing := run != null and not run.is_over()
	var active := 0
	for mid in MODULES:
		var on := bool(_flow.module_switches.get(String(mid), true))
		_buttons[mid].set_pressed_no_signal(on)
		var status := "开 / On" if on else "关 / Off"
		if _flow.settings.module_switch_bad.has(String(mid)):
			status = "坏值按关 / Bad value, off"     # MOD-04：不暗开
		if playing:
			var actual := run.module_status(mid)
			if actual.enabled:
				active += 1
				status += "   ·   运行中 / Active"
			elif actual.reason == "paused":
				status += "   ·   已暂停 / Paused"
			else:
				status += "   ·   本局未装 / Not installed"
		_states[mid].text = "%s   ·   %s" % [mid, status]
	_feedback.remove_theme_color_override("font_color")
	_feedback.text = "本局运行 / Active this run   %d / %d" % [active, MODULES.size()] if playing else "尚未出征 / No active run"
