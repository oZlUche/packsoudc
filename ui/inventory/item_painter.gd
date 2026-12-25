## 物品的统一画法。网格内的物品与拖拽中的残影共用它，
## 否则两套绘制迟早会在圆角、描边、配色上走样。
class_name ItemPainter
extends RefCounted

## 作者定（087）：颜色代表稀有度，从低到高 白、绿、蓝、紫、金、红
const RARITY_COLORS: Array[Color] = [
	Color("d8dce3"),  # 0 普通　白
	Color("5fa85f"),  # 1 优良　绿
	Color("4a86c8"),  # 2 稀有　蓝
	Color("b06ccf"),  # 3 史诗　紫
	Color("e0b040"),  # 4 传说　金
	Color("d9453f"),  # 5 神话　红
]


const RubyReflection := preload("res://ui/inventory/blood_ruby.gd")

## 201：道具图（`assets/items/<id>.png`，60 px / 格；`@2x/<id>.png`，160 px / 格）。画布 = 形状 rot 0 的包围盒，格外透明
const ART_DIR := "res://assets/items/"
const ART_MANIFEST := "res://assets/items/manifest.json"
## 图的一格多少像素；格子画得比它大（仓库最大 80）就取 @2x
const ART_CELL := 60.0
## 205：赐福版的信仰印记（`marks/<faith>.png` 24 px，`marks/@2x/` 64 px）；没有退回 HUD 的徽记（166）
const MARK_DIR := "res://assets/items/marks/"
const MARK_FALLBACK_DIR := "res://assets/ui/faith/"
## 印记边长与内缩（按一格的比例）
const MARK_SIZE := 0.4
const MARK_INSET := 0.06

## 路径 → 贴图（没有的也记 null，别每帧探文件）
static var _art: Dictionary = {}
static var _listed: Dictionary = {}
## 208：清单的 `variants`：id → {变体名: true}
static var _variants: Dictionary = {}
static var _manifest_read := false

## 208：剩余次数角标 —— 点径、点距、内缩（按一格的比例）；暗点的颜色
const CHARGE_DOT := 0.1
const CHARGE_GAP := 0.14
const CHARGE_INSET := 0.08
const CHARGE_DIM := Color(1, 1, 1, 0.3)
## 指向小三角（[method draw_side]）
const SIDE_FILL := Color("f2c14e")
const SIDE_EDGE := Color("2a1a0c")


## 201：道具图包到了没有 = 清单在不在
static func art_available() -> bool:
	return FileAccess.file_exists(ART_MANIFEST)


## 201：清单里的 id（测试与 [method art_of] 用）
static func art_ids() -> Dictionary:
	if not _manifest_read:
		_manifest_read = true
		_listed = {}
		_variants = {}
		if art_available():
			var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(ART_MANIFEST))
			if data is Dictionary:
				for id in (data as Dictionary).get("items", []):
					_listed[StringName(String(id))] = true
				var vs: Variant = (data as Dictionary).get("variants", {})
				if vs is Dictionary:
					for id in vs:
						var names := {}
						for v in (vs[id] if vs[id] is Array else []):
							names[StringName(String(v))] = true
						_variants[StringName(String(id))] = names
	return _listed


## 208：清单里的变体（id → {变体名: true}；测试与 [method art_of] 用）
static func art_variants() -> Dictionary:
	art_ids()
	return _variants


## 208：这一件现在该用哪张变体图 —— 耐久没满：`c<档>`（246：[method WearProfile.art_variant]）；207 生长到了第几阶：`s<阶>`；两样都有耐久优先；都没有空。
## 变体图有没有画是 [method art_of] 的事，这里只按状态说名字
static func variant_of(inst: ItemInstance) -> StringName:
	if inst == null or inst.def == null:
		return &""
	if inst.def.wear != null and inst.charges() < inst.def.wear.max_charges:
		return StringName("c%d" % inst.def.wear.art_variant(inst.charges()))     # 246：次数多于图的张数时折算
	var stage := GrowthProfile.stage_of(inst)
	if stage > 0:
		return StringName("s%d" % stage)
	return &""


## 208：[param variant] 这张变体图在清单里的文件名（`<id>@<变体>`）—— 先找自己的，赐福版再找原件的；没有返回空
static func variant_file(def: ItemDef, variant: StringName) -> String:
	if def == null or variant == &"":
		return ""
	for id in [def.id, def.blessed_of if def.is_blessed() else &""]:
		if id != &"" and (art_variants().get(id, {}) as Dictionary).has(variant):
			return "%s@%s" % [id, variant]
	return ""


## 205：这件用哪张图的 id —— 清单里有自己的 → 自己；赐福版且清单里有原件 → 原件；都没有 → 空
static func art_id_of(def: ItemDef) -> StringName:
	if def == null:
		return &""
	if art_ids().has(def.id):
		return def.id
	if def.is_blessed() and art_ids().has(def.blessed_of):
		return def.blessed_of
	return &""


## 护手和大棒的棒头两侧各留 0.20 格（含抗锯齿）。棋盘命中仍按实际占格。
static func art_rect(def: ItemDef, cell: float) -> Rect2:
	var rect := Rect2(Vector2.ZERO, Vector2(def.shape.size_rotated(0)) * cell)
	var id := def.blessed_of if def.is_blessed() else def.id
	if id in [&"imperial_sword", &"mithril_sword", &"bone_great_club", &"boneiron_club", &"thunder_boneiron_club"]:
		rect = rect.grow_individual(0.20 * cell, 0, 0.20 * cell, 0)
	return rect


