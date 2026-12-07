## 458 探针：背包里食物的悬浮窗（带按钮，和 [method InventoryPanel.board_actions] 同样的顺序：放到地上 → 锁定 → 吃 / 烤），并排截一张。
##     xvfb-run -a godot --rendering-driver opengl3 --script res://tools/probe_food_tip.gd -- <输出.png> <道具 id...>
## 篝火边（休息点）的生肉多【烤】【全部烤】；这里生肉按篝火边画
extends CliTool
const InvPanel := preload("res://ui/game/inventory_panel.gd")
var _f := 0
var _out := ""
var _tips: Array = []

func run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	var ids: Array = a.slice(1)
	UiTheme.install()
	GameDirector.fades_allowed = false
	var bg := ColorRect.new()
	bg.color = Color("2e2a24")
	bg.size = Vector2(1840, 900)
	root.add_child(bg)
	var board := GridInventory.new(Vector2i(6, 6))
	var i := 0
	var none := func() -> void: pass
	for id in ids:
		var def: ItemDef = load("res://data/items/%s.tres" % id)
		var inst := ItemInstance.create(def)
		board.try_add(inst, true)
		var host := HoverTip.new()
		host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.add_child(host)
		host.show_item(ItemTooltip.describe_full(inst), Vector2(20 + (i % 2) * 470, 20 + floori(i / 2.0) * 470), Rect2(), def)
		host.set_process(false)
		var acts: Array = [ItemActions.make(&"quick", UiText.t("act.drop"), none, true), ItemActions.lock(inst, board)]
		if FoodModule.is_edible(def):
			var eat := ItemActions.make(&"eat_food", UiText.t("act.eat_food"), none)
			eat.reason = UiText.t("food.eat_tip") % FoodModule.steps_of(def)
			acts.append(eat)
		if Roast.is_raw_meat(def):
			acts.append(ItemActions.make(&"roast", UiText.t("act.roast"), none))
			acts.append(ItemActions.make(&"roast_all", UiText.t("act.roast_all"), none))
		if InvPanel.can_bench(inst):
			acts.append(ItemActions.bench(inst, board))
		host.set_actions(acts)
		_tips.append(host)
		i += 1

func tick(_d: float) -> bool:
	_f += 1
	if _f == 10:
		root.get_viewport().get_texture().get_image().save_png(_out)
		finish(0)
		return true
	return false
