# MAP05-B · 寒意与火堆 · fix-02 认领

- 卡片：[内容第七批](../../发布/2026-12-23-内容第七批.md#map05-b)；设计：[冰封渡口](../../../../plans/2026-12-23-map-05-frozen-ford.md)「寒意与火堆」
- 线程：fix-02 · 认领 2026-12-23T19:12Z
- 基线：MAP05-A 分支（#3087，0d6282cb0）+ 最新 main → 唯一分支 `collab/map05-b-r1` → PR 指向 main（MAP05-A 先进；合并归整合线程）
- 写入范围：章节上的寒意规则、寒意模块与存档、顶栏一格、开战【寒冷】、火堆棋盘和点火、对应测试

## 交付

- 报告：[MAP05-B 开发自测](../../../../reports/testing/2026-12-23-map05-b.md)
- 火堆由 2×2 改成 3×2（设计线 12-23 确认）：原尺寸放不下挂毯、木雕神像等点名可燃的东西
- 给后面几张卡的接口：
  - MAP05-E 手炉：`ChillModule.of(run).spare = func(nth: int, commit: bool) -> bool`。寒意要升级时调用；`commit` 为假只问能不能抵（走路预告用），为真才烧掉一件。慢燃木的编号 `slowburn_wood` 已写进固定降 2 级的名单
  - MAP05-D 战前敌情：`ChillModule.of(run).level` 和 `opening_stacks()`；没有寒意的章节 `of` 返回 null
