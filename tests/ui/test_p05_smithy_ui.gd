## P05-3 白绿：铁匠铺卷轴接标准制作 —— 清单里的配方多一行做法键（补缺 / 尘制 / 真料 / 混料），两边分开报价；
## 补缺是原来的「仅补缺料」（默认，行为不变）；尘制不暗扣仓库真料；真料按价值最低补满；清单外的配方没有这一行；中英文、三档字号键不截字
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


static func _ready(f: GameFlow) -> void:
	f.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 0, "smithy": 0}
	f.derive_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000


static func _count(f: GameFlow, id: StringName) -> int:
	return f.meta.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == id).size()


static func frame_standard_modes(t: TestCase, root: Window) -> void:
	t.begin("P05-3 · 铁匠铺：清单里的配方有做法键，补缺默认不变；尘制不扣真料、扣尘；真料扣真料；清单外没有这一行")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	_ready(f)
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	var rec := SmithRecipeDef.find(f.smith_recipes, &"smith_shortsword")
	t.check(StandardCraft.listed(rec, f.items), "短剑在白档清单里")
	p.open_recipe(&"smith_shortsword")
	var sc: ForgeDrawer = p.drawer()
	t.check(sc.options.mode_key("") != null and sc.options.mode_key("").is_visible_in_tree(), "清单里的配方：做法键这一行露出来")
	t.check(sc.options.mode_key("").button_pressed and p.craft_mode() == "", "默认按下「补缺」（原来的仅补缺料）")
	t.check(not sc.options.notice_label().visible, "补缺不写标准制作说明")
	for id in [&"iron_ore", &"iron_ore", &"hardwood_plank"]:
		f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(id), 0), true)
	f.meta.dust = 0
	sc.options.mode_key(StandardCraft.MODE_DUST).pressed.emit()
	t.eq(p.craft_mode(), StandardCraft.MODE_DUST, "点「尘制」：换成尘制")
	t.check(sc.options.mode_key(StandardCraft.MODE_DUST).button_pressed and not sc.options.mode_key("").button_pressed, "按下的键跟着换")
	t.check(sc.forge_key.disabled and sc.options.notice_label().visible and sc.options.notice_label().text != "", "没尘：打造灰着，说明写原因（%s）" % sc.options.notice_label().text)
	var need := int(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_DUST, f.items)["dust_cost"])
	f.meta.dust = need + 5
	p.rebuild()
	t.check(not sc.forge_key.disabled, "尘够了：能按")
	t.eq(sc.options.notice_label().text, UiText.t("craft.dust_std"), "说明：尘制是标准版")
	t.eq(sc.material_lines(), ["0+1 / 1", "0+2 / 2"] as Array[String], "素材格：真料一件不用，全是尘补")
	p.forge(&"smith_shortsword")
	t.eq(_count(f, &"shortsword"), 1, "尘制出一把短剑")
	t.eq([_count(f, &"iron_ore"), _count(f, &"hardwood_plank")], [2, 1], "仓库里的真料一件没动")
	t.eq([f.meta.dust, f.meta.funds], [5, 1000 - rec.funds], "扣了尘和工钱")
	sc.options.mode_key(StandardCraft.MODE_REAL).pressed.emit()
	t.eq(sc.material_lines(), ["1 / 1", "2 / 2"] as Array[String], "真料：素材格是会扣的真料")
	t.check(sc.options.notice_label().text != "" and not sc.forge_key.disabled, "真料：说明一行（%s），能按" % sc.options.notice_label().text)
	p.forge(&"smith_shortsword")
	t.eq([_count(f, &"shortsword"), _count(f, &"iron_ore"), _count(f, &"hardwood_plank")], [2, 0, 0], "真料造出第二把，真料扣光")
	t.eq(f.meta.dust, 5, "真料不扣尘")
	sc.options.mode_key("").pressed.emit()
	t.eq(p.craft_mode(), "", "点回「补缺」")
	t.eq(sc.material_lines(), ["0 / 1", "0 / 2"] as Array[String], "补缺照原来：有几 / 要几")
	p.show_group("bow")
	for r in f.smith_recipes:
		var rd := r as SmithRecipeDef
		if rd.group == "bow" and not StandardCraft.listed(rd, f.items):
			p.open_recipe(rd.id)
			t.check(not sc.options.mode_key("").is_visible_in_tree(), "清单外的 %s：没有做法键" % rd.id)
			break
	t.eq(Bare.audit(s, "p05smithy"), [] as Array[String], "没有裸字")
	s.queue_free()
	W178._cleanup()


