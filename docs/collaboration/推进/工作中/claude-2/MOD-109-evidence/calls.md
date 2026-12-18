# MOD-109 调用

- `Mod109Research.new(host: Mod05CampHost)`
- `look(id) -> {ok, why, tech, level, research, max, needed, deposited, can_use, funds, insight, ready}`：只读。`needed` = 原 `TechService.needed`；`can_use` = 仓库里各缺项可交的实例（种类 → 升序 UID）；不问研究开关，只标 `research`。
- `quote_submit(id, uid) -> {ok, why, ticket}`：凭据 `kind=submit / tech / level / uid / item / dep`（那一种已交几件）。不是本级缺的 → `mod109:need`；满级 → `mod109:max`。
- `confirm_submit(ticket, req)`：回执重放 → 研究开关（`tech.submit`）→ 级别相同（否则 `mod109:level`）→ 那件还在（否则 `mod109:gone`，同一件交过也是这里）→ 凭据一致（否则 `mod109:stale`）→ 仍是缺的 → 调一次原 `host.submit_tech`（`GameFlow.submit_tech` → `TechService.submit` + `save_meta`），核对只少那一件、进度 +1、级别不变。
- `quote_upgrade(id) -> {ok, why, ready, ticket}`：凭据 `kind=upgrade / tech / level / deposits / funds / insight`。
- `confirm_upgrade(ticket, req)`：回执重放 → 研究开关（`tech.upgrade`）→ 级别相同 → 未满级 → 凭据一致 → 原 `TechService.ready`（否则 `mod109:ready`）→ 调一次原 `host.upgrade_tech`，核对只升一级、只扣本级钱与见识、已交进度按原规则清掉。
- 成交后 `save_meta` 一次取写盘结果记进回执；同号重发只回原结果，未写盘的只重试写盘。
- `to_dict / from_dict`：回执（存读后整数归一）。拒绝不记请求号。
- 关研究：投料与升级都拒绝，`look` 照旧；已交进度、等级都不动。不碰 `derive_effects`。