## 201：这件的图（没有 → null）。[param cell_px] 是画的时候一格多大：大于 [constant ART_CELL] 取 @2x。
## 208：[param variant] 非空且清单里有这张变体就取它（`<id>@<变体>.png`），没有回落本图
static func art_of(def: ItemDef, cell_px: float = ART_CELL, variant: StringName = &"") -> Texture2D:
	if Relics.is_flipped(def):     # RELIC-01：左右翻过来的那件，图也翻过来
		return _flipped_art(def, cell_px, variant)
	if Relics.is_piece(def):
		return RelicArt.of(def.id)
	var id := art_id_of(def)
	if def != null and def.id == HandleShape.ITEM and id == &"":
		return _stick_art()     # TECH-NEW-01：还没有图，先画一根
	if def == null or def.shape == null or id == &"":
		return null
	var file := variant_file(def, variant)
	var path := ART_DIR + ("@2x/" if cell_px > ART_CELL else "") + (file if file != "" else String(id)) + ".png"
	if def.has_meta(HandleShape.META):
		return _handled_art(def, path)     # TECH-NEW-01
	if WeaponFold.is_folded(def):
		return _half_art(def, path)
	return _folded_art(def, path) if def.has_meta(BagFold.META) else _cached(path)


static func _flipped_art(def: ItemDef, cell_px: float, variant: StringName) -> Texture2D:
	var plain := def.duplicate() as ItemDef
	plain.remove_meta(Relics.FLIP_KEY)
	var tex := art_of(plain, cell_px, variant)
	if tex == null:
		return null
	var key := "%s|flip" % (tex.resource_path if tex.resource_path != "" else str(tex.get_instance_id()))
	if not _art.has(key):
		var img := tex.get_image()
		if img.is_compressed():
			img.decompress()
		img.flip_x()
		_art[key] = ImageTexture.create_from_image(img)
	return _art[key]


## TECH-NEW-01：折短的去掉柄那头一格，装了柄的在后面接一根木柄
static func _handled_art(def: ItemDef, path: String) -> Texture2D:
	var key := "%s|handle%d" % [path, def.shape.cell_count()]
	if not _art.has(key):
		var tex := _cached(path)
		var src := tex.get_image() if tex != null else null
		if src != null:
			if src.is_compressed():
				src.decompress()
			src.convert(Image.FORMAT_RGBA8)
			var was := HandleShape.plain(def).shape.size_rotated(0)
			var now := def.shape.size_rotated(0)
			@warning_ignore("integer_division")
			var px := src.get_width() / was.x
			var img := Image.create_empty(now.x * px, now.y * px, false, Image.FORMAT_RGBA8)
			img.blit_rect(src, Rect2i(Vector2i.ZERO, now * px), Vector2i.ZERO)
			if now > was:
				_paint_stick(img, Rect2i((now - Vector2i.ONE) * px, Vector2i(px, px)), now.x > was.x, true)
			tex = ImageTexture.create_from_image(img)
		_art[key] = tex
	return _art[key]


## 对折的长武器：前一半照原图，后一半转半圈贴到右边，折的地方画一道铁箍。图比格子宽的（[method art_rect] 两侧留边）照样留边
static func _half_art(def: ItemDef, path: String) -> Texture2D:
	var key := path + "|half"
	if _art.has(key):
		return _art[key]
	var tex := _cached(path)
	var src := tex.get_image() if tex != null else null
	if src != null:
		if src.is_compressed():
			src.decompress()
		src.convert(Image.FORMAT_RGBA8)
		var flat := WeaponFold.lies_flat(def)
		if flat:
			_swap_axes(src)
		var length := WeaponFold.plain(def).shape.cell_count()
		var half := WeaponFold.half_of(def)
		var wide := src.get_width()
		@warning_ignore("integer_division")
		var px := src.get_height() / length
		var img := Image.create_empty(wide + px, half * px, false, Image.FORMAT_RGBA8)
		img.blit_rect(src, Rect2i(0, 0, wide, half * px), Vector2i.ZERO)
		var tail := src.get_region(Rect2i(0, half * px, wide, (length - half) * px))
		tail.rotate_180()
		img.blend_rect(tail, Rect2i(Vector2i.ZERO, tail.get_size()), Vector2i(px, (2 * half - length) * px))
		var u := px / 48.0
		for bar: Array in [[-6.0, 14.0, Color("2e2219")], [-4.0, 10.0, Color("8c8f94")], [-4.0, 3.0, Color("c3c6ca")]]:     # 两截的中线之间
			var reach := px - 2.0 * float(bar[0]) * u
			img.fill_rect(Rect2i(roundi(wide / 2.0 + float(bar[0]) * u), roundi(half * px - (17.0 + float(bar[0])) * u), roundi(reach), roundi(float(bar[1]) * u)), bar[2])
		if flat:
			_swap_axes(img)
		tex = ImageTexture.create_from_image(img)
	_art[key] = tex
	return tex


## 横竖对调
static func _swap_axes(img: Image) -> void:
	img.rotate_90(CLOCKWISE)
	img.flip_x()


## 单独一截柄（还没有图时现画一根）
static func _stick_art() -> Texture2D:
	if not _art.has("spare_handle|stick"):
		var img := Image.create_empty(96, 96, false, Image.FORMAT_RGBA8)
		_paint_stick(img, Rect2i(0, 0, 96, 96), false, false)
		_art["spare_handle|stick"] = ImageTexture.create_from_image(img)
	return _art["spare_handle|stick"]


## 在 [param cell] 这一格里画一根木柄：描边、柄身、两道箍；[param joined] = 靠武器那头顶到格边
static func _paint_stick(img: Image, cell: Rect2i, flat: bool, joined: bool) -> void:
	var u := float(cell.size.x) / 48.0
	var from := -3.0 if joined else 5.0
	for bar: Array in [[from, 43.0, 6.0, Color("2e2219")], [from + 2.0, 41.0, 4.0, Color("8a5a34")], [from + 2.0, 41.0, 1.0, Color("a87446")], [30.0, 32.0, 4.0, Color("2e2219")], [36.0, 38.0, 4.0, Color("2e2219")]]:
		var at := Vector2(float(bar[0]), 24.0 - float(bar[2]))
		var size := Vector2(float(bar[1]) - at.x, float(bar[2]) * 2.0)
		if not flat:
			at = Vector2(at.y, at.x)
			size = Vector2(size.y, size.x)
		img.fill_rect(Rect2i(cell.position + Vector2i(at * u), Vector2i(size * u)), bar[3])


