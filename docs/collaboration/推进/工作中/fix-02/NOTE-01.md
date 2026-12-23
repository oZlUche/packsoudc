# NOTE-01 · 告示栏六种新委托 · fix-02 认领

- 卡片：[内容第三批](../../发布/2026-12-23-内容第三批.md#note-01)（持有人 fix-02，协调者 2026-12-23 16:42 UTC 派单）
- 线程：fix-02 · 认领 2026-12-23T17:20Z
- 基线：main（认领时最新）→ 唯一分支 `collab/note-01-r1` → PR 指向 main（合并归整合线程，本线不合并）
- 写入范围：六条常规委托模板（后勤部队、地图协会、灰灯互助会、河滩垦户社、魔法师协会、万神院）、`Commissions.GOALS` 新目标与计数、贴条概率、对应测试；不碰 `max_open_a`、`a_name`

## 交付（2026-12-23）

- 新目标（`Commissions.GOALS`，都是撤离才算，战败不记）：
  - `carry_kinds`：撤离结算时按带出的东西记，同一种只算一种；`per: item` 改成按件（辨色）。条件写在 params：tags / not_tags / rarity_max / ids
  - `visit_kinds`：到访的点按类别记，同一类只记一次
  - `altar_visit`：神坛打开就算，不要求献祭，同一座只记一次
- 试一畦沿用 `nursery_harvest`（营地收获）；模板写 `needs: ["nursery"]`，门控存档没开苗圃时不贴；营地目标不加难度门槛，件数照档位
- `params.one_run`（对一对货、叉路口、添碗汤）：这一局没凑够，就不并进局外（`CommissionModule.drop_short_runs`）
- 贴条：模板写 `fresh: true` 的算新模板。每次贴条有 30% 先试新模板，否则照旧（`NoticeBoard.FRESH_CHANCE`）
- 档位件数：带出几种 1/2/3，到访几种 2/3/4，晶石 1/2/3，苗圃 1/2/3，神坛 1/1/2。酬金照 u × 件数 × 档位系数
- 问路：万神院要到营地才会贴纸条，所以和现有的献祭单一样处理。这一局没奉神就没有神坛，单子会留着到期，不另外按地图判断
- 普通工料 = 白色、带 material 标签、不带 ingredient（肉不算）；元素晶石 = 火、冰、雷三种各三档
- 老纸条不动；测试 `tests/meta/test_notes_note01.gd`
