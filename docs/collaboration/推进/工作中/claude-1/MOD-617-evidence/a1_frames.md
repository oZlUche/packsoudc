# MOD-617 真实输入逐帧记录

自然样例：老玩家存档（万神院、自然之神、声望 100、【禁用】1 级），开局屏「preset_offense」，种子 2，开局质变拿【初种】，路径 [2, 12, 3]。
「【直接置位】」= 初种阶段 1 + 待选（自然路线每场新生 0 层，长不到）；走到那一步后的战斗 / 事件界面用测试里的同样收尾（方法调用）；其余全是引擎输入。

## 各趟结果

「换批→再按下」= 换成下一批的那一下松开，到第二次按下发出之间的毫秒数（xvfb 下一帧约 100 ms）。

| 趟 | 先摆初种 | 下一批 | 换批→再按下 ms | picked 信号 | 普通 +N | 新实例 | 窗开 | 末了这一批 | 副本拦下 / 收下 |
|---|---|---|---|---|---|---|---|---|---|
| undrawn_keep_center_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 127 | ["god_nature_seed_keep"] | 0 | 0 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_keep_off_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 107 | ["god_nature_seed_keep", "card_hp_pct"] | 1 | 0 | true | card_regen, god_nature_food_sense, card_hp_pct | — |
| undrawn_keep_off_gap6 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 565 | ["god_nature_seed_keep", "card_hp_pct"] | 1 | 0 | true | card_regen, god_nature_food_sense, card_hp_pct | — |
| undrawn_keep_off_gap30 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 2658 | ["god_nature_seed_keep", "card_hp_pct"] | 1 | 0 | true | card_regen, god_nature_food_sense, card_hp_pct | — |
| undrawn_keep_center_gap6 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 590 | ["god_nature_seed_keep"] | 0 | 0 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_pick_center_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 146 | ["god_nature_seed_pick"] | 0 | 1 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_pick_off_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 138 | ["god_nature_seed_pick"] | 0 | 1 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_pick_off_gap6 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 663 | ["god_nature_seed_pick"] | 0 | 1 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_pick_off_gap30 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 2736 | ["god_nature_seed_pick"] | 0 | 1 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| cached_keep_off_dbl | true | card_regen, god_nature_food_sense, card_hp_pct | 134 | ["god_nature_seed_keep", "card_regen"] | 1 | 0 | false |  | — |
| cached_pick_off_dbl | true | card_regen, god_nature_food_sense, card_hp_pct | 164 | ["god_nature_seed_pick"] | 0 | 1 | true | card_regen, god_nature_food_sense, card_hp_pct | — |
| guard_keep_off_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 100 | ["god_nature_seed_keep", "god_nature_sow"] | 1 | 1 | true | card_regen, god_nature_food_sense, card_hp_pct | 换批后 76 ms 内按下（76 ms） / 2 |
| guard_keep_off_gap6 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 629 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] | 2 | 0 | false |  | 无 / 2 |

## 逐帧时间线

「第几张」= 这一帧指针落在当前这一批的第几张（-1 = 牌缝或牌外）。行是这一帧开头读的状态（上一帧发的事件已处理）。

