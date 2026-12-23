## P05-1 动手前：把现有（P04）词条生成的随机序列存成金标准，P05 改了规则表结构以后用它核对「同一来源、同一种子 → 同一组词条」不变。
## 覆盖 P04 词条清单里的每一件 × 一批派生种子（局种 1～6 × 节点 0～4 × 提交 0～1 × 序号 0～1）。
##
## 用法：godot --headless --path . --script res://tools/p05/affix_golden.gd -- <输出 jsonl 路径>
## 退出码：0 写好；2 写不了
extends SceneTree


func _init() -> void:
	call_deferred("_main")


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		printerr("用法：-- <输出 jsonl 路径>")
		quit(2)
		return
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var r := ItemAffixes.rules()
	var ids: Array = (r.get("items", {}) as Dictionary).keys()
	ids.sort()
	var rows: Array = []
	for id in ids:
		var def := c.items.get_def(StringName(String(id)))
		if def == null:
			continue
		for run_seed in range(1, 7):
			for node in range(0, 5):
				for commit in range(0, 2):
					for idx in range(0, 2):
						var s := ItemAffixes.seed_of(run_seed, "search", node, commit, idx)
						rows.append({"item": String(id), "seed": [run_seed, node, commit, idx], "affixes": ItemAffixes.roll(def, s, "search", c.items)})
	# 一行一条（JSON Lines），第一行是说明
	var f := FileAccess.open(args[0], FileAccess.WRITE)
	if f == null:
		printerr("写不了 %s" % args[0])
		quit(2)
		return
	f.store_line(JSON.stringify({"note": "P05-1 动手前 ItemAffixes.roll 的输出（来源 search），由 tools/p05/affix_golden.gd 生成", "rules_version": ItemAffixes.RULES_VERSION}))
	for row in rows:
		f.store_line(JSON.stringify(row))
	f.close()
	print("P05 金标准 完成：%d 件 × 120 个种子 = %d 行 → %s" % [ids.size(), rows.size(), args[0]])
	quit(0)
