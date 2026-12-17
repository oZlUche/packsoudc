# P07-L2-18 每趟借包 · A2 表（五条样例路线）

每条路线在一份独立的账号副本上走完（`P07LoanLayoutPractice` → `P07LoanLayoutTrip`）。仓库、包架、图鉴、托付与遗失包都是副本或模拟，标「模拟」；借包回收与留图不补发是本卡自己的规则。

## 总览
|路线|步数|按预期拒绝|借出记录（结束时）|结算次数|每次结算的去向差集|
|---|---:|---|---:|---:|---|
|马库斯 · 新存档首趟撤离|15|13 settled、14 settled|1|1|全空|
|马库斯 · 老存档换首赠皮革包|8|5 loan、7 settled|1|1|全空|
|安德烈乌斯 · 老存档托付、保护、丢包、战败|17|6 loan、7 loan、8 loan、9 loan、13 not_empty、16 settled|1|1|全空|
|布鲁图斯 · 卸包、恢复、放弃、换自购包|13|—|1|1|全空|
|布鲁图斯 · 老存档里没走完的远征|5|—|1|2|全空、全空|

## 马库斯 · 新存档首趟撤离
新存档首趟：开关准备页不借出；出发记一次；挪军功牌、路上拾物、跨图、存档读回都不增发；撤离先结算内容再收空借包；再结算与读回旧档被拒；下一趟重新借三只。

|#|步骤|英文|结果|阶段|借出记录|
|---:|---|---|---|---|---:|
|1|打开出征准备|Open the preparation page|做到|prep|0|
|2|关闭准备页（放弃本趟准备）|Close the page, give it up|做到|—|0|
|3|打开出征准备|Open the preparation page|做到|prep|0|
|4|带上制式短剑|Pack Issue Shortsword|做到|prep|0|
|5|带上伤药|Pack Salve|做到|prep|0|
|6|出发|Set out|做到|run|1|
|7|军功牌挪进皮革包|Phalera into the leather bag|做到|run|1|
|8|路上拾到铜锭|Find Copper Ingot|做到|run|1|
|9|进入下一张图|Next map|做到|run|1|
|10|存档|Save|做到|run|1|
|11|读回存档|Read the save back|做到|run|1|
|12|撤离|Extract|做到|over|1|
|13|再结算一次|Settle once more|拒绝：这一趟已经结算过|over|1|
|14|读回存档|Read the save back|拒绝：这一趟已经结算过|over|1|
|15|打开出征准备|Open the preparation page|做到|prep|1|

第 12 步结算（撤离）：

|编号|物品|类别|来源|结算前位置|去向|模拟|
|---:|---|---|---|---|---|---|
|536870916|军功牌|随身之物|随身之物|A|随身之物，下一趟照常带着|—|
|9001|制式短剑|物品|自带|A|进仓库|是|
|9002|伤药|物品|自带|A|进仓库|是|
|9005|铜锭|物品|路上所得|A+B|进仓库|是|
|536870913|皮革包|借包|t1:A|A|回收|—|
|536870914|长条包|借包|t1:B|B|回收|—|
|536870915|长条包|借包|t1:C|C|回收|—|

去向差集（每类件数）：lent_not_back 0 · back_not_lent 0 · loan_kept 0 · own_taken 0 · issued_twice 0 · back_twice 0 · rows_off 0

## 马库斯 · 老存档换首赠皮革包
老存档：包架上已有首赠皮革包。A 位换成它（同种包）；出发后 A 是自有包，按原规则可以出售（模拟），B 借包拒绝出售；撤离时首赠回包架，两只借包收回。

|#|步骤|英文|结果|阶段|借出记录|
|---:|---|---|---|---|---:|
|1|打开出征准备|Open the preparation page|做到|prep|0|
|2|A 换成自有皮革包|Own Leather Bag in A|做到|prep|0|
|3|出发|Set out|做到|run|1|
|4|试：出售 A 皮革包|Try: sell A Leather Bag|做到|run|1|
|5|试：出售 B 长条包|Try: sell B Long Bag|拒绝：借来的包不能这样处理|run|1|
|6|撤离|Extract|做到|over|1|
|7|再结算一次|Settle once more|拒绝：这一趟已经结算过|over|1|
|8|打开出征准备|Open the preparation page|做到|prep|1|

第 6 步结算（撤离）：

|编号|物品|类别|来源|结算前位置|去向|模拟|
|---:|---|---|---|---|---|---|
|536870916|军功牌|随身之物|随身之物|自带底板|随身之物，下一趟照常带着|—|
|9001|皮革包|自有包|首赠|A|回包架|是|
|536870914|长条包|借包|t1:B|B|回收|—|
|536870915|长条包|借包|t1:C|C|回收|—|
|536870913|皮革包|借包|t1:A|出发时卸下|出发时没带，当场归还|—|

去向差集（每类件数）：lent_not_back 0 · back_not_lent 0 · loan_kept 0 · own_taken 0 · issued_twice 0 · back_twice 0 · rows_off 0

## 安德烈乌斯 · 老存档托付、保护、丢包、战败
老存档：带三件样例物品出发；借包拒绝出售、拆解、托付、保护；物品可以照常处理（模拟）；托付一件送回、保护一件；装着东西的 A 不能丢、空的 C 留在地图上；战败后受保护的那件回仓库、其余遗失，借包照常收回，C 不补发。

