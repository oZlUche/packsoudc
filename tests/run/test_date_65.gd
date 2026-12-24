extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")

class HoldGate:
    var hold := true
    func gate(_intent: MoveIntent, _first: bool) -> bool:
        if hold:
            hold = false
            return true
        return false


static func run_card(t: TestCase) -> void:
    t.begin("占星师普通专属·赴约：返还、不重复、免费步与挂起")
    var c = NodeScreens._content()
    var kit: LoadoutDef = NodeScreens._kit(c)
    var f := Support.flow(c, "appointment")
    var run := f.begin(c.chapter, kit, 7)
    if run == null:
        t.check(false, "开局")
        return
    f.pick_spawn(run.map.entry_ids[0])
    var travel := run.travel
    var cd := CountdownModule.of(run)
    t.not_null(cd, "默认有倒计时")

    # 真实角色与实时等级：不手填缓存
    run.character_id = &"astrologer"
    var lv := LevelModule.of(run)
    t.not_null(lv, "有等级模块")
    if lv == null:
        Support.cleanup("appointment")
        return
    lv.taken["card_astrologer_appointment"] = 2
    t.eq(cd.appointment_rank(), 2, "实时读到 2 层")

    # 正向：首次付费徒步到已改节点，预览 0，实走净 0
    var next := _unvisited_neighbor(travel, -1)
    t.check(next >= 0, "有未访问邻点")
    if next < 0:
        Support.cleanup("appointment")
        return
    run.map.get_node(next).content["recharted"] = true
    var preview := ActionPreview.of(run, [next])
    t.eq(int(preview.get("countdown", -1)), 0, "预览净倒计时为 0")
    var left_before := cd.left()
    var raw_before := cd.spent_at(travel.clock.total)
    t.check(f.step_to(next), "第一步成功")
    NodeScreens._settle(f)
    var raw_delta := cd.spent_at(travel.clock.total) - raw_before
    t.eq(travel.appointment_used, 1, "赴约次数用掉 1")
    t.eq(travel.appointment_refund_countdown, raw_delta, "返还该步实际倒计时")
    t.eq(cd.left(), left_before, "净倒计时不变")

    # 负向：非首访已改节点，不返还也不占次数
    var visited := _visited_neighbor(travel)
    t.check(visited >= 0, "有已访邻点")
    if visited >= 0:
        run.map.get_node(visited).content["recharted"] = true
        var left_before2 := cd.left()
        var raw_before2 := cd.spent_at(travel.clock.total)
        t.check(f.step_to(visited), "走回已访点")
        NodeScreens._settle(f)
        t.eq(travel.appointment_used, 1, "次数未增加")
        t.eq(travel.appointment_refund_countdown, raw_delta, "返还不增加")
        t.check(cd.left() < left_before2, "倒计时正常减少")
        left_before = left_before2
        raw_before = raw_before2

    # 负向：免费步不占名额、不返还
    var free_before_used := travel.appointment_used
    var free_before_refund := travel.appointment_refund_countdown
    travel.free_step_every = 1
    travel.paid_steps = 1
    var free_next := _unvisited_neighbor(travel, -1)
    t.check(free_next >= 0, "有免费步邻点")
    if free_next >= 0:
        run.map.get_node(free_next).content["recharted"] = true
        var left_before3 := cd.left()
        t.check(f.step_to(free_next), "免费步成功")
        NodeScreens._settle(f)
        t.eq(travel.appointment_used, free_before_used, "免费步没占名额")
        t.eq(travel.appointment_refund_countdown, free_before_refund, "免费步没返点")
        t.eq(cd.left(), left_before3, "免费步不扣倒计时")
    travel.free_step_every = 0

    # 挂起：存读档后正式抵达兑现；原旅行取消不兑现
    var gate := HoldGate.new()
    travel.arrival_gate = Callable(gate, "gate")
    var combo_next := _unvisited_neighbor(travel, -1)
    t.check(combo_next >= 0, "有挂起候选邻点")
    if combo_next >= 0:
        run.map.get_node(combo_next).content["recharted"] = true
        var used_before := travel.appointment_used
        var refund_before := travel.appointment_refund_countdown
        var left_before4 := cd.left()
        var raw_before4 := cd.spent_at(travel.clock.total)
        t.check(travel.step_to(combo_next), "挂起第一步")
        t.check(travel.is_holding(), "已挂起")
        var raw_delta4 := cd.spent_at(travel.clock.total) - raw_before4
        t.eq(travel.appointment_used, used_before, "挂起未兑现")
        t.eq(travel.appointment_refund_countdown, refund_before, "挂起未返点")

        # 模拟读档：重新接上 Callable（不缓存等级）
        var d := travel.to_dict()
        var restored := MapTravel.from_dict(d, travel.graph)
        restored.appointment_rank_provider = travel.appointment_rank_provider
        restored.appointment_delta_provider = travel.appointment_delta_provider
        restored.settlement_hook = travel.settlement_hook
        t.check(restored.is_holding(), "挂起状态存档可恢复")
        t.check(restored.finish_arrival(), "读档后正式抵达")
        t.eq(restored.appointment_used, used_before + 1, "读档后次数 +1")
        t.eq(restored.appointment_refund_countdown, refund_before + raw_delta4, "读档后返点正确")

        t.check(travel.cancel_arrival(), "取消成功")
        t.eq(travel.appointment_used, used_before, "取消不占次数")
        t.eq(travel.appointment_refund_countdown, refund_before, "取消不返点")
        t.eq(cd.left(), left_before4 - raw_delta4, "取消后只花实际移动倒计时")

    # 无卡影响：清掉等级后不应再返还
    lv.taken["card_astrologer_appointment"] = 0
    var no_card_next := _unvisited_neighbor(travel, -1)
    if no_card_next >= 0:
        run.map.get_node(no_card_next).content["recharted"] = true
        var left_before5 := cd.left()
        var used_before5 := travel.appointment_used
        t.check(f.step_to(no_card_next), "无卡步成功")
        NodeScreens._settle(f)
        t.eq(travel.appointment_used, used_before5, "无卡不占名额")
        t.check(cd.left() < left_before5, "无卡正常扣倒计时")

    f.to_main_menu()
    Support.cleanup("appointment")


static func _unvisited_neighbor(travel, exclude: int = -1) -> int:
    for id in travel.available_moves():
        if int(id) == exclude:
            continue
        var n = travel.graph.get_node(id) if travel.graph != null else null
        if n != null and n.state == MapNode.State.UNVISITED and not travel.history.has(int(id)):
            return int(id)
    return -1


static func _visited_neighbor(travel) -> int:
    for id in travel.available_moves():
        if travel.history.has(int(id)):
            return int(id)
    return -1
