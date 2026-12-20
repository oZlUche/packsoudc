# MOD-640 科技树页签切换前后【交 k】的有效目标

真实游戏屏：主菜单 → 基地 → 科技页（宿主建的面板，1600×900）。两棵可进入的树：属性成长 / 机制成长（机制只花见识，不收材料）。
布置（局外存档）：搬运 3 级、保险箱 2 级，加宽背架 1 级（2 级要熟皮革 3），加高背架 0 级（1 级要熟皮革 2）；仓库熟皮革按场景放。
工具里选节点、页签、按此刻那颗 = 视口真实点击（等帧排版后按下 + 松开打在按钮此刻位置）；「人工按旧」= 对留住的旧按钮直接发 pressed（工具先试一次真实点击，记在「真实点旧按钮」列）。
已交列 = 加宽 / 加高；库存 = 仓库熟皮革件数。

## 总表

| 场景 | 只交一处 | 拒绝不扣 | 切树 / 选中本身不投料 | 追踪不变 | 宿主人工按旧：交给谁 | 副本核旧凭据 |
|---|---|---|---|---|---|---|
| same_item | 是 | 是 | 是 | 是 | 加宽 +0、加高 +2 | selection_moved（宿主此刻选中 board_rows，副本可交 0，拷贝上交 0） |
| same_item_now | 是 | 是 | 是 | 是 | — | selection_moved（宿主此刻选中 board_rows，副本可交 0，拷贝上交 0） |
| tree_switch | 是 | 是 | 是 | 是 | 加宽 +0、加高 +0 | tree_moved（宿主此刻选中 bargain，副本可交 0，拷贝上交 0） |
| back_tab | 是 | 是 | 是 | 是 | 加宽 +0、加高 +2 | selection_moved（宿主此刻选中 board_rows，副本可交 0，拷贝上交 0） |
| missing | 是 | 是 | 是 | 是 | 加宽 +0、加高 +0 | no_stock（宿主此刻选中 board_cols，副本可交 0，拷贝上交 0） |
| last_one | 是 | 是 | 是 | 是 | 加宽 +0、加高 +0 | need_met（宿主此刻选中 board_rows，副本可交 0，拷贝上交 0） |
| last_one_moved | 是 | 是 | 是 | 是 | 加宽 +0、加高 +0 | selection_moved（宿主此刻选中 board_rows，副本可交 0，拷贝上交 0） |
| reopen | 是 | 是 | 是 | 是（board_cols） | 加宽 +0、加高 +0 | selection_moved（宿主此刻选中 board_rows，副本可交 0，拷贝上交 0） |

## 宿主入口

- `ui/game/tech_panel.gd show_tree`：换页签：重建树、_selected 清空再落到这棵树第一个能点的节点（切回原页不回到先前选的那个）
- `ui/game/tech_panel.gd select / _on_tree_selected`：选中节点；换树时先 show_tree
- `ui/game/tech_panel.gd _refresh`：每次重画右板：【交 k】= submit_many.bind(道具 id, k)，只绑道具与件数，不绑节点
- `ui/game/tech_panel.gd submit_many`：交给按下那一刻的 _selected；逐件 flow.submit_tech
- `core/run/game_flow.gd submit_tech → core/meta/tech_service.gd submit`：还差才收（can_submit），收一件从仓库移走、已交 +1、发 changed（右板重画）
- `core/run/game_flow.gd track_tech`：追踪项写在 meta.tracked_tech，与选中无关
- `save / load`：Mod640Run.save / restore（开关）

## 逐步

### same_item

同材料不同需求：选加宽（要 3）留住【交 3】→ 改选加高（要 2）→ 副本核旧凭据 → 人工按旧按钮。科技设施记为已开放（commissions.grants.tech）；局外存档：科技等级 {"board_cols":1,"board_rows":0,"hauling":3,"safe_box":2}、已交 {}、仓库放 {"tanned_leather":5}（放下 5 件）

| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 选 board_cols | pick | clicked@1017,447 |  | stat → stat | board_rows → board_cols | 8 | 交 2 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 2 | 留住【交 3】 | setup | true |  | stat → stat | board_cols → board_cols | 8 | 交 3 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 3 | 选 board_rows | pick | clicked@641,447 |  | stat → stat | board_cols → board_rows | 8 | 交 3 → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 4 | 副本核旧凭据 cols | copy | selection_moved |  | stat → stat | board_rows → board_rows | 8 | 交 2 → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 5 | 人工按旧【—】（按钮已释放） | old | bound:2 | not_on_screen | stat → stat | board_rows → board_rows | 8 | 交 2 → — | 0 / 0 → 0 / 2 | 5 → 3 | — | 交了 2 件「熟皮革」 | 2 |

副本：凭据 {"have":0,"item":"tanned_leather","k":3,"level":1,"need":3,"node":"board_cols","owned":5,"tree":"stat"}；核对 {"host_target":"board_rows","k":0,"target":"board_cols","why":"selection_moved"}；拷贝上交后 {"copy_deposits":{"board_cols":0,"board_rows":0},"copy_stock":5,"deposits":0,"done":0,"uids":[]}

### same_item_now

同上，但改选后按此刻右板那颗（玩家看得见的）。科技设施记为已开放（commissions.grants.tech）；局外存档：科技等级 {"board_cols":1,"board_rows":0,"hauling":3,"safe_box":2}、已交 {}、仓库放 {"tanned_leather":5}（放下 5 件）

| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 选 board_cols | pick | clicked@1017,447 |  | stat → stat | board_rows → board_cols | 8 | 交 2 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 2 | 留住【交 3】 | setup | true |  | stat → stat | board_cols → board_cols | 8 | 交 3 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 3 | 选 board_rows | pick | clicked@641,447 |  | stat → stat | board_cols → board_rows | 8 | 交 3 → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 4 | 按此刻【交 2】 | now | clicked@1622,429 |  | stat → stat | board_rows → board_rows | 8 | 交 2 → — | 0 / 0 → 0 / 2 | 5 → 3 | — | 交了 2 件「熟皮革」 | 2 |
| 5 | 副本核旧凭据 cols | copy | selection_moved |  | stat → stat | board_rows → board_rows | 8 | — → — | 0 / 2 → 0 / 2 | 3 → 3 | — | 交了 2 件「熟皮革」 | 0 |

副本：凭据 {"have":0,"item":"tanned_leather","k":3,"level":1,"need":3,"node":"board_cols","owned":5,"tree":"stat"}；核对 {"host_target":"board_rows","k":0,"target":"board_cols","why":"selection_moved"}；拷贝上交后 {"copy_deposits":{"board_cols":0,"board_rows":2},"copy_stock":3,"deposits":0,"done":0,"uids":[]}

### tree_switch

切树：选加宽留住按钮 → 换到机制成长（只记切树本身）→ 副本核旧凭据 → 人工按旧按钮。科技设施记为已开放（commissions.grants.tech）；局外存档：科技等级 {"board_cols":1,"board_rows":0,"hauling":3,"safe_box":2}、已交 {}、仓库放 {"tanned_leather":5}（放下 5 件）

| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 选 board_cols | pick | clicked@1017,447 |  | stat → stat | board_rows → board_cols | 8 | 交 2 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 2 | 留住【交 3】 | setup | true |  | stat → stat | board_cols → board_cols | 8 | 交 3 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 3 | 页签 mechanism | tab | clicked@897,74 |  | stat → mechanism | board_cols → bargain | 10 | 交 3 → — | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 4 | 副本核旧凭据 cols | copy | tree_moved |  | mechanism → mechanism | bargain → bargain | 10 | — → — | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 5 | 人工按旧【—】（按钮已释放） | old | bound:0 | not_on_screen | mechanism → mechanism | bargain → bargain | 10 | — → — | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |

