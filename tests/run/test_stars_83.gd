extends RefCounted

const StarRedraw := preload('res://core/run/star_redraw.gd')

static func run_card(t: TestCase) -> void:
    t.begin('star_redraw 候选横排刷新与验证')
    _test_start_visible(t)
    _test_replace_one(t)
    _test_replace_failure(t)
    _test_no_mutation(t)
    _test_json_roundtrip(t)
    _test_valid_negative(t)
    _test_start_negative(t)
    _test_bounds(t)
    _test_reachability_regressions(t)

static func _pool_full() -> Array:
    var pool: Array[String] = ['battle', 'search', 'event', 'shop', 'rest', 'chest']
    return pool

static func _cards(state: Dictionary) -> Array:
    return state['cards'] as Array

static func _test_start_visible(t: TestCase) -> void:
    var pool: Array = _pool_full()
    var s0: Dictionary = StarRedraw.start(pool, 0)
    var c0: Array = _cards(s0)
    t.eq(c0.size(), 3, 'rank0 可见三张')
    t.eq(String(c0[0]), 'battle', 'rank0 第一张是 battle')
    t.eq(String(c0[1]), 'search', 'rank0 第二张是 search')
    t.eq(String(c0[2]), 'event', 'rank0 第三张是 event')
    t.eq(int(s0['left']), 0, 'rank0 不能替换')
    t.eq(int(s0['cursor']), 3, 'rank0 游标为 3')
    t.check(StarRedraw.valid(pool, s0, 0), 'rank0 状态有效')

    var s2: Dictionary = StarRedraw.start(pool, 2)
    t.eq(int(s2['left']), 2, 'rank2 可替换两次')
    t.eq(int(s2['cursor']), 3, 'rank2 游标仍为 3')
    t.check(StarRedraw.valid(pool, s2, 2), 'rank2 状态有效')
    t.check(not StarRedraw.valid(pool, s2, 1), 'rank1 错配拒绝')

    var mixed: Array = [StringName('battle'), StringName('search'), StringName('event'), StringName('shop')]
    var sm: Dictionary = StarRedraw.start(mixed, 1)
    var cm: Array = _cards(sm)
    t.eq(String(cm[0]), 'battle', 'StringName 池首项转换为字符串')
    t.eq(String(cm[2]), 'event', 'StringName 池第三项转换为字符串')
    t.eq(int(sm['left']), 1, '混合池剩余替换一次')

static func _test_replace_one(t: TestCase) -> void:
    var pool: Array = _pool_full()
    var s2: Dictionary = StarRedraw.start(pool, 2)
    var r1: Dictionary = StarRedraw.replace_one(pool, s2, 0)
    var c1: Array = _cards(r1)
    t.eq(String(c1[0]), 'shop', '索引0替换为下一候选 shop')
    t.eq(String(c1[1]), 'search', '索引1保持 search')
    t.eq(String(c1[2]), 'event', '索引2保持 event')
    t.eq(int(r1['left']), 1, '替换一次后 left 减一')
    t.eq(int(r1['cursor']), 4, '替换一次后游标前进')
    t.check(StarRedraw.valid(pool, r1, 2), '替换一次后状态有效')

    var r2: Dictionary = StarRedraw.replace_one(pool, r1, 0)
    var c2: Array = _cards(r2)
    t.eq(String(c2[0]), 'rest', '连续刷新同位下一候选 rest')
    t.eq(String(c2[1]), 'search', '连续刷新后索引1仍不动')
    t.eq(String(c2[2]), 'event', '连续刷新后索引2仍不动')
    t.eq(int(r2['left']), 0, '连续刷新两次后无剩余')
    t.check(StarRedraw.valid(pool, r2, 2), '连续刷新后状态有效')
    t.eq(StarRedraw.replace_one(pool, r2, 0), {}, '无剩余替换失败')

    var seen: Array[String] = ['battle', 'search', 'event', 'shop']
    var new_card: String = String(c2[0])
    t.check(not seen.has(new_card), '刷新结果不会回到已见类型')

    var si: Dictionary = StarRedraw.start(pool, 2)
    var ri: Dictionary = StarRedraw.replace_one(pool, si, 2)
    t.eq(String((_cards(ri))[2]), 'shop', '替换右侧索引也取下一候选')

