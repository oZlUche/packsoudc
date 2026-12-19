## MOD-594 普通选牌：展示到确认之间的资格变化

配置：自由模式，无信仰，质变位记成用完，经验给到 3 级（欠两次普通选牌）。「强制」= 直接改模块状态或牌表副本，不是玩家走得到的路。
命令：`godot --headless --path . --script res://tools/mod_594_drift_table.gd -- --seeds=40`

| 用例 | 可达 | 摆着的 | 失效（原因） | 再打开 | 复核 | pick 实际 | 拒绝后合法操作 | 变化 |
|---|---|---|---|---|---|---|---|---|
| valid | 真实可达 | ["card_stamina_flat", "card_vitality", "card_next_search"] | 无 | 同一批 | 接受 card_stamina_flat | card_stamina_flat | ["选合格的 [1, 2]"] | picks_done 0→1，pending 2→1，信号 ["card_stamina_flat"] |
| requires | 真实可达（扔掉武器） | ["card_stamina_flat", "card_crit_damage", "card_next_search"] | card_crit_damage（背包里缺前置道具） | 同一批 | 拒绝（背包里缺前置道具） | card_crit_damage | ["选合格的 [0, 2]"] | picks_done 0→1，pending 2→1，信号 ["card_crit_damage"] |
| max | 强制 | ["card_stamina_flat", "card_vitality", "card_next_search"] | card_stamina_flat（到次数上限） | 同一批 | 拒绝（到次数上限） | card_stamina_flat | ["选合格的 [1, 2]"] | picks_done 0→1，pending 2→1，信号 ["card_stamina_flat"] |
| excludes | 强制 | ["card_stamina_flat", "card_vitality", "card_next_search"] | card_stamina_flat（互斥牌已拿） | 同一批 | 拒绝（互斥牌已拿） | card_stamina_flat | ["选合格的 [1, 2]"] | picks_done 0→1，pending 2→1，信号 ["card_stamina_flat"] |
| removed | 强制 | ["card_stamina_flat", "card_vitality", "card_next_search"] | card_stamina_flat（已移除） | 同一批 | 拒绝（已移除） | card_stamina_flat | ["选合格的 [1, 2]"] | picks_done 0→1，pending 2→1，信号 ["card_stamina_flat"] |
| empty | 强制 | ["card_stamina_flat", "card_vitality", "card_next_search"] | 无 | 变了 ["card_stamina_flat", "card_vitality"] | 拒绝（空位） | 什么也没拿 | ["选合格的 [0, 1]"] | ，无信号 |
| all_removed | 强制 | ["card_stamina_flat", "card_vitality", "card_next_search"] | card_stamina_flat（已移除）；card_vitality（已移除）；card_next_search（已移除） | 同一批 | 拒绝（已移除） | card_stamina_flat | 无 | picks_done 0→1，pending 2→1，信号 ["card_stamina_flat"] |
| convert | 真实可达（改信） | ["card_carry", "card_regen", "card_rest"] | 无 | 重抽 [&"card_regen", &"card_stamina_flat", &"card_hp_pct"] | 接受 card_regen | card_regen | ["选合格的 [1, 2]"] | picks_done 0→1，pending 2→1，信号 ["card_regen"] |

### 暴露面：种子 1–40，棋盘上有武器时第一次摆牌含要武器的牌

40 局里 32 局第一批含要武器的牌（{ "card_crit_damage": 10, "card_weapon_damage": 12, "card_crit_chance": 11, "card_weapon_haste": 9, "card_weapon_cost": 4 }）。这些局摆出来以后扔掉全部武器，那张就失效但照摆、照拿。