副本：凭据 {"have":0,"item":"tanned_leather","k":3,"level":1,"need":3,"node":"board_cols","owned":5,"tree":"stat"}；核对 {"host_target":"bargain","k":0,"target":"board_cols","why":"tree_moved"}；拷贝上交后 {"copy_deposits":{"board_cols":0,"board_rows":0},"copy_stock":5,"deposits":0,"done":0,"uids":[]}

### back_tab

切回原页：选加宽留住 → 机制成长 → 属性成长（选中落回缺省节点，不是加宽）→ 副本 → 人工按旧按钮 → 再选加宽按此刻那颗。科技设施记为已开放（commissions.grants.tech）；局外存档：科技等级 {"board_cols":1,"board_rows":0,"hauling":3,"safe_box":2}、已交 {}、仓库放 {"tanned_leather":5}（放下 5 件）

| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 选 board_cols | pick | clicked@1017,447 |  | stat → stat | board_rows → board_cols | 8 | 交 2 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 2 | 留住【交 3】 | setup | true |  | stat → stat | board_cols → board_cols | 8 | 交 3 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 3 | 页签 mechanism | tab | clicked@897,74 |  | stat → mechanism | board_cols → bargain | 10 | 交 3 → — | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 4 | 页签 stat | tab | clicked@721,74 |  | mechanism → stat | bargain → board_rows | 8 | — → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 5 | 副本核旧凭据 cols | copy | selection_moved |  | stat → stat | board_rows → board_rows | 8 | 交 2 → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | — | — | 0 |
| 6 | 人工按旧【—】（按钮已释放） | old | bound:2 | not_on_screen | stat → stat | board_rows → board_rows | 8 | 交 2 → — | 0 / 0 → 0 / 2 | 5 → 3 | — | 交了 2 件「熟皮革」 | 2 |
| 7 | 选 board_cols | pick | clicked@1017,447 |  | stat → stat | board_rows → board_cols | 8 | — → 交 3 | 0 / 2 → 0 / 2 | 3 → 3 | — | — | 0 |
| 8 | 按此刻【交 3】 | now | clicked@1622,493 |  | stat → stat | board_cols → board_cols | 8 | 交 3 → — | 0 / 2 → 3 / 2 | 3 → 0 | — | 交了 3 件「熟皮革」 | 3 |

副本：凭据 {"have":0,"item":"tanned_leather","k":3,"level":1,"need":3,"node":"board_cols","owned":5,"tree":"stat"}；核对 {"host_target":"board_rows","k":0,"target":"board_cols","why":"selection_moved"}；拷贝上交后 {"copy_deposits":{"board_cols":0,"board_rows":0},"copy_stock":5,"deposits":0,"done":0,"uids":[]}

### missing

缺料：仓库只有 1 件熟皮革，加宽要 3 → 【交 1】；按此刻那颗；再按留住的旧按钮。科技设施记为已开放（commissions.grants.tech）；局外存档：科技等级 {"board_cols":1,"board_rows":0,"hauling":3,"safe_box":2}、已交 {}、仓库放 {"tanned_leather":1}（放下 1 件）

| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 选 board_cols | pick | clicked@1017,447 |  | stat → stat | board_rows → board_cols | 8 | 交 1 → 交 1 | 0 / 0 → 0 / 0 | 1 → 1 | — | — | 0 |
| 2 | 留住【交 1】 | setup | true |  | stat → stat | board_cols → board_cols | 8 | 交 1 → 交 1 | 0 / 0 → 0 / 0 | 1 → 1 | — | — | 0 |
| 3 | 按此刻【交 1】 | now | clicked@1623,493 |  | stat → stat | board_cols → board_cols | 8 | 交 1 → — | 0 / 0 → 1 / 0 | 1 → 0 | — | 交了 1 件「熟皮革」 | 1 |
| 4 | 副本核旧凭据 cols | copy | no_stock |  | stat → stat | board_cols → board_cols | 8 | — → — | 1 / 0 → 1 / 0 | 0 → 0 | — | 交了 1 件「熟皮革」 | 0 |
| 5 | 人工按旧【—】（按钮已释放） | old | bound:0 | not_on_screen | stat → stat | board_cols → board_cols | 8 | — → — | 1 / 0 → 1 / 0 | 0 → 0 | — | 交了 1 件「熟皮革」 | 0 |