static func _test_replace_failure(t: TestCase) -> void:
    var pool: Array = _pool_full()
    var s2: Dictionary = StarRedraw.start(pool, 2)
    t.eq(StarRedraw.replace_one(pool, s2, -1), {}, '负索引失败')
    t.eq(StarRedraw.replace_one(pool, s2, 3), {}, '超界索引失败')
    var s0: Dictionary = StarRedraw.start(pool, 0)
    t.eq(StarRedraw.replace_one(pool, s0, 0), {}, 'rank0 不能替换')
    var bad_left: Dictionary = s2.duplicate(true)
    bad_left['left'] = 1.5
    t.eq(StarRedraw.replace_one(pool, bad_left, 0), {}, '小数 left 替换失败')
    var future: Dictionary = s2.duplicate(true)
    var future_cards: Array = future['cards'] as Array
    future_cards[0] = 'shop'
    future['cards'] = future_cards
    t.eq(StarRedraw.replace_one(pool, future, 0), {}, '未来候选篡改替换失败')

static func _test_no_mutation(t: TestCase) -> void:
    var pool: Array = _pool_full()
    var s2: Dictionary = StarRedraw.start(pool, 2)
    var before_cards: Array = (_cards(s2)).duplicate()
    var before_left: int = int(s2['left'])
    var before_cursor: int = int(s2['cursor'])
    var r: Dictionary = StarRedraw.replace_one(pool, s2, 1)
    var after_cards: Array = _cards(s2)
    t.eq(after_cards.size(), before_cards.size(), '输入 state 卡片数量不变')
    t.eq(String(after_cards[1]), String(before_cards[1]), '输入 state 卡片内容不变')
    t.eq(int(s2['left']), before_left, '输入 state left 不变')
    t.eq(int(s2['cursor']), before_cursor, '输入 state cursor 不变')
    t.eq(String((_cards(r))[1]), 'shop', '返回值替换位置已更新为 shop')

static func _test_json_roundtrip(t: TestCase) -> void:
    var pool: Array = _pool_full()
    var s2: Dictionary = StarRedraw.start(pool, 2)
    var r1: Dictionary = StarRedraw.replace_one(pool, s2, 0)
    var json: String = JSON.stringify(r1)
    var parsed: Variant = JSON.parse_string(json)
    var restored: Dictionary = parsed as Dictionary
    t.check(StarRedraw.valid(pool, restored, 2), 'JSON 恢复后状态有效')
    var r2: Dictionary = StarRedraw.replace_one(pool, restored, 1)
    t.eq(String((_cards(r2))[1]), 'rest', 'JSON 续读后继续替换索引1')
    t.eq(int(r2['left']), 0, 'JSON 续读后 left 归零')
    t.check(StarRedraw.valid(pool, r2, 2), 'JSON 续读后状态有效')

static func _test_valid_negative(t: TestCase) -> void:
    var pool: Array = _pool_full()
    var s2: Dictionary = StarRedraw.start(pool, 2)
    t.check(not StarRedraw.valid(pool, {}, 2), '拒绝空状态')

    var bad_rank: Dictionary = s2.duplicate(true)
    t.check(not StarRedraw.valid(pool, bad_rank, 1), '拒绝 rank 错配')
    t.check(not StarRedraw.valid(pool, bad_rank, 3), '拒绝非法 rank')

    var bad_left: Dictionary = s2.duplicate(true)
    bad_left['left'] = 3.0
    t.check(not StarRedraw.valid(pool, bad_left, 2), 'left 超过上限拒绝')

    var bad_left_frac: Dictionary = s2.duplicate(true)
    bad_left_frac['left'] = 1.5
    t.check(not StarRedraw.valid(pool, bad_left_frac, 2), 'left 小数拒绝')

    var bad_cursor: Dictionary = s2.duplicate(true)
    bad_cursor['cursor'] = 4.0
    t.check(not StarRedraw.valid(pool, bad_cursor, 2), 'cursor 与 left 错序拒绝')

    var future: Dictionary = s2.duplicate(true)
    var future_cards: Array = future['cards'] as Array
    future_cards[0] = 'shop'
    future['cards'] = future_cards
    t.check(not StarRedraw.valid(pool, future, 2), '未来候选篡改拒绝')

    var dup_cards: Dictionary = s2.duplicate(true)
    var dup_cards_arr: Array = dup_cards['cards'] as Array
    dup_cards_arr[0] = dup_cards_arr[1]
    dup_cards['cards'] = dup_cards_arr
    t.check(not StarRedraw.valid(pool, dup_cards, 2), '重复可见类型拒绝')

    var bad_type: Dictionary = s2.duplicate(true)
    var bad_type_cards: Array = bad_type['cards'] as Array
    bad_type_cards[0] = 'unknown'
    bad_type['cards'] = bad_type_cards
    t.check(not StarRedraw.valid(pool, bad_type, 2), '非法可见类型拒绝')

    var wrong_cursor: Dictionary = s2.duplicate(true)
    wrong_cursor['cursor'] = 1.0
    t.check(not StarRedraw.valid(pool, wrong_cursor, 2), 'cursor 过小拒绝')