## TECH-FOLD-01：折过角的包 —— 从原图去掉挪走的角，在新位置缝上一块（一种折法拼一次，之后查表）
static func _folded_art(def: ItemDef, path: String) -> Texture2D:
	var fold: Dictionary = def.get_meta(BagFold.META)
	var key := "%s|%s" % [path, fold["moves"]]
	if _art.has(key):
		return _art[key]
	var tex := _cached(path)
	var src := tex.get_image() if tex != null else null
	if src != null:
		if src.is_compressed():
			src.decompress()
		src.convert(Image.FORMAT_RGBA8)
		var size: Vector2i = fold["size"]
		@warning_ignore("integer_division")
		var px := src.get_width() / size.x
		var off := ItemShape.min_of(def.shape.cells)
		var img := Image.create_empty(def.shape.size_rotated(0).x * px, def.shape.size_rotated(0).y * px, false, Image.FORMAT_RGBA8)
		var added: Array = (fold["moves"] as Array).map(func(m: Array) -> Vector2i: return m[1])
		for c in def.shape.cells:
			if not added.has(c):
				img.blit_rect(src, Rect2i(c * px, Vector2i(px, px)), (c - off) * px)
		for c: Vector2i in added:
			_fold_flap(img, src, size, px, c, off)
		tex = ImageTexture.create_from_image(img)
	_art[key] = tex
	return tex


## 缝上去的那一块：外沿和两侧用原图这条边两头的角各半格，靠包的那头压进包里一截，盖住两边的留空，看着是连着的一只
static func _fold_flap(img: Image, src: Image, size: Vector2i, px: int, c: Vector2i, off: Vector2i) -> void:
	var up_down := c.y < 0 or c.y >= size.y
	var near := c.y < 0 or c.x < 0                      # 在上边 / 左边
	var depth := size.y if up_down else size.x          # 往包里那个方向有几格
	var width := size.x if up_down else size.y
	@warning_ignore("integer_division")
	var half := px / 2
	@warning_ignore("integer_division")
	var into := px / 4
	var real := px + into if depth > 1 else half         # 只有一格厚的包：外半格是原图，里面接着拉长
	var piece := Image.create_empty(px, px + into, false, Image.FORMAT_RGBA8)
	for side in 2:
		var u := 0 if side == 0 and up_down else width * px - half     # 左右两边都照下角：上沿常有带扣、扎口
		var v := 0 if near else depth * px - real
		var take := Rect2i(u, v, half, real) if up_down else Rect2i(v, u, real, half)
		var strip := src.get_region(take)
		if not up_down:
			strip.rotate_90(COUNTERCLOCKWISE)
			strip.flip_y()                                 # 转置：深度方向统一朝下
			if side == 0:
				strip.flip_x()
		if not near:
			strip.flip_y()
		piece.blit_rect(strip, Rect2i(0, 0, half, real), Vector2i(side * half, 0))
	if real < px + into:
		var row := piece.get_region(Rect2i(0, real - 1, px, 1))
		row.resize(px, px + into - real, Image.INTERPOLATE_NEAREST)
		piece.blit_rect(row, Rect2i(0, 0, px, row.get_height()), Vector2i(0, real))
	var at := (c - off) * px
	if not near:
		piece.flip_y()
		at -= Vector2i(0, into) if up_down else Vector2i(into, 0)
	if not up_down:
		piece.flip_y()
		piece.rotate_90(CLOCKWISE)
	img.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), at)


static func _cached(path: String) -> Texture2D:
	if not _art.has(path):
		_art[path] = EventImage.load_texture(path)
	return _art[path]


## 205：赐福版是哪位神的（id = 原件_神）；不是赐福版 → 空
static func faith_of(def: ItemDef) -> StringName:
	if def == null or not def.is_blessed():
		return &""
	return StringName(String(def.id).trim_prefix(String(def.blessed_of) + "_"))


## 205：信仰印记的贴图：有 `marks/` 取它（格子大于 [constant ART_CELL] 取 @2x），没有退回 HUD 徽记；都没有 null
static func mark_of(faith_id: StringName, cell_px: float = ART_CELL) -> Texture2D:
	if faith_id == &"":
		return null
	var name := String(faith_id) + ".png"
	var tex := _cached(MARK_DIR + ("@2x/" if cell_px > ART_CELL else "") + name)
	return tex if tex != null else _cached(MARK_FALLBACK_DIR + name)


## 当前朝向脚印角上的那一格：先比行（[param bottom] 真取 y 最大的，假取最小的），同一行再比列（[param right] 真取 x 最大的，假取最小的）
static func corner_cell(shape: ItemShape, rot: int, right: bool, bottom: bool) -> Vector2i:
	var best := Vector2i(-1 if right else 1 << 20, -1 if bottom else 1 << 20)
	for c in shape.cells_rotated(rot):
		if (c.y != best.y and (c.y > best.y) == bottom) or (c.y == best.y and (c.x > best.x) == right):
			best = c
	return best


## 205：印记落在哪 —— 当前朝向脚印里最靠右下的那一格（y 最大、再 x 最大）的右下角，内缩一点；不随朝向转
static func mark_rect(def: ItemDef, rot: int, anchor: Vector2, cell: float) -> Rect2:
	var best := corner_cell(def.shape, rot, true, true)
	var side := cell * MARK_SIZE
	var corner := anchor + Vector2(best + Vector2i.ONE) * cell - Vector2.ONE * cell * MARK_INSET
	return Rect2(corner - Vector2(side, side), Vector2(side, side))