副本：凭据 {"have":0,"item":"tanned_leather","k":1,"level":1,"need":3,"node":"board_cols","owned":1,"tree":"stat"}；核对 {"host_target":"board_cols","k":0,"target":"board_cols","why":"no_stock"}；拷贝上交后 {"copy_deposits":{"board_cols":1,"board_rows":0},"copy_stock":0,"deposits":0,"done":0,"uids":[]}

### last_one

最后一件：加高已交 1、仓库 1 件 → 【交 1】；按此刻那颗（交齐、按钮消失）；再按留住的旧按钮。科技设施记为已开放（commissions.grants.tech）；局外存档：科技等级 {"board_cols":1,"board_rows":0,"hauling":3,"safe_box":2}、已交 {"board_rows":{"tanned_leather":1}}、仓库放 {"tanned_leather":1}（放下 1 件）

| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 选 board_rows | pick | clicked@641,447 |  | stat → stat | board_rows → board_rows | 8 | 交 1 → 交 1 | 0 / 1 → 0 / 1 | 1 → 1 | — | — | 0 |
| 2 | 留住【交 1】 | setup | true |  | stat → stat | board_rows → board_rows | 8 | 交 1 → 交 1 | 0 / 1 → 0 / 1 | 1 → 1 | — | — | 0 |
| 3 | 按此刻【交 1】 | now | clicked@1623,429 |  | stat → stat | board_rows → board_rows | 8 | 交 1 → — | 0 / 1 → 0 / 2 | 1 → 0 | — | 交了 1 件「熟皮革」 | 1 |
| 4 | 副本核旧凭据 rows | copy | need_met |  | stat → stat | board_rows → board_rows | 8 | — → — | 0 / 2 → 0 / 2 | 0 → 0 | — | 交了 1 件「熟皮革」 | 0 |
| 5 | 人工按旧【—】（按钮已释放） | old | bound:0 | not_on_screen | stat → stat | board_rows → board_rows | 8 | — → — | 0 / 2 → 0 / 2 | 0 → 0 | — | 交了 1 件「熟皮革」 | 0 |

副本：凭据 {"have":1,"item":"tanned_leather","k":1,"level":0,"need":2,"node":"board_rows","owned":1,"tree":"stat"}；核对 {"host_target":"board_rows","k":0,"target":"board_rows","why":"need_met"}；拷贝上交后 {"copy_deposits":{"board_cols":0,"board_rows":2},"copy_stock":0,"deposits":0,"done":0,"uids":[]}

### last_one_moved

最后一件被别处拿走：仓库 1 件，选加宽留住【交 1】→ 改选加高按此刻那颗（1 件交给加高）→ 副本 → 人工按旧按钮。科技设施记为已开放（commissions.grants.tech）；局外存档：科技等级 {"board_cols":1,"board_rows":0,"hauling":3,"safe_box":2}、已交 {}、仓库放 {"tanned_leather":1}（放下 1 件）

| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 选 board_cols | pick | clicked@1017,447 |  | stat → stat | board_rows → board_cols | 8 | 交 1 → 交 1 | 0 / 0 → 0 / 0 | 1 → 1 | — | — | 0 |
| 2 | 留住【交 1】 | setup | true |  | stat → stat | board_cols → board_cols | 8 | 交 1 → 交 1 | 0 / 0 → 0 / 0 | 1 → 1 | — | — | 0 |
| 3 | 选 board_rows | pick | clicked@641,447 |  | stat → stat | board_cols → board_rows | 8 | 交 1 → 交 1 | 0 / 0 → 0 / 0 | 1 → 1 | — | — | 0 |
| 4 | 按此刻【交 1】 | now | clicked@1623,429 |  | stat → stat | board_rows → board_rows | 8 | 交 1 → — | 0 / 0 → 0 / 1 | 1 → 0 | — | 交了 1 件「熟皮革」 | 1 |
| 5 | 副本核旧凭据 cols | copy | selection_moved |  | stat → stat | board_rows → board_rows | 8 | — → — | 0 / 1 → 0 / 1 | 0 → 0 | — | 交了 1 件「熟皮革」 | 0 |
| 6 | 人工按旧【—】（按钮已释放） | old | bound:0 | not_on_screen | stat → stat | board_rows → board_rows | 8 | — → — | 0 / 1 → 0 / 1 | 0 → 0 | — | 交了 1 件「熟皮革」 | 0 |

副本：凭据 {"have":0,"item":"tanned_leather","k":1,"level":1,"need":3,"node":"board_cols","owned":1,"tree":"stat"}；核对 {"host_target":"board_rows","k":0,"target":"board_cols","why":"selection_moved"}；拷贝上交后 {"copy_deposits":{"board_cols":0,"board_rows":1},"copy_stock":0,"deposits":0,"done":0,"uids":[]}

### reopen

重开：追踪加宽；选加宽留住按钮 → 离开基地再进（新面板，选中落回缺省）→ 副本 → 人工按旧按钮 → 新面板选加高按此刻那颗。科技设施记为已开放（commissions.grants.tech）；局外存档：科技等级 {"board_cols":1,"board_rows":0,"hauling":3,"safe_box":2}、已交 {}、仓库放 {"tanned_leather":5}（放下 5 件）、追踪 board_cols；重开：去开局页再回基地，科技页是新建的面板

| # | 动作 | 类 | 返回 | 真实点旧按钮 | 页签 | 选中（前 → 后） | 树上节点 | 右板按钮（前 → 后） | 已交 加宽 / 加高（前 → 后） | 库存 | 追踪 | 宿主回话 | 发 changed |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 选 board_cols | pick | clicked@1017,447 |  | stat → stat | board_rows → board_cols | 8 | 交 2 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | board_cols | — | 0 |
| 2 | 留住【交 3】 | setup | true |  | stat → stat | board_cols → board_cols | 8 | 交 3 → 交 3 | 0 / 0 → 0 / 0 | 5 → 5 | board_cols | — | 0 |
| 3 | 重开科技页 | setup | true |  | stat → stat | board_cols → board_rows | 8 | 交 3 → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | board_cols | — | 3 |
| 4 | 副本核旧凭据 cols | copy | selection_moved |  | stat → stat | board_rows → board_rows | 8 | 交 2 → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | board_cols | — | 0 |
| 5 | 人工按旧【—】（按钮已释放） | old | freed | not_on_screen | stat → stat | board_rows → board_rows | 8 | 交 2 → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | board_cols | — | 0 |
| 6 | 选 board_rows | pick | clicked@641,447 |  | stat → stat | board_rows → board_rows | 8 | 交 2 → 交 2 | 0 / 0 → 0 / 0 | 5 → 5 | board_cols | — | 0 |
| 7 | 按此刻【交 2】 | now | clicked@1622,429 |  | stat → stat | board_rows → board_rows | 8 | 交 2 → — | 0 / 0 → 0 / 2 | 5 → 3 | board_cols | 交了 2 件「熟皮革」 | 2 |

副本：凭据 {"have":0,"item":"tanned_leather","k":3,"level":1,"need":3,"node":"board_cols","owned":5,"tree":"stat"}；核对 {"host_target":"board_rows","k":0,"target":"board_cols","why":"selection_moved"}；拷贝上交后 {"copy_deposits":{"board_cols":0,"board_rows":0},"copy_stock":5,"deposits":0,"done":0,"uids":[]}