static func frame_mode_keys_fit(t: TestCase, root: Window) -> void:
	t.begin("P05-3 · 做法键中英文、小中大三档字号都不截字，说明一行在卷轴里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			ItemInstance.reset_uid_counter()
			var f := W178._flow()
			_ready(f)
			var s: Control = W178._screen(f, root)
			s.show_tab("smithy")
			var p = s.smithy_panel()
			p.open_recipe(&"smith_shortsword")
			p.pick_mode(StandardCraft.MODE_REAL)
			var sc: ForgeDrawer = p.drawer()
			for m in ["", StandardCraft.MODE_DUST, StandardCraft.MODE_REAL, StandardCraft.MODE_MIXED]:
				var key := sc.options.mode_key(m)
				var font := key.get_theme_font("font")
				var w := font.get_string_size(key.text, HORIZONTAL_ALIGNMENT_LEFT, -1, key.get_theme_font_size("font_size")).x
				t.check(w <= key.size.x, "%s %s「%s」：字宽 %.0f ≤ 键宽 %.0f" % [lang, tier, key.text, w, key.size.x])
			var lab := sc.options.notice_label()
			var rect := lab.get_global_rect()
			t.check(sc.get_global_rect().encloses(rect), "%s %s：说明一行在卷轴里（%s）" % [lang, tier, lab.text])
			s.queue_free()
			W178._cleanup()
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)


## 仓库里每件的 uid → [定义, 格位, 旋转]（撤回后核对原物原位）
static func _layout(f: GameFlow) -> Dictionary:
	var out := {}
	for v in f.meta.warehouse.items():
		var i := v as ItemInstance
		out[i.uid] = [String(i.def.id), i.origin, i.rotation, f.meta.warehouse.page_of(i.uid)]
	return out


static func _state(f: GameFlow) -> Array:
	return [f.meta.funds, f.meta.dust, f.meta.craft_ops, f.meta.forged_recipes.duplicate(), f.meta.codex.duplicate(), JSON.stringify(f.meta.commissions.to_dict()), _layout(f)]


static func frame_quote_stale_and_rapid(t: TestCase, root: Window) -> void:
	t.begin("P05-3c U2/U3 · 报价过期：提交时重读要扣的实物变了就不提交、先刷新报价；连点：报价变了的第二下不提交，报价没变的每下各扣一次")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	_ready(f)
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	var rec := SmithRecipeDef.find(f.smith_recipes, &"smith_shortsword")
	var mats: Array[ItemInstance] = []
	for id in [&"iron_ore", &"iron_ore", &"hardwood_plank"]:
		var it := ItemInstance.create(f.items.get_def(id), 0)
		f.meta.warehouse.try_add(it, true)
		mats.append(it)
	p.open_recipe(&"smith_shortsword")
	p.pick_mode(StandardCraft.MODE_REAL)
	var q1: String = p.shown_quote()
	t.eq(q1, StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_REAL, f.items)), "卷轴上的报价指纹 = 现算的报价")
	# 别处把一块要扣的铁矿换成了另一块（同定义、不同实物）：界面跟着仓库信号刷新报价
	f.meta.warehouse.remove(mats[0].uid)
	var swap := ItemInstance.create(f.items.get_def(&"iron_ore"), 0)
	f.meta.warehouse.try_add(swap, true)
	t.check(p.shown_quote() != q1, "仓库一变，卷轴报价跟着刷新")
	var before := _state(f)
	t.eq(f.standard_craft(&"smith_shortsword", StandardCraft.MODE_REAL, q1), UiText.t("craft.quote_changed"), "拿旧报价提交（入口层）：不提交，说明一句")
	t.eq(_state(f), before, "钱、尘、仓库、制作次数、委托都没动")
	# 界面还没来得及重画就按（仓库信号被挡住）：同样不提交，并当场刷新报价
	var q2: String = p.shown_quote()
	f.meta.warehouse.set_block_signals(true)
	f.meta.warehouse.remove(mats[1].uid)
	var swap2 := ItemInstance.create(f.items.get_def(&"iron_ore"), 0)
	f.meta.warehouse.try_add(swap2, true)
	f.meta.warehouse.set_block_signals(false)
	t.eq(p.shown_quote(), q2, "（挡住信号：卷轴上还是旧报价）")
	before = _state(f)
	t.eq(p.forge(&"smith_shortsword"), UiText.t("craft.quote_changed"), "界面按下时报价已过期：不提交，说明一句")
	t.eq(_state(f), before, "钱、尘、仓库、制作次数、委托都没动")
	t.eq(_count(f, &"shortsword"), 0, "没造")
	t.check(p.shown_quote() != q2 and p.shown_quote() == StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_REAL, f.items)), "卷轴已按仓库现状刷新报价")
	t.eq(p.forge(&"smith_shortsword"), "", "看过新报价再按：造了")
	t.eq([_count(f, &"shortsword"), _count(f, &"iron_ore"), _count(f, &"hardwood_plank")], [1, 0, 0], "扣的是新报价里那几件")
	# 连点（真料）：第一下扣光了，第二下还拿旧报价 —— 不提交、不再扣
	for id in [&"iron_ore", &"iron_ore", &"hardwood_plank"]:
		f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(id), 0), true)
	p.rebuild()
	var funds := f.meta.funds
	p.forge(&"smith_shortsword")
	var after_one := _state(f)
	p.forge(&"smith_shortsword")
	t.eq(_count(f, &"shortsword"), 2, "真料连点两下：只造一把")
	t.eq(f.meta.funds, funds - rec.funds, "工钱只扣一次")
	t.eq(_state(f), after_one, "第二下什么也没动")
	# 连点（尘制）：每做成一把，卷轴跟着刷新报价（B9：报价带成交序号），下一下按刷新后的报价确认 —— 每下各造一把、各扣一次
	f.meta.dust = 1000
	p.pick_mode(StandardCraft.MODE_DUST)
	var cost := int(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_DUST, f.items)["dust_cost"])
	var d0 := f.meta.dust
	var f0 := f.meta.funds
	var ops0 := f.meta.craft_ops
	p.forge(&"smith_shortsword")
	p.forge(&"smith_shortsword")
	t.eq(_count(f, &"shortsword"), 4, "尘制连点两下：两把")
	t.eq([d0 - f.meta.dust, f0 - f.meta.funds, f.meta.craft_ops - ops0], [2 * cost, 2 * rec.funds, 2], "尘、工钱、制作次数各扣 / 记两次，不多不少")
	s.queue_free()
	W178._cleanup()


