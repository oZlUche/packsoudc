## QA-Faithless-Scout (L1-09 card faces, after #1545 / #1579 / #1583): every wired own card of Andreus shows art in its medallion
## and says Passive / Active under its name, in both languages. Before, First Strike (01P1) and Feint (01S4) had an empty circle
extends RefCounted

const KINDS := {"01P1": ["常驻", "Passive"], "01P2": ["常驻", "Passive"], "01S2": ["主动", "Active"], "01S4": ["主动", "Active"]}


static func frame_prep_card_faces(t: TestCase, _root: Window) -> void:
	t.begin("QA-Faithless-Scout L1-09 · 专属牌面：先手准备、谈判、讨个价、假退的圆章都有图，名字下写常驻 / 主动；中英两语")
	t.eq(P07FaithlessRun.WIRED, ["01P1", "01P2", "01S2", "01S4"] as Array[String], "这条分支接好的四张专属牌")
	var lang := UiText.lang
	for l in ["zh", "en"]:
		UiText.lang = l
		for cid in P07FaithlessRun.WIRED:
			var card := P07FaithlessRunCards.make(cid, func() -> void: pass)
			var icon := card.find_child("Icon", true, false) as TextureRect
			var kind := card.find_child("Kind", true, false) as Label
			var want: Array = KINDS.get(cid, ["?", "?"])
			t.eq([icon != null and icon.texture != null, kind.text if kind != null else ""], [true, want[0] if l == "zh" else want[1]],
				"%s %s：圆章有图，写%s" % [l, cid, want[0]])
			t.eq(icon.mouse_filter if icon != null else -1, Control.MOUSE_FILTER_IGNORE, "%s %s：图不接鼠标（点牌照常）" % [l, cid])
			card.free()
	UiText.lang = lang
