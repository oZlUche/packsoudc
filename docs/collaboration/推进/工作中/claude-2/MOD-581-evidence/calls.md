# MOD-581 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 鼠标进来 | `MapView._gui_input` | 右键按下：先发 `right_pressed`，再 `press(to_canvas(pos), 右键)`；左键按下只记位置，松开时没拖过才 `press(…, 左键, 按下时的 Shift)`；滚轮缩放、中键拖动不点东西 |
| 先点后线 | `MapView.press` | `node_at` 有点就发 `node_pressed(id, 键, Shift)`；没有点才 `edge_at`，有就发 `edge_pressed(edge, 键)`；再没有是空位 / `empty_pressed` |
| 点的命中 | `MapView.node_at` | 按 `positions()` 的次序，第一个离得不超过 (节点半径 + 2) / 缩放 的点（不是最近的那个） |
| 线的命中 | `MapView.edge_at` | 按 `graph.edges` 的次序，第一条「两头连成的直线」离得不超过 选边半径 6 / 缩放 的边（不是最近的那条，也不看画出来的形状） |
| 线怎么画 | `MapView._draw` → 传送 `MapLayout.draw_portal`（直线虚线）；岔路口（三 / 四点互连，`merge_junctions` 默认开）走 a → 路口中心 → b；其余 `RingLayoutBase.edge_points`：同一环上的两点画成沿环的圆弧 | 画出来的线和命中用的直线不是一回事 |
| 右键删 | `MapEditor._on_edge_pressed` → `remove_edge(edge)` | 删信号里那个对象；右键压着点时 `_on_node_pressed` 只认左键，什么都不做 |
| Shift 连 / 拆 | `MapEditor._on_node_pressed`（左键、Shift、有选中且不是同一点）→ `toggle_edge(选中, 点到)` | `edge_between(a, b)` 再 `edge_between(b, a)`（都不分方向、不分种类，取先加入的那条）：有就删，没有就按模式连普通路或传送 |
| 边序会变 | `MapEditor._set_graph` / 改完后的 `_revalidate` → `validation()` → 生成器 `validate` → `MapGenerator.run_without_portals` | 先拿掉全部传送、校验完再追加回去：传送总被挪到边表末尾 |
| 本卡 | `core/run/mod_581/`：`Mod581EdgePick`（接视图三个信号；`click` 喂真实鼠标事件、`shift_link`、`emit_edge` 手发；`hits` 独立算点 / 看得见的线 / 命中用的直线；`drawn` 按视图的画法给折线；`sweep` 真实图每条边画出来的中点）、`Mod581Survey`（真实图与人工重叠图的整套点击、交换边序对照） | 不改编辑器与视图，不写文件 |
