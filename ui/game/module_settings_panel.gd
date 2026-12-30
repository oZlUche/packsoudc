## 仅在开发设置中创建。开关表示跨存档的偏好，状态文字表示当前局实际提供的能力。
extends VBoxContainer

const MODULES := {
	&"safe": ["撤离点托付 / Safekeeping", "暂停收件。已托付物品战败也能带回。", "Pause new deposits. Entrusted items still return to base on defeat."],
	&"node_storage": ["节点暂存 / Ground storage", "暂停存取地面物品，已存物品留在原处。", "Pause ground storage and retrieval. Stored items stay at their original nodes."],
	&"crafting": ["局内合成 / Crafting", "仅影响双道具合成，不影响锻造。", "Toggle two-item recipes during a run. Forging is unaffected."],
	&"belt": ["腰带技能 / Belt skills", "暂停领取和使用，保留剩余次数。", "Pause grants and use of belt skills. Keep remaining charges."],
	&"countdown": ["出征倒计时 / Run timer", "暂停超时判负和定时关闭出口，其他机制照常计步。", "Freeze the time limit and timed exit closures. Other action counters continue."],
	&"erosion": ["地图侵蚀 / Map erosion", "暂停侵蚀、预警和伤害，不补算步数。", "Freeze erosion, warnings and damage. Paused actions never count toward the next wave."],
	&"hunters": ["猎手追击 / Hunters", "暂停猎手出现、移动和遭遇，保留位置。普通敌人不受影响。", "Freeze hunter spawns, movement and encounters. Keep positions. Regular enemies remain."],
	&"commission": ["局内委托 / Commissions", "暂停进度记录、查验和交信，保留已有记录。", "Pause new progress, inspections and letter deliveries. Completed records are kept."],
	&"growth": ["自然生长 / Item growth", "暂停按步生长和扎根。胜利加点由军功开关控制。", "Pause growth and rooting per action. Victory points use the Honors switch."],
	&"honor": ["胜利军功 / Honors", "胜利不再加点，保留军功和阶级。", "Stop awarding points for wins. Medals keep their points and ranks."],
	&"wear": ["耐久消耗 / Item wear", "战后供给品不再扣次，已用次数不返还。", "Stop post-battle charge loss on supplies. Spent charges stay spent."],
	&"level": ["局内升级 / Leveling", "暂停获取经验、升级选牌和祷告，保留等级和已选牌。", "Pause XP gains, card picks and prayers. Keep levels and chosen cards."],
	&"buff": ["地图增益 / Map buffs", "暂停地图增益及计时，不影响局外加成。", "Suspend map buffs and their timers. Base bonuses remain active."],
	&"altar": ["神坛与赐福 / Altars", "暂停献祭、赐福和神坛信仰效果，保留所选信仰。", "Pause offerings, blessings and altar perks. Keep the selected faith."],
	&"meal": ["食堂餐 / Canteen meal", "暂停餐食加成和饱腹消耗。局内进食单独设置。", "Freeze pre-run meal bonuses and satiety. Eating items uses a separate switch."],
	&"food": ["局内进食 / Eating items", "暂停进食，冻结食物效果和剩余步数。", "Pause eating during a run. Freeze active food effects and their remaining duration."],
	&"garden": ["田地与野炊 / Gardening", "暂停田地、种子和料理功能。保留作物和所携物品，停止生长。", "Pause the gardener's fields, seeds and dishes. Everything planted or carried is kept and stops growing."],
	&"kits": ["局内器具 / Kits", "停用餐套、封蜡秤和四件赶路器具。保留使用记录、封价和标记。", "Pause sleeves, seals and the four travel tools. Used charges, sealed prices and map marks are kept."],
	&"field_bags": ["行路背包 / Field bags", "暂停计步和背包功能，保留步数和使用记录。", "Pause their step counts and uses. Steps walked and uses spent are kept."],
	&"pack_bags": ["炼金、无底、日志、救援背包 / Utility packs", "停用这四种背包的功能，保留步数、折叠材料和使用记录。", "Pause these four packs. Steps walked, folded materials and uses spent are kept."],
	&"trade_kits": ["猎获与作物交换 / Trading kits", "停用分猎包、接穗剪和育苗匣，保留步数、使用记录和标记。", "Pause the share pack, graft shears and seedling case. Steps walked, uses spent and marks are kept."],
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
	var hint := UiTheme.make_wrapped("所有存档共用，修改后立即生效并保存。仍受章节和难度限制。\nShared across saves. Changes apply and save immediately. Availability depends on chapter and difficulty.", 14, UiPalette.FG, 320)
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
			status = "设置无效，按关闭处理 / Bad value, off"     # MOD-04：不暗开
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
