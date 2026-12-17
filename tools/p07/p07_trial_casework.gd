## P07-T27 the fewest Case the Mark for a 90% second hand (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_casework.gd -- --table
##                                                                               <- A1's tables (markdown) on stdout
## Every row is a run of the trial on L2-15's E1 pool (its batch, its seed): first hand, the first offered thing, the
## second hand confirmed. Exit 0 = the tables were written, and the item uid counter, the global random stream and every
## file under user:// (logs and caches left out) are as before.
extends CliTool

const T := preload("res://core/run/faith/p07_trial_casework.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const PT := preload("res://tools/p07/p07_theft_pool.gd")

const SEED := 20261227


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	if not opts.has("table"):
		print("--table only (A1)")
		finish(1)
		return
	var files := PT.user_files()
	var uid0 := ItemInstance._next_uid
	seed(SEED)
	var want := randi()
	seed(SEED)
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := PT.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func table() -> String:
	var out: Array[String] = []
	out.append("目标：%s；同一敌人 E1、同一批次、同一种子 %d，3 次机会，无眼力、无标记。\n" % [T.text("goal"), T.base_seed()])
	for sample in [T.S_INSIGHT, T.S_PLAIN]:
		out.append("### 样本 %s（%s）\n" % [sample, "目标有洞察" if T.insight_of(sample) else "目标无洞察，对照"])
		out.append("| 踩点 | 第一手 | 第一件 | 第二手报价 | 回执成功率 | 偷到 | 余量 | 判定 |")
		out.append("|---:|---:|---|---:|---:|---|---:|---|")
		for n in T.MAX_CASE + 1:
			var p := T.plan(sample, n)
			var s: Dictionary = p["state"]
			out.append("| %d | %d%% | %s | %d%% | %d%% | %s | %d | %s |" % [n, H.pct(1, n, T.insight_of(sample)),
				T.item_name(s, String(p["first"])), p["quote"], p["pct"], "是" if p["hit"] else "否（照扣 1）", p["left"],
				T.gap_text(s)])
		out.append("")
	var short: Dictionary = T.plan(T.S_INSIGHT, 1)["state"]
	var spent: Dictionary = T.plan(T.S_INSIGHT, 3)["state"]
	out.append("提示（1 份踩点时）：一 %s；二 %s\n" % [T.hint(short, 1), T.hint(short, 2)])
	out.append("提示（3 份踩点时）：一 %s；二 %s\n" % [T.hint(spent, 1), T.hint(spent, 2)])
	out.append("最少份数：有洞察 %d，无洞察 %s（最高 %d%%）" % [T.fewest(true), "无" if T.fewest(false) < 0 else str(T.fewest(false)),
		H.pct(2, T.MAX_CASE, false)])
	return "\n".join(out)
