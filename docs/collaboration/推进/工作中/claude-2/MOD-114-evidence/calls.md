# MOD-114 调用（静态，状态是字典）

- `Mod114Resume.fresh(trip) -> st`：`{m85（MOD-85 状态）, plan, fight, done}`。
- `plan(st, p, cfg, path)`：用 MOD-85 报价（凭据）存计划 `{dest, path, walked, at, chapter, q, need_ok}`，不移动。报价不成（关报价、路不通）→ `mod114:quote`。
- `go(st, p, cfg, req)`：按当前报价走第一步（`Mod85Route.step`，一步一结，路标只结一次）。成后：已走段 +1、余程 −1；第一次到战斗点（MOD-67 行里 `fight`）→ 暂停（`paused`）；否则自动 `next` 续报（不移动）；走到终点收掉计划。同号重发回原回执（`replay`），同号用在别处 → `mod114:other`。
- `next(st, p, cfg)`：余程续算。余程各步 `{to, why, time, marker}` 与上一份报价剩下的部分相同 → `auto`；不同 → `mod114:diff` + `diff {was, now}`，须 `accept` 才能再走；换章 → `mod114:chapter`、位置不对 → `mod114:moved`，两者都作废余程。
- `accept(st)`：认可当前（变了的）报价。
- `fight_done(st, p, cfg)`：战后按当前位置重新核路；余程已空 = `arrived`。
- `walk(st, p, cfg, req, to)`：普通行走（关报价时不带凭据；开报价时 MOD-85 要路径凭据）。
- 战斗中（`st.fight` 非空）：`plan / next / accept / go / walk` 一律 `mod114:fight`，什么都不请求、不移动。
- `to_dict / from_dict`：含 MOD-85 状态、计划、战斗暂停与回执；读回整数归一。