static func _test_start_negative(t: TestCase) -> void:
    t.eq(StarRedraw.start([], 0), {}, '空池返回空')
    t.eq(StarRedraw.start([1, 2, 3], 2), {}, '非字符串池返回空')
    t.eq(StarRedraw.start(['battle', 'search', 'shop', 'shop'], 2), {}, '重复池返回空')
    t.eq(StarRedraw.start(['battle', 'search', 'unknown'], 2), {}, '未知类型池返回空')
    t.eq(StarRedraw.start(['battle', 'search', 'shop'], -1), {}, '负 rank 返回空')
    t.eq(StarRedraw.start(['battle', 'search', 'shop'], 3), {}, '过大 rank 返回空')

static func _test_bounds(t: TestCase) -> void:
    var pool3: Array = ['battle', 'rest', 'chest']
    var s3: Dictionary = StarRedraw.start(pool3, 2)
    t.eq((_cards(s3)).size(), 3, '三项全部展示')
    t.eq(int(s3['left']), 0, '三项无剩余 left')
    t.check(StarRedraw.valid(pool3, s3, 2), '三项状态有效')
    t.eq(StarRedraw.replace_one(pool3, s3, 0), {}, '三项不可替换')

    var pool2: Array = ['battle', 'shop']
    var s2: Dictionary = StarRedraw.start(pool2, 2)
    t.eq((_cards(s2)).size(), 2, '两项全部展示')
    t.eq(int(s2['left']), 0, '两项无剩余 left')
    t.eq(StarRedraw.replace_one(pool2, s2, 0), {}, '两项不可替换')

    var pool1: Array = ['chest']
    var s1: Dictionary = StarRedraw.start(pool1, 2)
    t.eq((_cards(s1)).size(), 1, '单候选全部展示')
    t.check(StarRedraw.valid(pool1, s1, 2), '单候选状态有效')

static func _test_reachability_regressions(t: TestCase) -> void:
    var pool: Array = ['rest', 'shop', 'search', 'event', 'chest']
    var start2: Dictionary = StarRedraw.start(pool, 2)

    var reversed: Dictionary = start2.duplicate(true)
    var rev_cards: Array = reversed['cards'] as Array
    rev_cards.reverse()
    reversed['cards'] = rev_cards
    t.check(not StarRedraw.valid(pool, reversed, 2), '初始横排反转后非法')
    t.eq(StarRedraw.replace_one(pool, reversed, 0), {}, '反转状态不可替换')

    var tampered: Dictionary = start2.duplicate(true)
    tampered['cursor'] = 4
    tampered['left'] = 1
    t.check(not StarRedraw.valid(pool, tampered, 2), '仅推进游标但未替换非法')
    t.eq(StarRedraw.replace_one(pool, tampered, 0), {}, '未替换推进游标不可替换')

    var after: Dictionary = StarRedraw.replace_one(pool, start2, 0)
    t.check(StarRedraw.valid(pool, after, 2), '合法刷新后状态有效')
    t.eq(String((_cards(after))[0]), 'event', '合法刷新后首项为 event')
    t.eq(int(after['left']), 1, '合法刷新后 left 剩余一次')