## 201：按格子对位画道具图 —— 图只画 rot 0 一张，k 个朝向 = 整张绕左上角顺时针转 k × 90° 再平移回来，
## 和 [method ItemShape.cells_rotated] 同一套变换，每格的那块图永远跟着那一格（推导见报告 201 §2.2）。
## [param anchor] 是转好朝向后 (0, 0) 格的左上角；[param base] 是调用方当前的画布变换（地面落地动画），相乘不覆盖。
## 没图返回 false，调用方照旧画色块 + 名字
static func draw_art(
	canvas: CanvasItem,
	def: ItemDef,
	rot: int,
	anchor: Vector2,
	cell: float,
	modulate: Color = Color.WHITE,
	base: Transform2D = Transform2D.IDENTITY,
	variant: StringName = &""
) -> bool:
	var tex := art_of(def, cell, variant)
	if tex == null:
		return false
	if def.id == &"blood_ruby":
		tex = RubyReflection.texture_for(canvas, tex)
	canvas.draw_set_transform_matrix(base * art_transform(def, rot, anchor, cell))
	canvas.draw_texture_rect(tex, art_rect(def, cell), false, modulate)
	canvas.draw_set_transform_matrix(base)
	var mark := mark_of(faith_of(def), cell)     # 205：赐福版盖信仰印记（画完图再盖，永远正着）
	if mark != null:
		canvas.draw_texture_rect(mark, mark_rect(def, rot, anchor, cell), false, modulate)
	return true


## 419（作者 11-30）：大地之神【天地】的分层遮罩，盖在道具图上（透明度低、尽量鲜亮）：
## 大地 灰褐石纹（斑点 + 细裂纹）、穹顶 天蓝、支柱 白色 + 竖向柱槽纹；按原图明暗留层次。
## 按「道具 × 分层 × 版本」第一次画时从原图生成一张（一格 [constant ART_CELL] 的分辨率），之后查表
const ROLE_MASK_ALPHA := 1.0
const ROLE_MASK_CELL := 72
## 遮罩的不透明度（乘原图的）与留多少原图明暗（0 = 一片纯色）
static var mask_alpha := ROLE_MASK_ALPHA
static var mask_shade := 0.45
static var _role_masks: Dictionary = {}


static func draw_role_mask(canvas: CanvasItem, def: ItemDef, rot: int, anchor: Vector2, cell: float, role: StringName, modulate: Color = Color.WHITE, variant: StringName = &"") -> void:
	var tex := role_mask(def, role, variant)
	if tex == null:
		return
	canvas.draw_set_transform_matrix(art_transform(def, rot, anchor, cell))
	canvas.draw_texture_rect(tex, art_rect(def, cell), false, modulate)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


static func role_mask(def: ItemDef, role: StringName, variant: StringName = &"") -> Texture2D:
	var key := "%s|%s|%s%s" % [def.id if def != null else &"", role, variant, "|half" if WeaponFold.is_folded(def) else ""]
	if _role_masks.has(key):
		return _role_masks[key]
	var out: Texture2D = null
	var tex := art_of(def, ART_CELL, variant)
	var img := tex.get_image() if tex != null else null
	if img != null and EarthHeaven.ROLE_COLORS.has(role):
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		var span := Vector2i(art_rect(def, ROLE_MASK_CELL).size.round())
		if img.get_size() != span:
			img.resize(span.x, span.y, Image.INTERPOLATE_BILINEAR)
		paint_role(img, role)
		out = ImageTexture.create_from_image(img)
	_role_masks[key] = out
	return out


## 把 [param img] 就地换成 [param role] 的遮罩：颜色按原图亮度乘一个系数，透明度 = 原图的 × [constant ROLE_MASK_ALPHA]
static func paint_role(img: Image, role: StringName) -> void:
	var base: Color = EarthHeaven.ROLE_COLORS[role]
	for y in img.get_height():
		for x in img.get_width():
			var px := img.get_pixel(x, y)
			if px.a <= 0.0:
				continue
			var k := 1.0 - mask_shade * 0.6 + mask_shade * px.get_luminance()     # 按原图明暗留多少层次
			if role == EarthHeaven.GROUND:
				var h := ((x * 73856093) ^ (y * 19349663)) & 255     # 石纹斑点
				if h < 22:
					k *= 0.7
				elif h > 236:
					k *= 1.18
				if (y + int(x / 7.0) % 3) % 11 == 0:     # 横向细裂纹
					k *= 0.8
			elif role == EarthHeaven.STONE:
				var row := int(y / 12.0)     # 砌石纹：一行 12 像素、错缝，24 像素一块
				var col := (x + (12 if row % 2 == 1 else 0)) % 24
				if y % 12 == 0 or col == 0:
					k *= 1.45     # 灰缝浅
				elif y % 12 == 11 or col == 23:
					k *= 0.65     # 石块下沿 / 右沿的影
			elif role == EarthHeaven.PILLAR:
				var band := x % 10     # 竖向柱槽
				if band < 2:
					k *= 0.6
				elif band == 2:
					k *= 0.86
			img.set_pixel(x, y, Color(minf(base.r * k, 1.0), minf(base.g * k, 1.0), minf(base.b * k, 1.0), px.a * mask_alpha))


## 281 寂灭：法杖进出 [constant ItemInstance.RUNS_TINT_FROM] 次起越来越暗，[constant ItemInstance.RUNS_BLACK] 次全黑（叠色，不另画图）
const RUNS_BLACK_TINT := Color(0.07, 0.06, 0.09)
## 10–49 次最暗到这里（49 次）；第 50 次才全黑
const RUNS_DIM_TINT := Color(0.35, 0.34, 0.37)


