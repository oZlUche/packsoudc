# MOD-136 调用

- `Mod136ResearchDrop.new(host: Mod05CampHost)`
- `lift(uid) -> {ok, why, uid, item}`：从仓库拿起一件（`Warehouse.remove`，记原页；原位、朝向在实例里）。手上已有 → `mod136:busy`；不在仓库 → `mod136:gone`。不问研究开关，不写盘，不算已交。
- `holding() -> int`：手上那件的 UID，空手 -1。
- `quote(id) -> {ok, why, ticket}`：只读。凭据 `tech / level / uid / item / need`（本级这种还差几件）`/ dep`（已交几件）。空手 → `mod136:empty`；无此科技 → `mod136:tech`；满级 → `mod136:max`；这种已交满或不需要 → `mod136:need`。换科技 = 对另一项再报一次，手上那件不动。
- `drop(ticket, req)`：回执重放（同号异凭据 `mod136:req`，手上照旧）→ 空手 `mod136:empty` → 凭据 UID 不是手上这件 `mod136:other`（同名另一件也在这里）→ UID 已交过 `mod136:given` → 研究开关（`tech.submit`，拒绝带 `mod05:` 前缀）→ 科技 / 满级 / 级别 → 还差（否则 `mod136:need`）→ 凭据一致（否则 `mod136:stale`）→ 调一次原 `TechService.deposit`，核对已交 +1、仓库件数不变（不再扣件）、那件不在仓库、各科技等级不变；记 `given[UID]`，清手，`save_meta` 一次，写盘结果记进回执。
- 上面任何一步被拒（`req` 除外）都把手上那件交还：`back = home`（原页原位原朝向）→ `moved`（原位被占，`try_add` 找空位，不加页）→ `stranded`（仍放不下：`stranded` 留 `{uid, item, why}`，不丢）。
- `cancel() -> {ok, why, back}`：撤销，同上交还。
- `to_dict / from_dict`：手上那件（实例字典）、已交 UID、待处理、回执；存读后整数归一。
- 已学效果（`derive_effects`）、正式拖拽组件、仓库界面本卡不碰。
