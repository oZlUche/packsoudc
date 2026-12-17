## P07-T21 steal two, slip away, keep one (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_ledger.gd -- --table
##                                                                                <- A1's tables (markdown) on stdout
## The trial is pure: every row is a run of the trial on a sample, through L2-14's ledger and cards, with fixed landing
## inputs; nothing rolls. Exit 0 = the tables were written and the item uid counter, the global random stream and every
## file under user:// (logs and caches left out) are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_ledger.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const LT := preload("res://tools/p07/p07_action_ledger.gd")

const SEED := 20261221
const UP_TEXT := {"other": "其他牌（轻步）", "keep": "留一手", "skip": "跳过"}
const TAG_TEXT := {"ambush": "偷袭开战", "fight": "开战", "won": "构造胜利", "pick:keep": "选留一手", "pick:light_step": "选轻步",
	"skip_up": "跳过升级", "rest": "休息", "skip_rest": "跳过休息", "enter": "遇第二个敌人", "steal": "偷取",
	"take": "取物", "tidy": "整理回页", "slip": "付费溜走", "free": "免费逃跑", "drop": "丢下", "rechallenge": "再次挑战",
	"new_trip": "新的一趟"}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var files := LT.user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	if opts.has("table"):
		print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := LT.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func names(keys: Array, sep: String = "、") -> String:
	var out: PackedStringArray = []
	for k in keys:
		out.append("%s（%s）" % [T.item_name(String(k)), k])
	return sep.join(out)


static func lr(c: Vector2i) -> String:
	return "%d/%d" % [c.x, c.y]


static func table() -> String:
	var out: Array[String] = []
	for sample in [T.S_BASE, T.S_ORDER]:
		out.append("### 样本 %s（第二敌：%s）\n" % [sample, names(T.SAMPLES[sample]["items"], " → ")])
		out.append("| 升级与休息 | 到第二敌前 | 取完两件 | 保证溜走后 | 带走 | 判定 |")
		out.append("|---|---|---|---|---|---|")
		for r in T.table(sample):
			var after := lr(r["after"]) if String(r["how"]) == L.A_SLIP else "余量不足，仍在原页"
			out.append("| %s，%s | %s | %s | %s | %s | %s |" % [UP_TEXT[r["up"]], "休息" if r["rest"] else "跳过休息",
				lr(r["before"]), lr(r["after_two"]), after, names(r["held"]), r["gap_text"]])
		out.append("")
	out.append("### 逐步对照（同一首战：原样 其他牌+休息 / 所选 留一手+休息）\n")
	for pair in [[T.K_OTHER, "原样"], [T.K_KEEP, "所选"]]:
		var s: Dictionary = T.plan(T.S_BASE, String(pair[0]), true)["state"]
		out.append("**%s**\n" % pair[1])
		out.append("| # | 步骤 | 遭遇 | 手序 | 本次消耗 | 余量/上限 | 物品 |")
		out.append("|---:|---|---:|---:|---:|---|---|")
		var i := 0
		for row in s["steps"]:
			i += 1
			out.append("| %d | %s | %d | %s | %d | %d/%d | %s |" % [i, TAG_TEXT.get(row["tag"], row["tag"]), row["enc"],
				str(row["hand"]) if int(row["hand"]) > 0 else "", row["cost"], row["left"], row["cap"], T.item_name(row["item"]) if row["item"] != "" else ""])
		var j := T.judge(s)
		out.append("\n判定：%s；提示一：%s；提示二：%s\n" % [T.gap_text(s), T.hint(s, 1), T.hint(s, 2)])
		if bool(j["met"]):
			out.append("（达标后无提示）\n")
	out.append("### 反例（留一手+休息起步）\n")
	out.append("| 做法 | 带走 | 离场 | 余量 | 判定 |")
	out.append("|---|---|---|---|---|")
	var start: Dictionary = T.rest(T.pick(T.fresh(), C.C_KEEP)["state"])["state"]
	var one: Dictionary = T.confirm(T.tidy(T.take(T.confirm(start, L.A_STEAL)["state"])["state"])["state"], L.A_SLIP)["state"]
	var both: Dictionary = start
	for _i in 2:
		both = T.tidy(T.take(T.confirm(both, L.A_STEAL)["state"])["state"])["state"]
	var drop: Dictionary = T.confirm(T.drop(both, "silver_nugget")["state"], L.A_SLIP)["state"]
	var free: Dictionary = T.confirm(start, L.A_FREE)["state"]
	var fight: Dictionary = T.confirm(both, L.A_FIGHT)["state"]
	for c in [["只拿一件就溜走", one], ["拿两件丢一件再溜走", drop], ["一件不偷免费逃跑", free], ["拿两件后迎战", fight]]:
		var s: Dictionary = c[1]
		var j := T.judge(s)
		out.append("| %s | %s | %s | %s | %s |" % [c[0], names(j["held"]), TAG_TEXT.get(j["how"], j["how"]), lr(T.chances(s)), T.gap_text(s)])
	return "\n".join(out)
