## MOD-402：通用提示的单复数选键与语言回退。0 / 1 / 2 / 负数，缺单数键、缺英文、空串、两种都缺；整数单占位模板实填，其余只核参数个数。
## 切语言只在子进程里做（OS.execute 起 tools/mod_402_probe.gd），本进程 UiText.lang、共享表、用户设置都不动；同一子进程切回原语言再取一遍比残留。
extends RefCounted

const M := preload("res://core/run/mod_402/mod402_count_forms.gd")


static func run_specs(t: TestCase) -> void:
	t.begin("MOD-402 · 占位计数：% 类型字母与 {名字} 分开数")
	t.eq(M.specs("%d 件"), ["d"], "一个整数")
	t.eq(M.specs("%s · %d · %d%%"), ["s", "d", "d"], "%% 不算")
	t.eq(M.specs("+{pct}%，下一次"), [], "{名字} 模板里的 % 是字面")
	t.eq(M.named("+{pct}%，{dmg}% 与 {pct}"), ["pct", "dmg"], "具名占位去重按出现序")
	t.check(M.numeric_one("%d 页") and not M.numeric_one("%d · %d") and not M.numeric_one("%s"), "只有单个 %d 算能实填")


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-402 · 选键：只有 n == 1 且有 _one 才换键（不分语言）")
	var want := {0: "unit.item", 1: "unit.item_one", 2: "unit.item", -1: "unit.item"}
	for n in want:
		t.eq(M.own_key_for(UiText.TEXT, "unit.item", n), want[n], "n = %d" % n)
		t.eq(UiText.key_for("unit.item", n), want[n], "原 key_for n = %d" % n)
	var fake := {"a": 1, "b": 1, "b_one": 1}
	t.eq(M.own_key_for(fake, "a", 1), "a", "缺单数键：n = 1 也用原键")
	t.eq(M.own_key_for(fake, "b", 1), "b_one", "有单数键")
	t.eq(M.own_key_for(fake, "zzz", 1), "zzz", "键本身也没有：原样")
	t.eq(UiText.key_for("meta.sold", 1), "meta.sold_one", "名字恰好以 _one 结尾的键会被当成单数")
	t.eq(UiText.tn("meta.sold", 2), "meta.sold", "而 n 不是 1 时没有基键，原样返回键名")
	for key in M.BASES:
		t.check(UiText.TEXT.has(key) and UiText.TEXT.has(key + "_one"), "%s：单复数两条都在" % key)


static func run_fill(t: TestCase) -> void:
	t.begin("MOD-402 · 取值与填值（本进程只读表，按指定语言算期望）")
	var en := {0: "0 items", 1: "1 item", 2: "2 items", -1: "-1 items"}
	for n in en:
		t.eq(M.expect("unit.item", n, "en").filled, en[n], "英文 n = %d" % n)
		t.eq(M.expect("unit.item", n, "zh").filled, "%d 件" % n, "中文 n = %d" % n)
	t.eq(M.expect("unit.page", 1, "en").filled, "1 page", "1 page")
	t.eq(M.expect("records.col_steps", 1, "en").filled, "1 step", "1 step")
	t.eq(M.expect("unit.item", 2, "fr").template, "%d 件", "没有的语言回中文")
	var multi := M.expect("map.row_items", 2, "en")
	t.check(not multi.numeric, "多占位模板不实填")
	t.eq(multi.specs, ["d", "d", "s"], "只核参数：%d %d %s")
	for key in M.BASES:
		for lang in ["zh", "en"]:
			t.eq(M.expect(key, 1, lang).specs, M.expect(key, 2, lang).specs, "%s %s：单复数参数一样" % [key, lang])


static func run_pick(t: TestCase) -> void:
	t.begin("MOD-402 · 语言回退（独立）：当前语言 → 中文 → 原键；空串不回退")
	var cases := [["齐全", "中", "E"], ["缺英文", "中", "中"], ["缺中文", "<缺>", "E"], ["英文空串", "中", ""], ["中文空串", "", "E"],
		["两种都缺", "<缺>", "<缺>"], ["不是表", "plain", "plain"], ["空", "<缺>", "<缺>"]]
	for i in cases.size():
		t.eq(M.SYNTH[i][0], cases[i][0], "顺序")
		t.eq(M.own_pick(M.SYNTH[i][1], "zh", "<缺>"), cases[i][1], "%s · zh" % cases[i][0])
		t.eq(M.own_pick(M.SYNTH[i][1], "en", "<缺>"), cases[i][2], "%s · en" % cases[i][0])
		t.eq(M.own_pick(M.SYNTH[i][1], "fr", "<缺>"), cases[i][1], "%s · 没有的语言 = zh" % cases[i][0])


static func run_isolated(t: TestCase) -> void:
	t.begin("MOD-402 · 子进程切语言：原实现与独立一致；切回原语言再取一遍无残留；本进程语言不动")
	var keep := UiText.lang
	for seq in [["zh", "en", "fr", "zh"], ["en", "zh", "en"]]:
		var r := M.run_isolated(seq)
		t.eq(r.code, 0, "%s：子进程退出 0" % str(seq))
		t.eq((r.rounds as Array).size(), seq.size(), "每种语言一轮")
		t.eq(r.start, "zh", "子进程起始语言 = 默认 zh（不读用户设置）")
		t.eq(r.end, seq[-1], "子进程结束在最后一种")
		for rd in r.rounds:
			var bad := M.diff_round(rd)
			t.eq(bad, [], "%s 轮：选键、模板、填值、回退都与独立一致" % rd.lang)
		t.eq(r.rounds[0].rows, r.rounds[-1].rows, "%s：切走再切回，与第一轮逐行相同" % seq[0])
		t.eq(r.rounds[0].synth, r.rounds[-1].synth, "回退表也相同")
		t.ne(r.rounds[0].rows, r.rounds[1].rows, "中间那轮确实换了语言")
	t.eq(UiText.lang, keep, "本进程语言没动")


static func run_audit(t: TestCase) -> void:
	t.begin("MOD-402 · 共享表体检（只读）")
	var size0 := UiText.TEXT.size()
	var a := M.audit(UiText.TEXT)
	t.eq(a.orphan_one, ["bag.displaced_one", "meta.sold_one", "setup.roster_one", "tip.cycle_one"], "四条以 _one 结尾但没有基键")
	t.eq(a.missing_en, [], "不缺英文")
	t.eq(a.missing_zh, [], "不缺中文")
	t.eq(a.not_dict, [], "全是双语小表")
	t.eq(a.empty, ["forge.missing_sep.zh", "tip.adj_and_sep.zh", "tip.bracket_sep.zh"], "三条中文分隔符是空串（取到空串，不回退）")
	t.eq(a.spec_lang, [], "中英占位一致")
	t.eq(a.spec_one, [], "单复数占位一致")
	t.eq(UiText.TEXT.size(), size0, "表没动")
