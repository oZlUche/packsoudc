# MOD-631 逐步表

见识为【直接置位】；方法调用那一行玩家路径触发不到。

| 步 | 页签显示 | 键 | 拒因（bargain / level_remove） | 见识 | bargain 级 / level_remove 级 | 派生 buff | meta.changed 累计 | 面板说 | 截图 |
|---|---|---|---|---|---|---|---|---|---|
| 新档，【直接置位】见识 +10，进科技页签 | 说明板 | 不在 | ["facility"] / ["facility"] | 10 | 0 / 0 | [] | 1 |  | 01_locked.jpg |
| 副本提交「bargain」：拒 ["facility"] | 说明板 | 不在 | ["facility"] / ["facility"] | 10 | 0 / 0 | [] | 1 |  |  |
| 【方法调用】开放前 upgrade_tech(level_remove) → true | 说明板 | 不在 | ["facility"] / ["facility"] | 8 | 0 / 1 | ["tech_level_remove_1"] | 2 |  |  |
| 委托页【办理】《第一份勘察记录》→ ok true done true | 说明板 | 不在 | [] / [] | 8 | 0 / 1 | ["tech_level_remove_1"] | 3 |  | 02_after_report.jpg |
| 切走再切回科技页签 | 科技面板 | 点亮（可按） | [] / [] | 8 | 0 / 1 | ["tech_level_remove_1"] | 3 |  | 03_reopen.jpg |
| 按【点亮】（bargain） | 科技面板 | 不在 | ["max"] / [] | 7 | 1 / 1 | ["tech_bargain_1", "tech_level_remove_1"] | 4 | 讨价 点亮了 | 04_lit.jpg |
| 旧键再发一次 pressed | 科技面板 | 不在 | ["max"] / [] | 7 | 1 / 1 | ["tech_bargain_1", "tech_level_remove_1"] | 4 | 讨价 点亮了 |  |