static func runs_tint(inst: ItemInstance) -> Color:
	if LineMarks.dyed(inst):
		return LineMarks.tint(inst)     # LINE-01：染过的盖住旧颜色
	if inst == null or not ItemInstance.tracks_runs(inst.def) or inst.runs() <= ItemInstance.RUNS_TINT_FROM:
		return Color.WHITE
	if inst.runs() >= ItemInstance.RUNS_BLACK:
		return RUNS_BLACK_TINT     # 281（架构设计 12:24 定 B）：第 50 次一下全黑，看得出来
	var t := clampf(float(inst.runs() - ItemInstance.RUNS_TINT_FROM) / float(ItemInstance.RUNS_BLACK - 1 - ItemInstance.RUNS_TINT_FROM), 0.0, 1.0)
	return Color.WHITE.lerp(RUNS_DIM_TINT, t)


## 201：rot 0 的图（左上角在原点、一格 [param cell] 像素）→ 画布：转 k × 90° 顺时针，左上角挪到 anchor + 偏移
## (0, 0) / (H, 0) / (W, H) / (0, W) 格（W、H = rot 0 的包围盒）
static func art_transform(def: ItemDef, rot: int, anchor: Vector2, cell: float) -> Transform2D:
	var size := Vector2(def.shape.size_rotated(0))
	var k := posmod(rot, 4)
	var off: Vector2 = [Vector2.ZERO, Vector2(size.y, 0.0), size, Vector2(0.0, size.x)][k]
	var out := Transform2D(k * PI * 0.5, anchor + off * cell)
	return out * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(size.x * cell, 0.0)) if IceTwin.is_flipped(def) else out     # FORD-BOSS-03：照来的那件图也左右翻


