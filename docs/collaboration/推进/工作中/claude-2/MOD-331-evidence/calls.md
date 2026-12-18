# MOD-331 调用说明

- `Mod331StackMerge.merge_why(a, b)`：照 `ItemStack.can_merge` 的顺序给第一个不能叠的原因：`null_item`、`same_instance`、`not_stackable`、`diff_id`、`diff_state`（价值 / 提炼加重 / 宝石化倍率有一项不同）；空 = 能叠。
- `totals(c)`：一个容器里逐件 `ItemValue.of_instance` 与 `ItemWeight.of_in` 之和（`{value, weight, count}`，包也算在内）。
- `new().look(a, a_home, b, b_home, db)`：在两边容器的副本上（`GridInventory.from_dict`；没给目标容器时只复制目标本身）真叠一次，原物不动。返回 `ok, code, original_ok（原函数会不会叠）, keep_uid（目标）, gone_uid（来源）, count_a, count_b, count_after, before, after, same_home, no_target_home, ticket`。比原函数多查一条：给了目标容器但目标不在里面 → `target_missing`（原函数不查，照叠、通知的是那个错的容器）。
- `submit(a, a_home, b, b_home, db, ticket, req := "")`：重查、对凭据（两件 UID 与件数、两个容器）不一致 → `stale`；过了就调原 `ItemStack.merge`，数两边容器的 `changed` 通知，记叠后总量。同一请求号再交照回执（`replayed`），不叠第二次；不带请求号再交时来源已经不在容器里 → `source_missing`。
- 调用方保证（原函数）：传来源容器且来源在里面；目标容器可以不传，不传就不通知目标所在的容器；传了也不核对目标在不在里面。本卡把这两条标出（`no_target_home`）或拒（`target_missing`）。
- 开关键名 `inventory.stack_merge`（常量，供一线接线；本卡不读不写配置）。