static func frame_save_failure(t: TestCase, root: Window) -> void:
	t.begin("P05-3c U3 · 存盘失败（只读档 / 写入失败）：这次制作整个撤回 —— 钱、尘、原物原位、制作次数、首制、图鉴、委托进度都回到提交前；恢复后再做，委托照记并落盘")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	_ready(f)
	f.meta.dust = 500
	var cid := &"society_copy_recipe"
	f.meta.commissions.entries[String(cid)] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "pick": "smith_shortsword", "times": 0, "seq": 1}
	t.eq(Commissions.current_stage(f.meta.commissions, cid), 0, "接着「照抄也要做得出」，选的是短剑")
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	for id in [&"iron_ore", &"iron_ore", &"hardwood_plank", &"hardwood_plank"]:
		f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(id), 0), true)
	t.check(f.save_meta(), "先落一次盘")
	p.open_recipe(&"smith_shortsword")
	for mode in [StandardCraft.MODE_REAL, StandardCraft.MODE_MIXED, StandardCraft.MODE_DUST]:
		p.pick_mode(mode)
		# 只读档
		var before := _state(f)
		var bytes := FileAccess.get_file_as_bytes(f.meta_path)
		f.newer_slot = 1
		t.eq(p.forge(&"smith_shortsword"), UiText.t("craft.save_failed"), "%s · 只读档：说撤回了" % mode)
		f.newer_slot = 0
		t.eq(_state(f), before, "%s · 只读档：钱、尘、制作次数、首制、图鉴、委托、仓库原物原位全回到提交前" % mode)
		t.eq(_count(f, &"shortsword"), 0, "%s · 只读档：没有短剑" % mode)
		t.eq(FileAccess.get_file_as_bytes(f.meta_path), bytes, "%s · 只读档：磁盘一个字节没动" % mode)
		# 写入失败
		var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
		t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "%s · 挡住局外档写入" % mode)
		t.eq(p.forge(&"smith_shortsword"), UiText.t("craft.save_failed"), "%s · 写入失败：说撤回了" % mode)
		t.eq(_state(f), before, "%s · 写入失败：全回到提交前" % mode)
		t.eq(DirAccess.remove_absolute(tmp), OK, "%s · 撤去故障" % mode)
		t.check(p.shown_quote() == StandardCraft.quote_key(StandardCraft.plan(f.meta, SmithRecipeDef.find(f.smith_recipes, &"smith_shortsword"), mode, f.items)), "%s · 撤回后卷轴报价照现状" % mode)
	p.pick_mode(StandardCraft.MODE_REAL)
	t.eq(p.forge(&"smith_shortsword"), "", "恢复后：造了")
	var disk := MetaSave.read(f.items, f.meta_path, GameFlow.load_meta_rules())
	t.not_null(disk, "读回磁盘上的档")
	if disk != null:
		t.eq(disk.commissions.state_of(cid), CommissionBook.READY, "委托进度记上并落盘（办成了，等点完成）")
		t.eq(disk.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == &"shortsword").size(), 1, "磁盘上一把短剑")
		t.eq(disk.craft_ops, 1, "制作次数落盘 = 1（撤回的那几次不算）")
	s.queue_free()
	W178._cleanup()


