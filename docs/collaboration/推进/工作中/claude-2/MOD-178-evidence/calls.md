# MOD-178 调用

- `Mod178TechTarget.choose(f, id, mode = "toggle") -> {ok, why, before, after, wrote}`：只管写追踪目标。
  - `toggle`：原按钮语义，同一项再点 = 取消；`set`：设为这一项，同项再设不变；`clear`：清除。
  - 查不到的项 `mod178:unknown`、只读位 `mod178:read_only`、不认的写法 `mod178:bad_mode`：都不动。
  - 值没变：`ok` 但 `wrote = false`，不写盘、不发 changed。
  - `MetaSave.write` 失败：退回原值、不发 changed，`mod178:save_failed`；同一次调用再来即重试。
  - 写成：发一次 `meta.changed`。
  - 满级的项照原规则可以追踪（那一行为空）。
- `view(f, hint_on = true) -> {tracked, valid, maxed, short, line, hint}`：只读投影。
  - `short` = 原 `TechTarget.shortfall`；`line` = 原 `TechTarget.line`（与 `GameFlow.tech_target_line()` 相同）。
  - `hint_on = false`：只是不给 `line`，追踪值与还差照给，偏好不清。
  - 不扣料、不升级、不动见识、不发 changed（测试里查 12 次，局外 `to_dict` 一字不差）。
- 不改：科技购买 / 研究（`upgrade_tech` 不看提示）、结算、局外存档格式（仍是 `tracked_tech` 一个字段）。
