## MOD-394（QA-Entrust-Coverage 请检验线按原分工去重后分别派修）：付费撤离余额不足的提示把金额标记放在括号里，
## 纯文本去掉标记后剩「（）」「()」。修：标记移到句末、空格隔开、不加括号；金币控件照旧显示实际费用。
## 中英 × 余额 0 / 50（费用 50）：纯文本、标签无空括号无残留标记；拒绝后可再访，补足后只扣一次
extends RefCounted

const T := preload("res://tests/run/test_entrust_event_338.gd")
const PREFIX := "qa_mod394"


static func _clean(text: String) -> bool:
	return not text.contains("（）") and not text.contains("()") and not text.contains("[") and not text.contains("]") and not text.contains("（") and not text.contains("(")


static func run_extract_fee_text(t: TestCase) -> void:
	t.begin("MOD-394 · 中英付费撤离余额不足：提示无空括号、无残留标记，金币控件显示费用；拒绝可再访，足额只扣一次")
	var c := T.NodeScreens._content()
	var kit: LoadoutDef = T.NodeScreens._kit(c)
	var old_lang := UiText.lang
	for lang in ["zh", "en"]:
		for cover in [false, true]:
			var tag := "%s · 余额%s" % [lang, "足" if cover else " 0"]
			var f: GameFlow = T.Support.flow(c, "%s_%s_%s" % [PREFIX, lang, str(cover)])
			var run := f.begin(c.chapter, kit, 1)
			f.pick_spawn(run.map.entry_ids[0])
			UiText.lang = lang
			var n: MapNode = T.Safe.extract_node(run, false)
			t.check(n != null, "%s：有付费撤离点" % tag)
			if n == null:
				run.dispose()
				continue
			var fee := PaidExtracts.fee_of(n)
			t.eq(fee, 50, "%s：费用 50" % tag)
			run.wallet.balance = fee if cover else 0
			var lines: Array = []
			run.events.event_resolved.connect(func(_n, _o, d: Dictionary) -> void: lines.append_array(d.get("log", [])))
			t.check(T._walk_onto(f, run, n), "%s：走上撤离点" % tag)
			t.eq(run.events.pending_event().id, &"extract_default", "%s：弹撤离事件" % tag)
			t.check(f.choose_event(0), "%s：选撤离" % tag)
			if cover:
				t.eq([run.wallet.balance, run.is_over()], [0, true], "%s：足额撤离，扣一次 50" % tag)
				t.eq(lines.filter(func(l) -> bool: return CoinShort.strip(String(l)) == CoinShort.strip(UiText.t("node.extract_unaffordable") % CoinShort.coin(fee))).size(), 0, "%s：足额不出付不起提示" % tag)
			else:
				t.eq([run.wallet.balance, run.is_over(), bool(n.content.get("revisit_event", false))], [0, false, true], "%s：拒绝，不扣钱、不结束、可再访" % tag)
				t.eq(lines.size(), 1, "%s：一条提示" % tag)
				var line := String(lines[0]) if not lines.is_empty() else ""
				var plain := CoinShort.strip(line)
				var roll := NoticeScroll.make(line)
				var label := roll.label().text
				var coin: CoinLabel = roll.coin()
				t.check(_clean(plain), "%s：纯文本无括号、无残留标记：%s" % [tag, plain])
				t.check(_clean(label), "%s：标签无括号、无残留标记：%s" % [tag, label])
				t.eq(label, plain, "%s：标签 = 纯文本" % tag)
				t.check(coin != null and int(coin.amount) == fee, "%s：独立金币控件显示 50" % tag)
				t.check(line.ends_with(" " + CoinShort.coin(fee)), "%s：金额标记在句末、空格隔开" % tag)
				t.check(plain.ends_with("。") if lang == "zh" else plain.ends_with("."), "%s：纯文本以原句收尾" % tag)
				roll.free()
				# 补足后再走上去：再弹、撤离、只扣一次
				run.wallet.balance = fee
				t.check(T._walk_onto(f, run, n), "%s：补足后再走上撤离点" % tag)
				t.eq(run.events.pending_event().id, &"extract_default", "%s：再访再弹撤离" % tag)
				t.check(f.choose_event(0), "%s：再选撤离" % tag)
				t.eq([run.wallet.balance, run.is_over()], [0, true], "%s：补足后撤离，只扣一次 50" % tag)
			run.dispose()
			T.Support.cleanup("%s_%s_%s" % [PREFIX, lang, str(cover)])
	UiText.lang = old_lang
