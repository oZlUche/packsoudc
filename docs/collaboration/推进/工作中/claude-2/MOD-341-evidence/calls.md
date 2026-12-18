# MOD-341 调用说明

- 口径：`Mod341RecipeReach.NEW`（新档 = 原 `reachable(..., open = true)`：锁着的道具不算外部来源、要科技的配方不打）与 `FULL`（全开 = `open = false`）。
- `trace(items, recipes, merges, ext, open)`：照原闭包的同一顺序做不动点，记下每件怎么来的：`id → {round, how: ext | smith | merge, sources | recipe, uses: [{slot, id, need}]}`。键集合与原 `reachable` 一样（`explain` 的 `same` 核这一点）。
- `chain(id, trc)`：第一条可达链，按依赖先后排，终点是那一件；拿不到 = 空。
- `why_not(id, items, recipes, merges, ext, trc, open)`：拿不到的原因，逐层往下追（最深 8 层）：`no_def`、`locked`（新档：有外部来源但要解锁成就，带 `gate`）、`no_source`（无外部来源、无配方产它）、`loop`（往下追回到自己，带 `cycle`）、配方级 `tech` / `missing`（带 `need` 与下一层 `sub`）、格级 `no_item`。`why_line` 压成一行。
- `explain(items, enemies, recipes?, merges?, ext?)`：跑原 `MaterialSupplyAudit.audit`，每格加两口径的 `{ok, id（第一件拿得到的）, chain, why}`；`trace`、`same`、`audit` 一并返回。
- `recipe_view(rd, trc, open)`：一张配方的产物拿不拿得到、是不是这张配方做出（`made_here`）、新档是否被科技挡（`tech_blocked`）、产物的链。
- `fill(rd, have, items)`：件数凑没凑够。`have` = 道具 id → 件数；固定料要那个 id 够数，材料格一件顶一格，门槛高的格先挑、挑够格的最低档。返回 `{ok, short: [{slot, need, got}], used}`。来源存在（`chain` 非空）不等于这份件数够。
- 开关键名 `smith.recipe_reach`（常量，供一线接线；本卡不读不写配置）。
