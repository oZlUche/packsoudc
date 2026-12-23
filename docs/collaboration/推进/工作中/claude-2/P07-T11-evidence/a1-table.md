# P07-T11 A1 对照表

可测 `0030ea605`。命令：`godot --headless --path . --script res://tools/p07/p07_trial_packing.gd -- --table`，退出码 0。每行从起点（布鲁图斯旧档副本，第一趟出征准备）按列出的步骤走，经 `P07LoanLayout` 在副本上执行，再由 `P07TrialPacking.look` 判定。L+n 是本趟借包的实例号（`P07LoanLayout.LOAN_UID` + n），自有包 9001 / 9002 是包架上的两只老档首赠皮革包。

| 行 | 步骤（从起点） | 拒绝 | 三个槽位 | 短剑压在 | 空格（手算 / 真实） | 差距 | 达成 |
|---|---|---|---|---|---|---|---|
| start | （原样） | — | A 借 L+1（t1:A）；B 借 L+2（t1:B）；C 借 L+3（t1:C） | A+B | 18 / 18 | b_loan | 否 |
| swap_b_1 | 换 B ← 自有 1 | — | A 借 L+1（t1:A）；B 自有 1 号 9001；C 借 L+3（t1:C） | A+B | 18 / 18 | — | 是 |
| swap_b_2 | 换 B ← 自有 2 | — | A 借 L+1（t1:A）；B 自有 2 号 9002；C 借 L+3（t1:C） | A+B | 18 / 18 | — | 是 |
| via_a | 短剑 → (0,1) 转 1，换 B ← 自有 1，短剑 → (2,1) 转 1 | — | A 借 L+1（t1:A）；B 自有 1 号 9001；C 借 L+3（t1:C） | A+B | 18 / 18 | — | 是 |
| swap_a | 换 A ← 自有 1 | — | A 自有 1 号 9001；B 借 L+2（t1:B）；C 借 L+3（t1:C） | A+B | 18 / 18 | b_loan, keep | 否 |
| sword_only | 短剑 → (0,1) 转 1 | — | A 借 L+1（t1:A）；B 借 L+2（t1:B）；C 借 L+3（t1:C） | A | 18 / 18 | b_loan, sword | 否 |
| sword_left_a | 短剑 → (0,1) 转 1，换 B ← 自有 1 | — | A 借 L+1（t1:A）；B 自有 1 号 9001；C 借 L+3（t1:C） | A | 18 / 18 | sword | 否 |
| sword_in_b | 换 B ← 自有 2，短剑 → (3,1) 转 1 | — | A 借 L+1（t1:A）；B 自有 2 号 9002；C 借 L+3（t1:C） | B | 18 / 18 | sword | 否 |
| unload_b | 卸下 B | — | A 借 L+1（t1:A）；B 空；C 借 L+3（t1:C） | A | 9 / 9 | b_off, sword, room | 否 |
| swap_c | 换 C ← 自有 1 | other_def | A 借 L+1（t1:A）；B 借 L+2（t1:B）；C 借 L+3（t1:C） | A+B | 18 / 18 | b_loan | 否 |
| swap_b_then_a | 换 B ← 自有 1，换 A ← 自有 2 | — | A 自有 2 号 9002；B 自有 1 号 9001；C 借 L+3（t1:C） | A+B | 18 / 18 | keep | 否 |

**起点**（大写 = 包的空格，小写 = 有货的格，`.` = 没有包）

```text
.........
AAabbBcC.
AAABBBCC.
AAABBB...
.........
.........
```

**sword_only**

```text
.........
aaaBBBcC.
AAABBBCC.
AAABBB...
.........
.........
```

**sword_left_a**

```text
.........
aaaBBBcC.
AAABBBCC.
AAABBB...
.........
.........
```

**sword_in_b**

```text
.........
AAAbbbcC.
AAABBBCC.
AAABBB...
.........
.........
```

**unload_b**

```text
.........
aAA...cC.
aAA...CC.
aAA......
.........
.........
```
TABLE OK · A1 11 rows · 0 mismatches