| 趟 | 帧 | ms | 事件 | 指针 | 第几张 | 悬停 | 焦点 | 获得弹窗 | 这一批 | 普通 +N | picked |
|---|---|---|---|---|---|---|---|---|---|---|---|
| undrawn_keep_center_dbl | 155 | 22563 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_dbl | 156 | 22789 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_dbl | 157 | 22872 | 移到第 1 张（50%） | (682, 519) | 0 | @VBoxContainer@4746/@HBoxContainer@4730/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_dbl | 158 | 22956 | 按下 | (682, 519) | 0 | @VBoxContainer@4746/@HBoxContainer@4730/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_dbl | 159 | 23083 | 松开 | (682, 519) | -1 | Card2/@VBoxContainer@5693/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 160 | 23171 | 按下（双击） | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 161 | 23259 | 松开 | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 162 | 23351 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 163 | 23437 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 164 | 23521 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 165 | 23602 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 166 | 23677 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 167 | 23757 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 168 | 23835 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 169 | 23916 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 170 | 24148 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_dbl | 324 | 39074 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_dbl | 325 | 39258 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_dbl | 326 | 39335 | 移到第 1 张（15%） | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_dbl | 327 | 39413 | 按下 | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_dbl | 328 | 39520 | 松开 | (605, 519) | 0 | Card2/@VBoxContainer@8139/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_dbl | 329 | 39592 | 按下（双击） | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_dbl | 330 | 39721 | 松开 | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 331 | 39791 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 332 | 39859 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 333 | 39928 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 334 | 39996 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 335 | 40064 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 336 | 40134 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 337 | 40205 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 338 | 40275 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 339 | 40449 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 493 | 54478 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap6 | 494 | 54653 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap6 | 495 | 54724 | 移到第 1 张（15%） | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap6 | 496 | 54794 | 按下 | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap6 | 497 | 54900 | 松开 | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 498 | 54971 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 499 | 55047 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 500 | 55123 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 501 | 55200 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 502 | 55276 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 503 | 55359 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 504 | 55436 | 按下 | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 505 | 55579 | 松开 | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 506 | 55664 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 507 | 55745 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 508 | 55827 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 509 | 55908 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 510 | 55988 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 511 | 56070 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 512 | 56151 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 513 | 56232 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 514 | 56437 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 668 | 71225 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap30 | 669 | 71448 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap30 | 670 | 71531 | 移到第 1 张（15%） | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap30 | 671 | 71612 | 按下 | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap30 | 672 | 71728 | 松开 | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 673 | 71804 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 674 | 71882 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 675 | 71962 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 676 | 72038 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 677 | 72125 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 678 | 72212 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 679 | 72298 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 680 | 72387 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 681 | 72479 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 682 | 72564 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 683 | 72649 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 684 | 72733 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 685 | 72817 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 686 | 72902 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 687 | 72986 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 688 | 73074 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 689 | 73161 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 690 | 73244 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 691 | 73325 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 692 | 73405 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 693 | 73488 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 694 | 73577 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 695 | 73659 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 696 | 73741 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 697 | 73828 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 698 | 73912 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 699 | 74001 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 700 | 74092 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 701 | 74183 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 702 | 74271 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 703 | 74367 | 按下 | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 704 | 74507 | 松开 | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 705 | 74588 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 706 | 74666 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 707 | 74743 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 708 | 74820 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 709 | 74896 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 710 | 74968 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 711 | 75043 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 712 | 75118 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 713 | 75353 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_center_gap6 | 867 | 89807 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_gap6 | 868 | 90000 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_gap6 | 869 | 90082 | 移到第 1 张（50%） | (682, 519) | 0 | @VBoxContainer@14595/@HBoxContainer@14579/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_gap6 | 870 | 90165 | 按下 | (682, 519) | 0 | @VBoxContainer@14595/@HBoxContainer@14579/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_gap6 | 871 | 90279 | 松开 | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 872 | 90355 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 873 | 90433 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 874 | 90514 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 875 | 90593 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 876 | 90671 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 877 | 90755 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 878 | 90843 | 按下 | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 879 | 90925 | 松开 | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 880 | 91013 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 881 | 91098 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 882 | 91187 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 883 | 91281 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 884 | 91397 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 885 | 91499 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 886 | 91593 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 887 | 91693 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 888 | 91908 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_pick_center_dbl | 1042 | 105462 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_center_dbl | 1043 | 105671 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_center_dbl | 1044 | 105755 | 移到第 2 张（50%） | (918, 519) | 1 | @VBoxContainer@17041/@HBoxContainer@17025/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_center_dbl | 1045 | 105836 | 按下 | (918, 519) | 1 | @VBoxContainer@17041/@HBoxContainer@17025/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_center_dbl | 1046 | 105981 | 松开 | (918, 519) | -1 | @MarginContainer@17019/@VBoxContainer@17041/@HBoxContainer@17025 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1047 | 106073 | 按下（双击） | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1048 | 106163 | 松开 | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1049 | 106256 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1050 | 106356 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1051 | 106456 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1052 | 106544 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1053 | 106634 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1054 | 106726 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1055 | 106818 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1056 | 106907 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1057 | 107121 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1211 | 121066 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_dbl | 1212 | 121262 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_dbl | 1213 | 121342 | 移到第 2 张（85%） | (995, 519) | 1 | @VBoxContainer@19584/@HBoxContainer@19568/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_dbl | 1214 | 121421 | 按下 | (995, 519) | 1 | @VBoxContainer@19584/@HBoxContainer@19568/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_dbl | 1215 | 121559 | 松开 | (995, 519) | 2 | @MarginContainer@19562/@VBoxContainer@19584/@HBoxContainer@19568 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1216 | 121649 | 按下（双击） | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1217 | 121739 | 松开 | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1218 | 121832 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1219 | 121932 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1220 | 122025 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1221 | 122124 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1222 | 122212 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1223 | 122305 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1224 | 122396 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1225 | 122483 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1226 | 122688 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1380 | 138117 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap6 | 1381 | 138319 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap6 | 1382 | 138395 | 移到第 2 张（85%） | (995, 519) | 1 | @VBoxContainer@22126/@HBoxContainer@22110/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap6 | 1383 | 138472 | 按下 | (995, 519) | 1 | @VBoxContainer@22126/@HBoxContainer@22110/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap6 | 1384 | 138605 | 松开 | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1385 | 138691 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1386 | 138780 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1387 | 138865 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1388 | 138951 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1389 | 139039 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1390 | 139136 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1391 | 139224 | 按下 | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1392 | 139312 | 松开 | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1393 | 139395 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1394 | 139480 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1395 | 139567 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1396 | 139651 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1397 | 139737 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1398 | 139824 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1399 | 139907 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1400 | 139992 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1401 | 140198 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1555 | 155415 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap30 | 1556 | 155600 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap30 | 1557 | 155674 | 移到第 2 张（85%） | (995, 519) | 1 | @VBoxContainer@24669/@HBoxContainer@24653/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap30 | 1558 | 155744 | 按下 | (995, 519) | 1 | @VBoxContainer@24669/@HBoxContainer@24653/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap30 | 1559 | 155874 | 松开 | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1560 | 155957 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1561 | 156041 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1562 | 156118 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1563 | 156199 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1564 | 156280 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1565 | 156360 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1566 | 156448 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1567 | 156528 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1568 | 156611 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1569 | 156695 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1570 | 156778 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1571 | 156861 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1572 | 156948 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1573 | 157042 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1574 | 157132 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1575 | 157221 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1576 | 157311 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1577 | 157403 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1578 | 157489 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1579 | 157577 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1580 | 157671 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1581 | 157759 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1582 | 157847 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1583 | 157935 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1584 | 158025 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1585 | 158114 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1586 | 158204 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1587 | 158295 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1588 | 158387 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1589 | 158480 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1590 | 158570 | 按下 | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1591 | 158662 | 松开 | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1592 | 158752 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1593 | 158843 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1594 | 158931 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1595 | 159020 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1596 | 159117 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1597 | 159206 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1598 | 159296 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1599 | 159383 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1600 | 159586 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| cached_keep_off_dbl | 1662 | 166049 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (564, 547) | -1 | Card1/@VBoxContainer@28283/Body | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_keep_off_dbl | 1663 | 166253 |  | (564, 547) | -1 | Card1/@VBoxContainer@28283/Body | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_keep_off_dbl | 1664 | 166334 | 移到第 1 张（15%） | (605, 547) | 0 | @VBoxContainer@28185/@HBoxContainer@28162/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_keep_off_dbl | 1665 | 166411 | 按下 | (605, 547) | 0 | @VBoxContainer@28185/@HBoxContainer@28162/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_keep_off_dbl | 1666 | 166545 | 松开 | (605, 547) | 0 | Card2/@VBoxContainer@28304/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_keep"] |
| cached_keep_off_dbl | 1667 | 166624 | 按下（双击） | (605, 547) | 0 | @VBoxContainer@28185/@HBoxContainer@28162/Card0 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_keep"] |
| cached_keep_off_dbl | 1668 | 166724 | 松开 | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1669 | 166796 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1670 | 166873 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1671 | 166945 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1672 | 167013 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1673 | 167080 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1674 | 167149 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1675 | 167214 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1676 | 167285 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1677 | 167479 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_pick_off_dbl | 1739 | 173706 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (564, 547) | -1 | Card1/@VBoxContainer@30917/Body | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_pick_off_dbl | 1740 | 173913 |  | (564, 547) | -1 | Card1/@VBoxContainer@30917/Body | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_pick_off_dbl | 1741 | 173993 | 移到第 2 张（85%） | (995, 547) | 1 | @VBoxContainer@30819/@HBoxContainer@30796/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_pick_off_dbl | 1742 | 174071 | 按下 | (995, 547) | 1 | @VBoxContainer@30819/@HBoxContainer@30796/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_pick_off_dbl | 1743 | 174235 | 松开 | (995, 547) | 2 | @MarginContainer@30790/@VBoxContainer@30819/@HBoxContainer@30796 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1744 | 174322 | 按下（双击） | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1745 | 174408 | 松开 | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1746 | 174493 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1747 | 174572 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1748 | 174659 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1749 | 174764 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1750 | 174844 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1751 | 174924 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1752 | 175004 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1753 | 175083 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1754 | 175267 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| guard_keep_off_dbl | 1929 | 189793 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_dbl | 1930 | 189968 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_dbl | 1931 | 190035 | 移到第 1 张（15%） | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_dbl | 1932 | 190103 | 按下 | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_dbl | 1933 | 190204 | 松开 | (605, 547) | 0 | Card2/@VBoxContainer@33501/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1934 | 190276 | 按下（双击） | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1935 | 190351 | 松开 | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1936 | 190422 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1937 | 190496 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1938 | 190579 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1939 | 190661 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1940 | 190737 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1941 | 190809 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1942 | 190886 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1943 | 190964 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1944 | 191176 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1945 | 191253 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1946 | 191332 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1947 | 191412 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1948 | 191490 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1949 | 191575 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1950 | 191654 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1951 | 191736 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1952 | 191815 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1953 | 191894 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1954 | 191977 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1955 | 192056 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1956 | 192140 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1957 | 192221 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1958 | 192303 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1959 | 192379 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1960 | 192459 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1961 | 192537 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1962 | 192619 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1963 | 192704 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1964 | 192784 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1965 | 192866 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1966 | 192949 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1967 | 193032 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1968 | 193115 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1969 | 193197 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1970 | 193281 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1971 | 193366 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1972 | 193448 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1973 | 193530 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1974 | 193611 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1975 | 193693 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1976 | 193786 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1977 | 193880 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1978 | 193962 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1979 | 194041 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1980 | 194122 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1981 | 194205 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1982 | 194283 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1983 | 194362 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1984 | 194437 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1985 | 194511 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1986 | 194594 | 移到第 3 张（50%） | (1036, 547) | 2 | @VBoxContainer@33484/@HBoxContainer@33468/Card2 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1987 | 194670 | 按下 | (1036, 547) | 2 | @VBoxContainer@33484/@HBoxContainer@33468/Card2 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1988 | 194819 | 松开 | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1989 | 194900 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1990 | 194980 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1991 | 195059 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1992 | 195143 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1993 | 195225 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1994 | 195308 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1995 | 195395 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1996 | 195482 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1997 | 195589 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1998 | 195674 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1999 | 195886 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_gap6 | 2174 | 211571 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_gap6 | 2175 | 211782 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_gap6 | 2176 | 211865 | 移到第 1 张（15%） | (605, 547) | 0 | @VBoxContainer@36110/@HBoxContainer@36094/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_gap6 | 2177 | 211948 | 按下 | (605, 547) | 0 | @VBoxContainer@36110/@HBoxContainer@36094/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_gap6 | 2178 | 212062 | 松开 | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2179 | 212145 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2180 | 212232 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2181 | 212317 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2182 | 212404 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2183 | 212489 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2184 | 212577 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2185 | 212659 | 按下 | (605, 547) | 0 | @VBoxContainer@36110/@HBoxContainer@36094/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2186 | 212801 | 松开 | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2187 | 212885 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2188 | 212967 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2189 | 213049 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2190 | 213130 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2191 | 213216 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2192 | 213296 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2193 | 213374 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2194 | 213452 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2195 | 213663 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2196 | 213743 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2197 | 213822 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2198 | 213903 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2199 | 213983 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2200 | 214061 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2201 | 214139 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2202 | 214217 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2203 | 214293 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2204 | 214375 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2205 | 214452 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2206 | 214527 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2207 | 214603 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2208 | 214680 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2209 | 214756 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2210 | 214836 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2211 | 214917 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2212 | 214999 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2213 | 215076 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2214 | 215159 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2215 | 215238 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2216 | 215318 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2217 | 215400 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2218 | 215478 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2219 | 215558 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2220 | 215639 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2221 | 215718 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2222 | 215797 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2223 | 215874 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2224 | 215954 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2225 | 216032 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2226 | 216110 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2227 | 216190 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2228 | 216273 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2229 | 216356 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2230 | 216436 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2231 | 216514 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2232 | 216597 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2233 | 216673 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2234 | 216749 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2235 | 216825 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2236 | 216906 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2237 | 216989 | 移到第 3 张（50%） | (1036, 486) | 2 | @VBoxContainer@36110/@HBoxContainer@36094/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2238 | 217077 | 按下 | (1036, 486) | 2 | @VBoxContainer@36110/@HBoxContainer@36094/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2239 | 217187 | 松开 | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2240 | 217265 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2241 | 217339 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2242 | 217417 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2243 | 217492 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2244 | 217566 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2245 | 217638 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2246 | 217712 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2247 | 217784 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2248 | 217853 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2249 | 217932 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2250 | 218120 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |

截图：undrawn_keep_center_dbl_seed, undrawn_keep_center_dbl_after, undrawn_keep_off_dbl_seed, undrawn_keep_off_dbl_after, undrawn_keep_off_gap6_seed, undrawn_keep_off_gap6_after, undrawn_keep_off_gap30_seed, undrawn_keep_off_gap30_after, undrawn_keep_center_gap6_seed, undrawn_keep_center_gap6_after, undrawn_pick_center_dbl_seed, undrawn_pick_center_dbl_after, undrawn_pick_off_dbl_seed, undrawn_pick_off_dbl_after, undrawn_pick_off_gap6_seed, undrawn_pick_off_gap6_after, undrawn_pick_off_gap30_seed, undrawn_pick_off_gap30_after, cached_keep_off_dbl_seed, cached_keep_off_dbl_after, cached_pick_off_dbl_seed, cached_pick_off_dbl_after, guard_keep_off_dbl_seed, guard_keep_off_dbl_after, guard_keep_off_dbl_active, guard_keep_off_gap6_seed, guard_keep_off_gap6_after, guard_keep_off_gap6_active
