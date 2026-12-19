# MOD-618 真实输入逐步记录

自然样例：老玩家存档（万神院、自然之神、声望 100），开局屏「preset_offense」，种子 2，开局质变拿【初种】，路径 [2, 12, 3]。
【直接置位】：见识补到 2（buy）、tech_levels 写 1（set）、初种待选。「方法调用」：科技页切页签选节点、出发后沿样例路径走。其余是引擎鼠标输入。
禁用键列 = [可见, 可按, 文字, 删除模式]；总 / 用 / 剩 来自 LevelModule。

| 趟 | 步 | 输入与说明 | 科技级数 | 派生局外 buff | 开局 buff | 本局记下 | 次数来源 | 总 / 用 / 剩 | 禁用键 | 这一批 | 本局禁用表 |
|---|---|---|---|---|---|---|---|---|---|---|---|
| buy | 新档：科技页锁着（拒绝依据） | 【直接置位】见识 → 2；进基地、科技页、机制树、选中【禁用】（方法调用）；科技设施开着 false；买不了的依据：[]；鼠标点说明窗「知道了」 | 0 | [] | [] | <null> | <null> | <null> | - | - | - |
| buy | 科技页选中【禁用】 | 【直接置位】科技设施开放（commissions.grants 加 tech）；进基地、科技页、机制树、选中【禁用】（方法调用）；科技设施开着 true；买不了的依据：[] | 0 | [] | [] | <null> | <null> | <null> | - | - | - |
| buy | 鼠标点【点亮】 | 鼠标点「升级」（disabled=false） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | <null> | <null> | <null> | - | - | - |
| buy | 出发重走到普通选牌 | 出发、走样例路径（方法调用，同测试） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 0, 1] | [true, true, "禁用 1", false] | card_hp_pct, card_stamina_flat, god_nature_sow | [] |
| buy | 点禁用键 | 鼠标点禁用键（disabled=false） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 0, 1] | [true, true, "禁用 1", true] | card_hp_pct, card_stamina_flat, god_nature_sow | [] |
| buy | 再点一下（取消） | 鼠标点禁用键（disabled=false） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 0, 1] | [true, true, "禁用 1", false] | card_hp_pct, card_stamina_flat, god_nature_sow | [] |
| buy | 点禁用键 → 点第 1 张 | 鼠标点禁用键（disabled=false）；鼠标点第 1 张（card_hp_pct） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 1, 0] | [true, false, "禁用 0", false] | god_nature_rejuv, card_stamina_flat, god_nature_sow | ["card_hp_pct"] |
| buy | 耗尽后再点禁用键 | 鼠标点禁用键（disabled=true） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 1, 0] | [true, false, "禁用 0", false] | god_nature_rejuv, card_stamina_flat, god_nature_sow | ["card_hp_pct"] |
| buy | 【直接置位】初种待选 → 点普通第 1 张 | 【直接置位】初种待选；鼠标点第 1 张（god_nature_rejuv） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 1, 0] | [true, false, "禁用 0", false] | god_nature_seed_keep, god_nature_seed_pick | ["card_hp_pct"] |
| buy | 初种批点禁用键 | 鼠标点禁用键（disabled=true） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 1, 0] | [true, false, "禁用 0", false] | god_nature_seed_keep, god_nature_seed_pick | ["card_hp_pct"] |
| buy | 点「继续培育」 | 鼠标点第 1 张（god_nature_seed_keep） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 1, 0] | [true, false, "禁用 0", false] | god_nature_herb, god_nature_talk, god_nature_poison | ["card_hp_pct"] |
| buy | 回到普通批点禁用键 | 鼠标点禁用键（disabled=true） | 1 | ["tech_level_remove_1"] | ["tech_level_remove_1"] | ["tech_level_remove_1"] | [["tech_level_remove_1", 1]] | [1, 1, 0] | [true, false, "禁用 0", false] | god_nature_herb, god_nature_talk, god_nature_poison | ["card_hp_pct"] |
| set | 出发重走到普通选牌 | 出发、走样例路径（方法调用，同测试） | 1 | [] | [] | [] | [] | [0, 0, 0] | [false, false, "禁用 0", false] | card_hp_pct, card_stamina_flat, god_nature_sow | [] |

截图：buy_tech_locked, buy_tech_before, buy_tech_after, buy_normal, buy_removing, buy_removed, buy_seed, buy_back_normal, set_normal
