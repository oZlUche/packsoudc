# MOD-617 真实输入逐帧记录

自然样例：老玩家存档（万神院、自然之神、声望 100、【禁用】1 级），开局屏「preset_offense」，种子 2，开局质变拿【初种】，路径 [2, 12, 3]。
「【直接置位】」= 初种阶段 1 + 待选（自然路线每场新生 0 层，长不到）；走到那一步后的战斗 / 事件界面用测试里的同样收尾（方法调用）；其余全是引擎输入。

## 各趟结果

「换批→再按下」= 换成下一批的那一下松开，到第二次按下发出之间的毫秒数（xvfb 下一帧约 100 ms）。

| 趟 | 先摆初种 | 下一批 | 换批→再按下 ms | picked 信号 | 普通 +N | 新实例 | 窗开 | 末了这一批 | 副本拦下 / 收下 |
|---|---|---|---|---|---|---|---|---|---|
| undrawn_keep_center_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 130 | ["god_nature_seed_keep"] | 0 | 0 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_keep_off_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 140 | ["god_nature_seed_keep", "card_hp_pct"] | 1 | 0 | true | card_regen, god_nature_food_sense, card_hp_pct | — |
| undrawn_keep_off_gap6 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 662 | ["god_nature_seed_keep", "card_hp_pct"] | 1 | 0 | true | card_regen, god_nature_food_sense, card_hp_pct | — |
| undrawn_keep_off_gap30 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 2628 | ["god_nature_seed_keep", "card_hp_pct"] | 1 | 0 | true | card_regen, god_nature_food_sense, card_hp_pct | — |
| undrawn_keep_center_gap6 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 580 | ["god_nature_seed_keep"] | 0 | 0 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_pick_center_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 142 | ["god_nature_seed_pick"] | 0 | 1 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_pick_off_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 127 | ["god_nature_seed_pick"] | 0 | 1 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_pick_off_gap6 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 753 | ["god_nature_seed_pick"] | 0 | 1 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| undrawn_pick_off_gap30 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 2811 | ["god_nature_seed_pick"] | 0 | 1 | true | card_hp_pct, card_stamina_flat, god_nature_sow | — |
| cached_keep_off_dbl | true | card_regen, god_nature_food_sense, card_hp_pct | 143 | ["god_nature_seed_keep", "card_regen"] | 1 | 0 | false |  | — |
| cached_pick_off_dbl | true | card_regen, god_nature_food_sense, card_hp_pct | 157 | ["god_nature_seed_pick"] | 0 | 1 | true | card_regen, god_nature_food_sense, card_hp_pct | — |
| guard_keep_off_dbl | true | card_hp_pct, card_stamina_flat, god_nature_sow | 113 | ["god_nature_seed_keep", "god_nature_sow"] | 1 | 1 | true | card_regen, god_nature_food_sense, card_hp_pct | 换批后 80 ms 内按下（80 ms） / 2 |
| guard_keep_off_gap6 | true | card_hp_pct, card_stamina_flat, god_nature_sow | 619 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] | 2 | 0 | false |  | 无 / 2 |

## 逐帧时间线

「第几张」= 这一帧指针落在当前这一批的第几张（-1 = 牌缝或牌外）。行是这一帧开头读的状态（上一帧发的事件已处理）。