## 卷轴上按下的做法键（空 = 补缺）
static func _pressed(sc: ForgeDrawer) -> String:
	for m in ["", StandardCraft.MODE_DUST, StandardCraft.MODE_REAL, StandardCraft.MODE_MIXED]:
		var k: Button = sc.options.mode_key(m)
		if k != null and k.is_visible_in_tree() and k.button_pressed:
			return m
	return "-"


static func frame_mode_consistency(t: TestCase, root: Window) -> void:
	t.begin("P05-3c U1 · 切换配方、收起再开、离开再回铁匠铺、清单外配方：按下的键 = 实际做法，卷轴报价 = 提交时扣的")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	_ready(f)
	f.meta.dust = 1000
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	var p = s.smithy_panel()
	var sc: ForgeDrawer = p.drawer()
	p.open_recipe(&"smith_shortsword")
	p.pick_mode(StandardCraft.MODE_DUST)
	t.eq([_pressed(sc), p.craft_mode()], [StandardCraft.MODE_DUST, StandardCraft.MODE_DUST], "短剑选尘制")
	p.open_recipe(&"smith_cleaver")
	t.eq([_pressed(sc), p.craft_mode()], ["", ""], "换到切肉刀：回到默认补缺")
	p.open_recipe(&"smith_cleaver")
	t.check(not sc.visible, "再点同一格：收起")
	p.open_recipe(&"smith_shortsword")
	t.eq([_pressed(sc), p.craft_mode()], ["", ""], "收起再开短剑：默认补缺，不留上次的尘制")
	p.pick_mode(StandardCraft.MODE_DUST)
	s.show_tab("warehouse")
	s.show_tab("smithy")
	var p2 = s.smithy_panel()
	var sc2: ForgeDrawer = p2.drawer()
	t.eq(_pressed(sc2), p2.craft_mode() if sc2.visible else "-", "离开再回：按下的键（%s）和实际做法（%s）一致" % [_pressed(sc2), p2.craft_mode()])
	if p2.opened() != &"smith_shortsword":
		p2.open_recipe(&"smith_shortsword")
	p2.pick_mode(StandardCraft.MODE_DUST)
	var rec := SmithRecipeDef.find(f.smith_recipes, &"smith_shortsword")
	var quote := StandardCraft.plan(f.meta, rec, StandardCraft.MODE_DUST, f.items)
	t.eq(p2.shown_quote(), StandardCraft.quote_key(quote), "卷轴报价 = 尘制报价")
	var d0 := f.meta.dust
	var f0 := f.meta.funds
	t.eq(p2.forge(&"smith_shortsword"), "", "按尘制提交")
	t.eq([d0 - f.meta.dust, f0 - f.meta.funds], [int(quote["dust_cost"]), int(quote["funds"])], "扣的尘和钱 = 卷轴报价")
	# 清单外的配方：没有做法行，提交走原来的补缺路，不吃标准制作的做法
	p2.show_group("bow")
	var out_rec: SmithRecipeDef = null
	for r in f.smith_recipes:
		var rd := r as SmithRecipeDef
		if rd.group == "bow" and not StandardCraft.listed(rd, f.items):
			out_rec = rd
			break
	t.not_null(out_rec, "找到一张清单外的弓配方")
	if out_rec != null:
		p2.open_recipe(out_rec.id)
		p2.pick_mode(StandardCraft.MODE_DUST)
		t.eq([_pressed(sc2), p2.craft_mode()], ["-", ""], "清单外：没有做法键，硬选尘制也留补缺（%s）" % out_rec.id)
		var ops := f.meta.craft_ops
		var why: String = p2.forge(out_rec.id)
		t.eq(f.meta.craft_ops, ops, "清单外：不走标准制作（制作次数不变；补缺路的结果：%s）" % (why if why != "" else "造了"))
		t.check(why == "" or why == Smithy.can_forge(f.meta, out_rec, f.items, {}), "清单外：提交结果和补缺路的判断一致")
	s.queue_free()
	W178._cleanup()
