## MOD-216：单件锁定与同类批量锁定对照（真实 MetaState 仓库；原 ItemActions.lock / lock_same 对照）。
##
##     godot --headless --path . --script res://tools/mod_216_lock_selection.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_216_lock.gd")
const P := preload("res://core/run/mod_216/mod216_lock.gd")


func _state(items: Array) -> String:
	return " ".join(items.map(func(i: ItemInstance) -> String: return "%d%s%s" % [i.uid, "锁" if i.is_locked_by_player() else "开", "钉" if i.is_pinned() else ""]))


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._c()
	var tw := T._twin_names(c)
	var out: Array[String] = ["# MOD-216 单件锁定与同类批量锁定（本层 look / confirm vs 原 ItemActions，同样两份仓库）", "",
		"仓库里三把 knife（UID 1..3）；「锁 / 开 / 钉」= 玩家锁、没锁、钉住。同名不同定义对照件：%s / %s（%s）。" % [tw[0], tw[1], "显示名相同" if bool(tw[2]) else "没找到同名，用另一定义"], "",
		"| 情形 | 起始 | 本层结果 | 本层之后 | 原入口之后 | 与原 |", "|---|---|---|---|---|---|"]
	var cfg := Mod216Config.from({})
	var cases := [["单件锁 #1", "one", [], []], ["同类：混合（#2 锁着）", "same", [1], []], ["同类：全锁 → 全解", "same", [0, 1, 2], []],
		["同类：#3 钉住", "same", [], [2]], ["单件：再点旧单（连续点击）", "again", [], []]]
	for cs in cases:
		var pa := T._meta(c, 3)
		var pb := T._meta(c, 3)
		for i in cs[2]:
			(pa[1][i] as ItemInstance).set_locked(true)
			(pb[1][i] as ItemInstance).set_locked(true)
		for i in cs[3]:
			(pa[1][i] as ItemInstance).set_pinned(true)
			(pb[1][i] as ItemInstance).set_pinned(true)
		var start := _state(pa[1])
		var book := P.new_book()
		var r: Dictionary
		if String(cs[1]) == "same":
			r = P.confirm((pa[0] as MetaState).warehouse, cfg, book, P.look_same(pa[1][0], (pa[0] as MetaState).warehouse, cfg), "x")
			ItemActions.lock_same(pb[1][0], (pb[0] as MetaState).warehouse).run.call()
		else:
			var lk := P.look_one(pa[1][0], (pa[0] as MetaState).warehouse)
			r = P.confirm((pa[0] as MetaState).warehouse, cfg, book, lk, "x")
			ItemActions.lock(pb[1][0], (pb[0] as MetaState).warehouse).run.call()
			if String(cs[1]) == "again":
				r = P.confirm((pa[0] as MetaState).warehouse, cfg, book, lk, "y")
				ItemActions.lock(pb[1][0], (pb[0] as MetaState).warehouse).run.call()
		out.append("| %s | %s | %s | %s | %s | %s |" % [cs[0], start, String(r["why"]) if String(r["why"]) != "" else "改 %s" % str(r["receipt"]["uids"]),
			_state(pa[1]), _state(pb[1]), "一样" if T._locks(pa[0]) == T._locks(pb[0]) else "不同"])
	out.append_array(["", "「不同」两格：钉住的随身之物原 lock_same 也会被锁（原 pinned_guard 只灰悬停的那件），本层跳过；原入口是「点一下翻一下」，旧单第二下会翻回解锁，本层按单子写死的目标，旧单重报拒、不反向解锁。"])
	var text := "\n".join(out) + "\n"
	if path != "":
		FileAccess.open(path, FileAccess.WRITE).store_string(text)
	print(text)
	quit(0)