| 趟 | 帧 | ms | 事件 | 指针 | 第几张 | 悬停 | 焦点 | 获得弹窗 | 这一批 | 普通 +N | picked |
|---|---|---|---|---|---|---|---|---|---|---|---|
| undrawn_keep_center_dbl | 155 | 24623 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_dbl | 156 | 24848 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_dbl | 157 | 24933 | 移到第 1 张（50%） | (682, 519) | 0 | @VBoxContainer@4746/@HBoxContainer@4730/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_dbl | 158 | 25018 | 按下 | (682, 519) | 0 | @VBoxContainer@4746/@HBoxContainer@4730/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_dbl | 159 | 25147 | 松开 | (682, 519) | -1 | Card2/@VBoxContainer@5693/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 160 | 25231 | 按下（双击） | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 161 | 25312 | 松开 | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 162 | 25396 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 163 | 25482 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 164 | 25569 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 165 | 25652 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 166 | 25737 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 167 | 25820 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 168 | 25903 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 169 | 25989 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_dbl | 170 | 26218 |  | (682, 519) | -1 | @MarginContainer@4724/@VBoxContainer@4746/@HBoxContainer@4730 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_dbl | 324 | 42236 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_dbl | 325 | 42445 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_dbl | 326 | 42531 | 移到第 1 张（15%） | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_dbl | 327 | 42613 | 按下 | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_dbl | 328 | 42754 | 松开 | (605, 519) | 0 | Card2/@VBoxContainer@8139/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_dbl | 329 | 42842 | 按下（双击） | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_dbl | 330 | 43004 | 松开 | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 331 | 43091 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 332 | 43177 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 333 | 43267 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 334 | 43359 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 335 | 43443 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 336 | 43536 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 337 | 43621 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 338 | 43708 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_dbl | 339 | 43918 |  | (605, 519) | 0 | @VBoxContainer@7192/@HBoxContainer@7176/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 493 | 60177 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap6 | 494 | 60383 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap6 | 495 | 60462 | 移到第 1 张（15%） | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap6 | 496 | 60545 | 按下 | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap6 | 497 | 60686 | 松开 | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 498 | 60775 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 499 | 60866 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 500 | 60956 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 501 | 61039 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 502 | 61121 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 503 | 61206 |  | (605, 519) | 0 | Card2/@VBoxContainer@10607/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 504 | 61299 | 按下 | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap6 | 505 | 61468 | 松开 | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 506 | 61559 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 507 | 61640 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 508 | 61718 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 509 | 61800 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 510 | 61890 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 511 | 61981 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 512 | 62072 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 513 | 62165 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap6 | 514 | 62412 |  | (605, 519) | 0 | @VBoxContainer@9660/@HBoxContainer@9644/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 668 | 78429 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap30 | 669 | 78628 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap30 | 670 | 78706 | 移到第 1 张（15%） | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap30 | 671 | 78787 | 按下 | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_off_gap30 | 672 | 78899 | 松开 | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 673 | 78976 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 674 | 79055 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 675 | 79135 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 676 | 79218 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 677 | 79306 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 678 | 79391 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 679 | 79479 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 680 | 79563 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 681 | 79648 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 682 | 79732 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 683 | 79821 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 684 | 79909 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 685 | 80010 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 686 | 80106 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 687 | 80194 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 688 | 80284 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 689 | 80365 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 690 | 80442 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 691 | 80522 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 692 | 80610 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 693 | 80688 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 694 | 80764 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 695 | 80844 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 696 | 80929 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 697 | 81009 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 698 | 81089 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 699 | 81165 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 700 | 81242 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 701 | 81326 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 702 | 81415 |  | (605, 519) | 0 | Card2/@VBoxContainer@13074/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 703 | 81510 | 按下 | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_off_gap30 | 704 | 81661 | 松开 | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 705 | 81753 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 706 | 81847 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 707 | 81934 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 708 | 82017 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 709 | 82101 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 710 | 82189 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 711 | 82276 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 712 | 82363 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_off_gap30 | 713 | 82579 |  | (605, 519) | 0 | @VBoxContainer@12127/@HBoxContainer@12111/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| undrawn_keep_center_gap6 | 867 | 97308 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_gap6 | 868 | 97509 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_gap6 | 869 | 97583 | 移到第 1 张（50%） | (682, 519) | 0 | @VBoxContainer@14595/@HBoxContainer@14579/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_gap6 | 870 | 97656 | 按下 | (682, 519) | 0 | @VBoxContainer@14595/@HBoxContainer@14579/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_keep_center_gap6 | 871 | 97770 | 松开 | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 872 | 97843 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 873 | 97919 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 874 | 98001 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 875 | 98081 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 876 | 98157 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 877 | 98236 |  | (682, 519) | -1 | Card2/@VBoxContainer@15542/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 878 | 98311 | 按下 | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 879 | 98382 | 松开 | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 880 | 98454 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 881 | 98531 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 882 | 98604 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 883 | 98681 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 884 | 98758 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 885 | 98834 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 886 | 98911 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 887 | 98984 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_keep_center_gap6 | 888 | 99168 |  | (682, 519) | -1 | @MarginContainer@14573/@VBoxContainer@14595/@HBoxContainer@14579 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| undrawn_pick_center_dbl | 1042 | 113909 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_center_dbl | 1043 | 114113 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_center_dbl | 1044 | 114197 | 移到第 2 张（50%） | (918, 519) | 1 | @VBoxContainer@17041/@HBoxContainer@17025/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_center_dbl | 1045 | 114280 | 按下 | (918, 519) | 1 | @VBoxContainer@17041/@HBoxContainer@17025/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_center_dbl | 1046 | 114422 | 松开 | (918, 519) | -1 | @MarginContainer@17019/@VBoxContainer@17041/@HBoxContainer@17025 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1047 | 114510 | 按下（双击） | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1048 | 114600 | 松开 | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1049 | 114694 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1050 | 114784 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1051 | 114878 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1052 | 114975 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1053 | 115063 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1054 | 115154 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1055 | 115245 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1056 | 115334 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_center_dbl | 1057 | 115542 |  | (918, 519) | -1 | @VBoxContainer@18036/@MarginContainer@18041/@VBoxContainer@18043 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1211 | 130547 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_dbl | 1212 | 130740 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_dbl | 1213 | 130812 | 移到第 2 张（85%） | (995, 519) | 1 | @VBoxContainer@19584/@HBoxContainer@19568/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_dbl | 1214 | 130887 | 按下 | (995, 519) | 1 | @VBoxContainer@19584/@HBoxContainer@19568/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_dbl | 1215 | 131014 | 松开 | (995, 519) | 2 | @MarginContainer@19562/@VBoxContainer@19584/@HBoxContainer@19568 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1216 | 131100 | 按下（双击） | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1217 | 131192 | 松开 | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1218 | 131276 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1219 | 131360 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1220 | 131449 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1221 | 131548 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1222 | 131640 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1223 | 131728 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1224 | 131813 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1225 | 131897 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_dbl | 1226 | 132098 |  | (995, 519) | 2 | @Control@18693/GiftPopup/@CenterContainer@20578 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1380 | 147952 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap6 | 1381 | 148168 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap6 | 1382 | 148280 | 移到第 2 张（85%） | (995, 519) | 1 | @VBoxContainer@22126/@HBoxContainer@22110/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap6 | 1383 | 148392 | 按下 | (995, 519) | 1 | @VBoxContainer@22126/@HBoxContainer@22110/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap6 | 1384 | 148536 | 松开 | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1385 | 148634 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1386 | 148733 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1387 | 148847 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1388 | 148950 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1389 | 149051 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1390 | 149145 |  | (995, 519) | 2 | @MarginContainer@22104/@VBoxContainer@22126/@HBoxContainer@22110 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1391 | 149241 | 按下 | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1392 | 149334 | 松开 | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1393 | 149429 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1394 | 149524 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1395 | 149621 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1396 | 149721 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1397 | 149812 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1398 | 149915 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1399 | 150017 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1400 | 150113 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap6 | 1401 | 150381 |  | (995, 519) | 2 | @Control@21235/GiftPopup/@CenterContainer@23120 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1555 | 165457 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap30 | 1556 | 165661 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap30 | 1557 | 165736 | 移到第 2 张（85%） | (995, 519) | 1 | @VBoxContainer@24669/@HBoxContainer@24653/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap30 | 1558 | 165811 | 按下 | (995, 519) | 1 | @VBoxContainer@24669/@HBoxContainer@24653/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| undrawn_pick_off_gap30 | 1559 | 165941 | 松开 | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1560 | 166022 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1561 | 166103 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1562 | 166186 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1563 | 166271 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1564 | 166366 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1565 | 166466 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1566 | 166552 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1567 | 166645 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1568 | 166726 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1569 | 166811 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1570 | 166897 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1571 | 166984 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1572 | 167076 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1573 | 167169 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1574 | 167257 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1575 | 167346 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1576 | 167434 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1577 | 167520 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1578 | 167607 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1579 | 167691 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1580 | 167775 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1581 | 167862 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1582 | 167950 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1583 | 168040 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1584 | 168136 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1585 | 168233 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1586 | 168330 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1587 | 168431 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1588 | 168528 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1589 | 168622 |  | (995, 519) | 2 | @MarginContainer@24647/@VBoxContainer@24669/@HBoxContainer@24653 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1590 | 168718 | 按下 | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1591 | 168816 | 松开 | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1592 | 168910 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1593 | 169007 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1594 | 169103 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1595 | 169197 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1596 | 169296 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1597 | 169394 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1598 | 169492 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1599 | 169590 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| undrawn_pick_off_gap30 | 1600 | 169810 |  | (995, 519) | 2 | @Control@23778/GiftPopup/@CenterContainer@25663 | - | true | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_pick"] |
| cached_keep_off_dbl | 1662 | 175863 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (564, 547) | -1 | Card1/@VBoxContainer@28283/Body | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_keep_off_dbl | 1663 | 176080 |  | (564, 547) | -1 | Card1/@VBoxContainer@28283/Body | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_keep_off_dbl | 1664 | 176164 | 移到第 1 张（15%） | (605, 547) | 0 | @VBoxContainer@28185/@HBoxContainer@28162/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_keep_off_dbl | 1665 | 176247 | 按下 | (605, 547) | 0 | @VBoxContainer@28185/@HBoxContainer@28162/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_keep_off_dbl | 1666 | 176390 | 松开 | (605, 547) | 0 | Card2/@VBoxContainer@28304/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_keep"] |
| cached_keep_off_dbl | 1667 | 176473 | 按下（双击） | (605, 547) | 0 | @VBoxContainer@28185/@HBoxContainer@28162/Card0 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_keep"] |
| cached_keep_off_dbl | 1668 | 176578 | 松开 | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1669 | 176654 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1670 | 176727 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1671 | 176799 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1672 | 176873 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1673 | 176943 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1674 | 177016 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1675 | 177083 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1676 | 177153 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_keep_off_dbl | 1677 | 177332 |  | (605, 547) | -2 | - | - | false |  | 1 | ["god_nature_seed_keep", "card_regen"] |
| cached_pick_off_dbl | 1739 | 183718 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (564, 547) | -1 | Card1/@VBoxContainer@30917/Body | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_pick_off_dbl | 1740 | 183914 |  | (564, 547) | -1 | Card1/@VBoxContainer@30917/Body | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_pick_off_dbl | 1741 | 183988 | 移到第 2 张（85%） | (995, 547) | 1 | @VBoxContainer@30819/@HBoxContainer@30796/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_pick_off_dbl | 1742 | 184063 | 按下 | (995, 547) | 1 | @VBoxContainer@30819/@HBoxContainer@30796/Card1 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| cached_pick_off_dbl | 1743 | 184220 | 松开 | (995, 547) | 2 | @MarginContainer@30790/@VBoxContainer@30819/@HBoxContainer@30796 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1744 | 184307 | 按下（双击） | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1745 | 184391 | 松开 | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1746 | 184482 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1747 | 184573 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1748 | 184665 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1749 | 184760 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1750 | 184847 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1751 | 184932 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1752 | 185020 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1753 | 185106 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| cached_pick_off_dbl | 1754 | 185312 |  | (995, 547) | 2 | @Control@28954/GiftPopup/@CenterContainer@30985 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 0 | ["god_nature_seed_pick"] |
| guard_keep_off_dbl | 1929 | 202368 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_dbl | 1930 | 202568 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_dbl | 1931 | 202648 | 移到第 1 张（15%） | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_dbl | 1932 | 202725 | 按下 | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_dbl | 1933 | 202838 | 松开 | (605, 547) | 0 | Card2/@VBoxContainer@33501/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1934 | 202914 | 按下（双击） | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1935 | 202990 | 松开 | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1936 | 203068 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1937 | 203150 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1938 | 203237 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1939 | 203331 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1940 | 203433 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1941 | 203523 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1942 | 203609 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1943 | 203687 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1944 | 203878 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1945 | 203953 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1946 | 204033 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1947 | 204111 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1948 | 204189 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1949 | 204267 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1950 | 204347 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1951 | 204422 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1952 | 204499 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1953 | 204579 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1954 | 204657 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1955 | 204732 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1956 | 204811 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1957 | 204894 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1958 | 204973 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1959 | 205057 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1960 | 205138 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1961 | 205217 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1962 | 205294 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1963 | 205373 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1964 | 205453 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1965 | 205533 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1966 | 205611 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1967 | 205687 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1968 | 205761 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1969 | 205835 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1970 | 205915 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1971 | 205991 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1972 | 206066 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1973 | 206145 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1974 | 206233 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1975 | 206321 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1976 | 206400 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1977 | 206475 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1978 | 206553 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1979 | 206630 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1980 | 206705 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1981 | 206779 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1982 | 206856 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1983 | 206932 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1984 | 207010 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1985 | 207090 |  | (605, 547) | 0 | @VBoxContainer@33484/@HBoxContainer@33468/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1986 | 207171 | 移到第 3 张（50%） | (1036, 547) | 2 | @VBoxContainer@33484/@HBoxContainer@33468/Card2 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1987 | 207249 | 按下 | (1036, 547) | 2 | @VBoxContainer@33484/@HBoxContainer@33468/Card2 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_dbl | 1988 | 207401 | 松开 | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1989 | 207486 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1990 | 207567 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1991 | 207654 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1992 | 207748 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1993 | 207844 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1994 | 207935 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1995 | 208022 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1996 | 208113 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1997 | 208220 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1998 | 208307 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_dbl | 1999 | 208497 |  | (1036, 547) | 2 | @MarginContainer@32511/@VBoxContainer@33484/@HBoxContainer@33468 | - | true | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "god_nature_sow"] |
| guard_keep_off_gap6 | 2174 | 225293 | 开始（这一批 god_nature_seed_keep, god_nature_seed_pick） | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_gap6 | 2175 | 225499 |  | (908, 455) | 1 | - | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_gap6 | 2176 | 225580 | 移到第 1 张（15%） | (605, 547) | 0 | @VBoxContainer@36110/@HBoxContainer@36094/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_gap6 | 2177 | 225664 | 按下 | (605, 547) | 0 | @VBoxContainer@36110/@HBoxContainer@36094/Card0 | - | false | god_nature_seed_keep, god_nature_seed_pick | 0 | [] |
| guard_keep_off_gap6 | 2178 | 225781 | 松开 | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2179 | 225868 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2180 | 225954 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2181 | 226034 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2182 | 226118 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2183 | 226201 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2184 | 226282 |  | (605, 547) | 0 | Card2/@VBoxContainer@36127/Body | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2185 | 226360 | 按下 | (605, 547) | 0 | @VBoxContainer@36110/@HBoxContainer@36094/Card0 | - | false | card_hp_pct, card_stamina_flat, god_nature_sow | 0 | ["god_nature_seed_keep"] |
| guard_keep_off_gap6 | 2186 | 226497 | 松开 | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2187 | 226587 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2188 | 226673 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2189 | 226757 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2190 | 226842 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2191 | 226933 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2192 | 227037 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2193 | 227133 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2194 | 227229 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2195 | 227453 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2196 | 227541 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2197 | 227631 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2198 | 227721 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2199 | 227810 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2200 | 227902 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2201 | 227996 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2202 | 228087 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2203 | 228172 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2204 | 228254 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2205 | 228343 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2206 | 228438 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2207 | 228529 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2208 | 228610 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2209 | 228691 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2210 | 228770 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2211 | 228865 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2212 | 228953 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2213 | 229041 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2214 | 229123 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2215 | 229209 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2216 | 229298 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2217 | 229385 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2218 | 229471 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2219 | 229558 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2220 | 229643 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2221 | 229731 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2222 | 229822 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2223 | 229930 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2224 | 230050 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2225 | 230159 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2226 | 230252 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2227 | 230344 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2228 | 230441 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2229 | 230535 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2230 | 230627 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2231 | 230720 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2232 | 230811 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2233 | 230918 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2234 | 231008 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2235 | 231098 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2236 | 231188 |  | (605, 547) | 0 | Card2/@VBoxContainer@36148/Body | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2237 | 231277 | 移到第 3 张（50%） | (1036, 486) | 2 | @VBoxContainer@36110/@HBoxContainer@36094/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2238 | 231362 | 按下 | (1036, 486) | 2 | @VBoxContainer@36110/@HBoxContainer@36094/Card2 | - | false | card_regen, god_nature_food_sense, card_hp_pct | 1 | ["god_nature_seed_keep", "card_hp_pct"] |
| guard_keep_off_gap6 | 2239 | 231474 | 松开 | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2240 | 231555 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2241 | 231630 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2242 | 231711 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2243 | 231788 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2244 | 231865 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2245 | 231940 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2246 | 232013 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2247 | 232089 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2248 | 232166 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2249 | 232243 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |
| guard_keep_off_gap6 | 2250 | 232462 |  | (1036, 486) | -2 | - | - | false |  | 2 | ["god_nature_seed_keep", "card_hp_pct", "card_hp_pct"] |

截图：undrawn_keep_center_dbl_seed, undrawn_keep_center_dbl_after, undrawn_keep_off_dbl_seed, undrawn_keep_off_dbl_after, undrawn_keep_off_gap6_seed, undrawn_keep_off_gap6_after, undrawn_keep_off_gap30_seed, undrawn_keep_off_gap30_after, undrawn_keep_center_gap6_seed, undrawn_keep_center_gap6_after, undrawn_pick_center_dbl_seed, undrawn_pick_center_dbl_after, undrawn_pick_off_dbl_seed, undrawn_pick_off_dbl_after, undrawn_pick_off_gap6_seed, undrawn_pick_off_gap6_after, undrawn_pick_off_gap30_seed, undrawn_pick_off_gap30_after, cached_keep_off_dbl_seed, cached_keep_off_dbl_after, cached_pick_off_dbl_seed, cached_pick_off_dbl_after, guard_keep_off_dbl_seed, guard_keep_off_dbl_after, guard_keep_off_dbl_active, guard_keep_off_gap6_seed, guard_keep_off_gap6_after, guard_keep_off_gap6_active