## 208：剩余次数角标 —— 耐久没满、又没有这一档的变体图时，在当前朝向脚印最靠左下的那一格（y 最大、再 x 最小）
## 画 max 个小点，亮的 = 剩的（稀有度色），暗的 = 用掉的。和 205 的信仰印记（右下）错开
static func draw_charges(canvas: CanvasItem, inst: ItemInstance, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	var dots := charge_dots(inst, rot, anchor, cell)
	if dots.is_empty():
		return
	var lit := rarity_color(inst.def, inst.rarity()) * modulate
	var dim := CHARGE_DIM * modulate
	for d in dots:
		canvas.draw_circle(d["at"], cell * CHARGE_DOT * 0.5, lit if bool(d["lit"]) else dim)


## 208：角标的那几个点 [{at: 圆心, lit: 亮不亮}]；不该画（没耐久、满的、有这一档的变体图）返回空
static func charge_dots(inst: ItemInstance, rot: int, anchor: Vector2, cell: float) -> Array:
	var out: Array = []
	if inst == null or inst.def == null or inst.def.wear == null or inst.def.shape == null:
		return out
	var full := inst.def.wear.max_charges
	var left := inst.charges()
	if left >= full or variant_file(inst.def, variant_of(inst)) != "":
		return out
	var best := corner_cell(inst.def.shape, rot, false, true)
	var r := cell * CHARGE_DOT * 0.5
	var start := anchor + Vector2(best.x, best.y + 1) * cell + Vector2(cell * CHARGE_INSET + r, -cell * CHARGE_INSET - r)
	# 246 乙：一个点 = 一档（满 27、三次一档 → 九个点），档里还剩次数就亮
	var band := maxi(1, inst.def.wear.charge_band)
	var dots := ceili(float(full) / band)
	var lit := ceili(float(left) / band)
	# 246：九个点一格宽的件一排放不下 —— 按件的宽度折成几排，往上叠
	var width := float(inst.def.shape.size_rotated(rot).x)
	var per_row := maxi(1, 1 + floori((width - 2.0 * CHARGE_INSET - CHARGE_DOT) / CHARGE_GAP))
	for i in dots:
		@warning_ignore("integer_division")
		out.append({"at": start + Vector2((i % per_row) * cell * CHARGE_GAP, -(i / per_row) * cell * CHARGE_GAP), "lit": i < lit})
	return out


## 指着一边的道具（[ItemSide]）：朝着的那条边里侧一个小三角，跟着道具转
static func draw_side(canvas: CanvasItem, def: ItemDef, rot: int, anchor: Vector2, cell: float) -> void:
	var way := Vector2(ItemSide.way(def, rot))
	var side := way.orthogonal() * cell * 0.13
	for c in ItemSide.cells(def, rot):
		var tip := anchor + (Vector2(c) + Vector2(0.5, 0.5) - way * 0.54) * cell
		var foot := tip - way * cell * 0.15
		var tri := PackedVector2Array([tip, foot + side, foot - side])
		canvas.draw_colored_polygon(tri, SIDE_FILL)
		tri.append(tip)
		canvas.draw_polyline(tri, SIDE_EDGE, maxf(1.0, cell * 0.025), true)


## 230：玩家锁住的道具 —— 当前朝向脚印最靠左上的那一格（y 最小、再 x 最小）左上角往里 8% 一枚小锁（`tip/lock_badge`），
## 边长 16 × 格 / 60；格子比 60 大时用 2 倍图缩。没锁不画
static func draw_lock(canvas: CanvasItem, inst: ItemInstance, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	var r := lock_rect(inst, rot, anchor, cell)
	if r.size == Vector2.ZERO:
		return
	var tex := UiTheme.art_cached("earth/stone_badge" if inst.is_stone() else ("tip/lock_badge_2x" if cell > InventoryView.CELL else "tip/lock_badge"))     # 419：基石换石块徽
	if tex == null:
		canvas.draw_rect(r, Color("d4a84f") * modulate)
		return
	canvas.draw_texture_rect(tex, r, false, modulate)


## 小锁画在哪（没锁 / 没形状给空矩形）
static func lock_rect(inst: ItemInstance, rot: int, anchor: Vector2, cell: float) -> Rect2:
	if inst == null or inst.def == null or inst.def.shape == null or not inst.is_locked_by_player():
		return Rect2()
	var best := corner_cell(inst.def.shape, rot, false, false)
	var side := LOCK_SIDE * cell / InventoryView.CELL
	return Rect2(anchor + Vector2(best) * cell + Vector2.ONE * cell * LOCK_INSET, Vector2(side, side))


const LOCK_SIDE := 16.0
const LOCK_INSET := 0.08


## 255：随身之物 —— 当前朝向脚印最靠右上的那一格（y 最小、再 x 最大）右上角往里 8% 一枚小钉（`tip/pin_badge`，美术没出前代码画一颗铆钉），
## 边长同小锁。不是随身之物不画
static func draw_pin(canvas: CanvasItem, inst: ItemInstance, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	if inst == null or inst.def == null or inst.def.shape == null or not inst.is_pinned():
		return
	draw_pin_badge(canvas, top_right_badge(inst.def, rot, anchor, cell), modulate)


## 右上角那枚角标的框：当前朝向脚印最靠右上的那一格（y 最小、再 x 最大）右上角往里 8%，边长 16 × 格 / 60（小钉、收藏星同一处）
static func top_right_badge(def: ItemDef, rot: int, anchor: Vector2, cell: float) -> Rect2:
	var best := corner_cell(def.shape, rot, true, false)
	var side := LOCK_SIDE * cell / InventoryView.CELL
	return Rect2(anchor + Vector2(best) * cell + Vector2(cell * (1.0 - LOCK_INSET) - side, cell * LOCK_INSET), Vector2(side, side))


## 268：快速出售里勾了的 —— 当前朝向脚印最靠左下的那一格（y 最大、再 x 最小）左下角往里 8% 一枚金勾（`tip/check_badge`，大格 `_2x`，
## 美术没出前代码画：深圆片 + 金勾），边长同小锁
static func draw_check(canvas: CanvasItem, inst: ItemInstance, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	var r := check_rect(inst, rot, anchor, cell)
	if r.size == Vector2.ZERO:
		return
	var tex := UiTheme.art_cached("tip/check_badge_2x" if r.size.x > LOCK_SIDE else "tip/check_badge")
	if tex != null:
		canvas.draw_texture_rect(tex, r, false, modulate)
		return
	var c := r.get_center()
	var rad := r.size.x * 0.5
	canvas.draw_circle(c, rad, Color("2a1d12") * modulate)
	canvas.draw_polyline(PackedVector2Array([c + Vector2(-0.5, 0.0) * rad, c + Vector2(-0.12, 0.4) * rad, c + Vector2(0.55, -0.42) * rad]), Color("d4a84f") * modulate, maxf(1.5, rad * 0.32), true)


## 勾画在哪（没形状给空矩形）
static func check_rect(inst: ItemInstance, rot: int, anchor: Vector2, cell: float) -> Rect2:
	if inst == null or inst.def == null or inst.def.shape == null:
		return Rect2()
	var best := corner_cell(inst.def.shape, rot, false, true)
	var side := CHECK_SIDE * cell / InventoryView.CELL
	return Rect2(anchor + Vector2(best.x, best.y + 1) * cell + Vector2(cell * LOCK_INSET, -cell * LOCK_INSET - side), Vector2(side, side))


const CHECK_SIDE := 20.0


## 265：收藏了的种类（[ItemFavorites]）—— 右上角一枚星（`tip/fav_badge`，大格 `_2x`，美术没出前画一颗金星）；
## 这一件也是随身之物（小钉在同一角）就往左让一个角标宽 + 2（UI替换美术 16:57）。没收藏不画
static func draw_favorite(canvas: CanvasItem, inst: ItemInstance, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	if inst == null:
		return
	draw_favorite_def(canvas, inst.def, rot, anchor, cell, modulate, inst.is_pinned())


static func draw_favorite_def(canvas: CanvasItem, def: ItemDef, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE, beside_pin: bool = false) -> void:
	var r := favorite_rect(def, rot, anchor, cell, beside_pin)
	if r.size == Vector2.ZERO:
		return
	draw_favorite_badge(canvas, r, modulate)


## 收藏星画在哪（没收藏 / 没形状给空矩形）
static func favorite_rect(def: ItemDef, rot: int, anchor: Vector2, cell: float, beside_pin: bool = false) -> Rect2:
	if def == null or def.shape == null or not ItemFavorites.has(def.id):
		return Rect2()
	var r := top_right_badge(def, rot, anchor, cell)
	if beside_pin:
		r.position.x -= r.size.x + 2.0
	return r


## 一枚收藏星画在 [param r] 里（有图用图，没图画深圆片 + 金星）
static func draw_favorite_badge(canvas: CanvasItem, r: Rect2, modulate: Color = Color.WHITE) -> void:
	var tex := UiTheme.art_cached("tip/fav_badge_2x" if r.size.x > 16.0 else "tip/fav_badge")
	if tex != null:
		canvas.draw_texture_rect(tex, r, false, modulate)
		return
	var c := r.get_center()
	var rad := minf(r.size.x, r.size.y) * 0.5
	canvas.draw_circle(c, rad, Color("2a1d12") * modulate)
	canvas.draw_colored_polygon(star_points(c, rad * 0.8), Color("d4a84f") * modulate)


## 集市（作者 2026-12-05 选 A）：追踪的科技还缺这种材料 —— 左上角一枚追踪标记（深圆片 + 金圈 + 金点，代码画，等美术出图）；
## 左上角已经有小锁就往右让一个角标宽 + 2
static func tracked_rect(def: ItemDef, rot: int, anchor: Vector2, cell: float, beside_lock: bool = false) -> Rect2:
	if def == null or def.shape == null:
		return Rect2()
	var best := corner_cell(def.shape, rot, false, false)
	var side := LOCK_SIDE * cell / InventoryView.CELL
	var r := Rect2(anchor + Vector2(best) * cell + Vector2.ONE * cell * LOCK_INSET, Vector2(side, side))
	if beside_lock:
		r.position.x += side + 2.0
	return r


static func draw_tracked_badge(canvas: CanvasItem, r: Rect2, modulate: Color = Color.WHITE) -> void:
	var tex := UiTheme.art_cached("tip/track_badge_2x" if r.size.x > LOCK_SIDE else "tip/track_badge")
	if tex != null:
		canvas.draw_texture_rect(tex, r, false, modulate)
		return
	var c := r.get_center()
	var rad := minf(r.size.x, r.size.y) * 0.5
	var gold := Color("d4a84f") * modulate
	canvas.draw_circle(c, rad, Color("2a1d12") * modulate)
	canvas.draw_arc(c, rad * 0.62, 0.0, TAU, 24, gold, maxf(1.5, rad * 0.2), true)
	canvas.draw_circle(c, rad * 0.22, gold)


## STAR-READ-01：一颗星。[param lit] = 实心，不亮只有轮廓；外面一圈深边，深浅底上都看得见
static func draw_star(canvas: CanvasItem, c: Vector2, outer: float, color: Color, lit: bool) -> void:
	var pts := star_points(c, outer)
	if lit:
		canvas.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	var w := maxf(1.5, outer * 0.14)
	canvas.draw_polyline(pts, Color("1d1712", 0.9), w * 2.2, true)
	canvas.draw_polyline(pts, color.lightened(0.35) if lit else color, w, true)


## 五角星的十个顶点（尖朝上）
static func star_points(c: Vector2, outer: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var rad := outer if i % 2 == 0 else outer * 0.42
		var a := -PI * 0.5 + PI * float(i) / 5.0
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	return pts


## 255：一枚小钉画在 [param r] 里（有图用图，没图画铆钉：黄铜圆头 + 暗边 + 高光）
static func draw_pin_badge(canvas: CanvasItem, r: Rect2, modulate: Color = Color.WHITE) -> void:
	var tex := UiTheme.art_cached("tip/pin_badge_2x" if r.size.x > 16.0 else "tip/pin_badge")     # 美术 11:54 定稿，摆法同 230 小锁
	if tex != null:
		canvas.draw_texture_rect(tex, r, false, modulate)
		return
	var c := r.get_center()
	var rad := minf(r.size.x, r.size.y) * 0.5
	canvas.draw_circle(c, rad, Color("2a1d12") * modulate)
	canvas.draw_circle(c, rad - 1.5, Color("c9a24e") * modulate)
	canvas.draw_circle(c + Vector2(-rad, -rad) * 0.25, rad * 0.3, Color("f3dc9a") * modulate)


## 256：军功牌 —— 脚印最靠右下的那一格右下角挂一枚包架的数字牌（`notice/count_badge`）「军功 N」，放不下就只写数。
## 不是靠军功长的不画
## 279 补充二：品质 —— 当前朝向脚印最靠右下的那一格右下角，一档一枚金菱（`tip/quality_badge`，作者 11-05 选 A），
## 和小锁一样大，从右往左排；格子比 60 大时用 2 倍图缩
static func draw_quality(canvas: CanvasItem, inst: ItemInstance, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	if inst == null or inst.def == null or inst.def.shape == null or inst.quality() <= 0:
		return
	var best := corner_cell(inst.def.shape, rot, true, true)
	var side := LOCK_SIDE * cell / InventoryView.CELL
	var corner := anchor + Vector2(best + Vector2i.ONE) * cell - Vector2.ONE * cell * LOCK_INSET
	var tex := UiTheme.art_cached("tip/quality_badge_2x" if side > LOCK_SIDE else "tip/quality_badge")
	for i in inst.quality():
		var r := Rect2(corner - Vector2(side * (1.0 + i * 0.92), side), Vector2(side, side))
		if tex == null:
			canvas.draw_rect(r, Color("d4a84f") * modulate)
		else:
			canvas.draw_texture_rect(tex, r, false, modulate)


static func draw_honor(canvas: CanvasItem, inst: ItemInstance, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	if inst == null or inst.def == null or inst.def.shape == null or inst.def.growth == null or not inst.def.growth.runs_on_honor():
		return
	var best := corner_cell(inst.def.shape, rot, true, true)
	var k := cell / InventoryView.CELL
	var slot := Rect2(anchor + Vector2(best) * cell, Vector2.ONE * cell)
	var pts := GrowthProfile.honor_of(inst)
	var text := UiText.t("badge.honor") % pts
	if not draw_badge(canvas, text, slot, int(HONOR_TEXT * k), modulate, true):
		draw_badge(canvas, str(pts), slot, int(HONOR_TEXT * k), modulate)


const HONOR_TEXT := 12


## 大地结晶这类叠成一摞的：右下角「×N」（一个不画）
static func draw_stack(canvas: CanvasItem, inst: ItemInstance, rot: int, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	var left := Cargo.badge_of(inst)     # CARGO-01：鸡蛋剩几颗、冰剩几格
	if inst == null or inst.def == null or inst.def.shape == null or (inst.stack_count() <= 1 and left == ""):
		return
	var best := corner_cell(inst.def.shape, rot, true, true)
	var slot := Rect2(anchor + Vector2(best) * cell, Vector2.ONE * cell)
	draw_badge(canvas, "×%d" % inst.stack_count() if left == "" else left, slot, int(HONOR_TEXT * cell / InventoryView.CELL), modulate)


## GARDENER-02：种子没有自己的图，画它原来那件作物缩在一格里
static func seed_art(inst: ItemInstance, cell_px: float = ART_CELL) -> Texture2D:
	return icon_by_id(GardenerSeeds.crop_of(inst), cell_px)


static func icon_by_id(id: StringName, cell_px: float = ART_CELL) -> Texture2D:
	return _cached(ART_DIR + ("@2x/" if cell_px > ART_CELL else "") + String(id) + ".png") if art_ids().has(id) else null


## 种子：作物的小图，右下角还差几步；熟了描一圈亮边
static func draw_seed(canvas: CanvasItem, inst: ItemInstance, anchor: Vector2, cell: float, modulate: Color = Color.WHITE) -> void:
	var slot := Rect2(anchor, Vector2.ONE * cell)
	var tex := seed_art(inst, cell)
	if tex != null:
		var size := tex.get_size()
		size *= cell * 0.72 / maxf(size.x, size.y)
		canvas.draw_texture_rect(tex, Rect2(slot.get_center() - size * 0.5, size), false, modulate)
	var left := GardenerSeeds.left_of(inst)
	if left > 0:
		draw_badge(canvas, str(left), slot, int(HONOR_TEXT * cell / InventoryView.CELL), modulate)
	else:
		canvas.draw_rect(slot.grow(-2.0), Color(UiPalette.GOOD, modulate.a), false, 3.0)


## 包架的数字牌（浅石小牌，墨字）贴在 [param slot] 右下角。[param must_fit] 真且牌比格子宽：不画、返回 false
static func draw_badge(canvas: CanvasItem, text: String, slot: Rect2, size: int = BagRackView.BADGE_TEXT, modulate: Color = Color.WHITE, must_fit: bool = false) -> bool:
	var font := UiPalette.numeral_font() if text.is_valid_int() or text.begins_with("×") else UiPalette.cjk_font()
	var k := float(size) / BagRackView.BADGE_TEXT
	var h := BagRackView.BADGE_H * k
	var inset := BagRackView.BADGE_INSET * k
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var w := maxf(BagRackView.BADGE_MIN_W * k, ceilf(tw + 14.0 * k))
	if must_fit and w + inset * 2.0 > slot.size.x:
		return false
	var r := Rect2(slot.end - Vector2(w, h) - Vector2.ONE * inset, Vector2(w, h))
	var sbt := UiTheme.art_box(BagRackView.BADGE_ART)
	if sbt != null:
		sbt.modulate_color = modulate
		canvas.draw_style_box(sbt, r)
	else:
		canvas.draw_rect(r, Color("e4ded2") * modulate)
	var base := r.position.y + (h + font.get_ascent(size) - font.get_descent(size)) * 0.5
	canvas.draw_string(font, Vector2(r.position.x + (w - tw) * 0.5, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, BagRackView.BADGE_INK * modulate)
	return true


## 测试用：清掉缓存（换了 [constant ART_MANIFEST] 的内容之后）
static func clear_art_cache() -> void:
	_art.clear()
	_listed.clear()
	_variants.clear()
	_manifest_read = false


## 物品主色（087 作者定）：**整格的底色就是稀有度的颜色**，不靠边框。往面板色压一点，字才看得清；描边同色稍亮。
## 三个配色函数的 [param rarity]：-1 = 定义的稀有度；画一件实例时传 [method ItemInstance.rarity]（246：碎了的低两档）
static func body_color(def: ItemDef, rarity: int = -1) -> Color:
	if def == null:
		return Color("555a63")
	return rarity_color(def, rarity).lerp(Color("171a20"), 0.28)


## 名字的颜色：底色亮（白 / 金）就用深字，别的用浅字
static func label_color(def: ItemDef, rarity: int = -1) -> Color:
	var b := body_color(def, rarity)
	return Color("14161b") if b.get_luminance() > 0.5 else Color("e6e9ef")


static func rarity_color(def: ItemDef, rarity: int = -1) -> Color:
	if def == null:
		return RARITY_COLORS[0]
	return RARITY_COLORS[clampi(def.rarity if rarity < 0 else rarity, 0, RARITY_COLORS.size() - 1)]


## 画一件物品。
##
## [param cells] 为占格集合，[param anchor] 是 (0,0) 格在画布上的左上角像素坐标。
## 只在轮廓边上描线 —— 逐格描边会让 L 形看起来像散落的方块，而不是一件物品。
static func draw_item(
	canvas: CanvasItem,
	cells: Array[Vector2i],
	anchor: Vector2,
	cell: float,
	body: Color,
	edge: Color
) -> void:
	if cells.is_empty():
		return
	var occupied := {}
	for c in cells:
		occupied[c] = true

	# 先铺满整体，格与格之间不留缝，视觉上才是一件东西
	for c in cells:
		var p := anchor + Vector2(c) * cell
		canvas.draw_rect(Rect2(p, Vector2(cell, cell)), body, true)

	# 只描外轮廓，并向内缩 1px：
	# 描在格线正中时，相邻两件物品的边会叠成一条，看不出是两件
	const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
	const INSET := 1.5
	for c in cells:
		var p := anchor + Vector2(c) * cell
		for d in DIRS:
			if occupied.has(c + d):
				continue
			var a: Vector2
			var b: Vector2
			match d:
				Vector2i.UP:
					a = p + Vector2(0, INSET)
					b = p + Vector2(cell, INSET)
				Vector2i.DOWN:
					a = p + Vector2(0, cell - INSET)
					b = p + Vector2(cell, cell - INSET)
				Vector2i.LEFT:
					a = p + Vector2(INSET, 0)
					b = p + Vector2(INSET, cell)
				_:
					a = p + Vector2(cell - INSET, 0)
					b = p + Vector2(cell - INSET, cell)
			canvas.draw_line(a, b, edge, 2.0)


## 在物品包围盒内居中写一行字。
static func draw_label(
	canvas: CanvasItem,
	cells: Array[Vector2i],
	anchor: Vector2,
	cell: float,
	text: String,
	font: Font,
	font_size: int,
	color: Color
) -> void:
	if cells.is_empty() or font == null or text.is_empty():
		return
	var mx := Vector2i.ZERO
	for c in cells:
		mx.x = maxi(mx.x, c.x)
		mx.y = maxi(mx.y, c.y)
	var box := Vector2(mx.x + 1, mx.y + 1) * cell
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var pos := anchor + (box - text_size) * 0.5 + Vector2(0, text_size.y * 0.78)
	canvas.draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