|#|步骤|英文|结果|阶段|借出记录|
|---:|---|---|---|---|---:|
|1|打开出征准备|Open the preparation page|做到|prep|0|
|2|带上伤药|Pack Salve|做到|prep|0|
|3|带上口粮|Pack Ration|做到|prep|0|
|4|带上制式短剑|Pack Issue Shortsword|做到|prep|0|
|5|出发|Set out|做到|run|1|
|6|试：出售 A 皮革包|Try: sell A Leather Bag|拒绝：借来的包不能这样处理|run|1|
|7|试：拆解 A 皮革包|Try: dismantle A Leather Bag|拒绝：借来的包不能这样处理|run|1|
|8|试：托付送回 A 皮革包|Try: send home A Leather Bag|拒绝：借来的包不能这样处理|run|1|
|9|试：保护 A 皮革包|Try: protect A Leather Bag|拒绝：借来的包不能这样处理|run|1|
|10|试：出售 伤药|Try: sell Salve|做到|run|1|
|11|托付送回伤药|Send Salve home|做到|run|1|
|12|保护口粮|Protect Ration|做到|run|1|
|13|把空的 A 留在地图上|Leave the empty A on the map|拒绝：包里还有东西|run|1|
|14|把空的 C 留在地图上|Leave the empty C on the map|做到|run|1|
|15|战败|Defeat|做到|over|1|
|16|再结算一次|Settle once more|拒绝：这一趟已经结算过|over|1|
|17|打开出征准备|Open the preparation page|做到|prep|1|

第 15 步结算（战败）：

|编号|物品|类别|来源|结算前位置|去向|模拟|
|---:|---|---|---|---|---|---|
|9006|口粮|物品|自带|A|受保护，战败也带回仓库|是|
|9003|制式短剑|物品|自带|A|战败遗失|是|
|536870913|皮革包|借包|t1:A|A|回收|—|
|536870914|小背包|借包|t1:B|B|回收|—|
|536870915|小背包|借包|t1:C|地图上|留在地图上，不补发|—|

去向差集（每类件数）：lent_not_back 0 · back_not_lent 0 · loan_kept 0 · own_taken 0 · issued_twice 0 · back_twice 0 · rows_off 0

## 布鲁图斯 · 卸包、恢复、放弃、换自购包
新存档，包架上有一只自购皮革包。准备页里卸 C 再放回、卸 B、恢复推荐、撤销、关闭放弃，再打开重新借；B 换成自购皮革包（同种包）后出发，B 按原规则可以出售（模拟）；撤离时自购包回包架、两只借包收回、出发时卸下的借包当场归还；下一趟重新借三只。

|#|步骤|英文|结果|阶段|借出记录|
|---:|---|---|---|---|---:|
|1|打开出征准备|Open the preparation page|做到|prep|0|
|2|卸下 C|Take C off|做到|prep|0|
|3|放回 C|Put C back|做到|prep|0|
|4|卸下 B|Take B off|做到|prep|0|
|5|恢复推荐摆法|Back to the plan|做到|prep|0|
|6|撤销|Undo|做到|prep|0|
|7|关闭准备页（放弃本趟准备）|Close the page, give it up|做到|—|0|
|8|打开出征准备|Open the preparation page|做到|prep|0|
|9|B 换成自有皮革包|Own Leather Bag in B|做到|prep|0|
|10|出发|Set out|做到|run|1|
|11|试：出售 B 皮革包|Try: sell B Leather Bag|做到|run|1|
|12|撤离|Extract|做到|over|1|
|13|打开出征准备|Open the preparation page|做到|prep|1|

第 12 步结算（撤离）：

|编号|物品|类别|来源|结算前位置|去向|模拟|
|---:|---|---|---|---|---|---|
|536870913|皮革包|借包|t1:A|A|回收|—|
|9001|皮革包|自有包|自购|B|回包架|是|
|536870915|小背包|借包|t1:C|C|回收|—|
|536870914|皮革包|借包|t1:B|出发时卸下|出发时没带，当场归还|—|

去向差集（每类件数）：lent_not_back 0 · back_not_lent 0 · loan_kept 0 · own_taken 0 · issued_twice 0 · back_twice 0 · rows_off 0

## 布鲁图斯 · 老存档里没走完的远征
接入前已在进行的旧远征：没有借包，首赠包照旧，撤离后回包架；之后的第一趟照常借三只。

|#|步骤|英文|结果|阶段|借出记录|
|---:|---|---|---|---|---:|
|1|继续老存档里没走完的远征|Go on with the old expedition|做到|run|0|
|2|撤离|Extract|做到|over|0|
|3|打开出征准备|Open the preparation page|做到|prep|0|
|4|出发|Set out|做到|run|1|
|5|撤离|Extract|做到|over|1|

第 2 步结算（撤离）：

|编号|物品|类别|来源|结算前位置|去向|模拟|
|---:|---|---|---|---|---|---|
|9001|皮革包|自有包|首赠|A|回包架|是|
|9002|皮革包|自有包|首赠|B|回包架|是|

去向差集（每类件数）：lent_not_back 0 · back_not_lent 0 · loan_kept 0 · own_taken 0 · issued_twice 0 · back_twice 0 · rows_off 0

第 5 步结算（撤离）：

|编号|物品|类别|来源|结算前位置|去向|模拟|
|---:|---|---|---|---|---|---|
|536870913|皮革包|借包|t1:A|A|回收|—|
|536870914|皮革包|借包|t1:B|B|回收|—|
|536870915|小背包|借包|t1:C|C|回收|—|

去向差集（每类件数）：lent_not_back 0 · back_not_lent 0 · loan_kept 0 · own_taken 0 · issued_twice 0 · back_twice 0 · rows_off 0

差集各类：lent_not_back 借出未回、back_not_lent 回收未借、loan_kept 借包进了仓库 / 包架 / 图鉴 / 托付 / 遗失包、own_taken 自有包或物品被当借包收走、issued_twice 同趟借出两次、back_twice 同一借包回收两次、rows_off 结算去向与规则推算不符。

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 不符 0 处
