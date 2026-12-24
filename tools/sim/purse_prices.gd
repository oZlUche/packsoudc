## PURSE-01：每样东西在集市卖多少、买多少、几级集市的固定摊上有货，给 [code]purse_sim.py[/code] 用
##   godot --headless --path . --script res://tools/sim/purse_prices.gd -- <输出 json>
extends SceneTree


func _init() -> void:
	_main.call_deferred()


func _main() -> void:
	var items := TestSupport.load_content("free_mode").items
	var rules := Market.load_rules()
	var out := {}
	for id in items.ids(true):
		var d := items.get_def(id)
		out[String(id)] = {"sell": MetaState.sell_price_of(ItemInstance.create(d)), "buy": Market.price_of(rules, d), "level": 0}
	for lv: int in [3, 2, 1]:
		for st in Market.stalls():
			for id in Market.catalogue(rules, items, st, lv):
				out[String(id)]["level"] = lv
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string(JSON.stringify(out))
	f.close()
	quit()
