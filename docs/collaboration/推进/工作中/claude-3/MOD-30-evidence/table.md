# MOD-30 行动选单前后表（L2-13 原选单，普通敌 200 生命，余量 3/3）

格式：`id 费用 概率 原因 去向`（概率 -1 = 不掷，原因 - = 可选，偷袭附显露敌人偷袭后的生命）。关掉的项不列，末列是本页拿掉的项与原因。

## 七类遭遇

| 遭遇 | 角色 | 开关 | 行动 | 拿掉 |
|---|---|---|---|---|
| battle | andreus | 全开 | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 - steal | — |
| battle | andreus | 关 action.escape | chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 - steal | free disabled |
| battle | andreus | 关 action.steal | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | steal disabled |
| battle | andreus | 关 action.ambush | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 - steal | ambush disabled |
| battle | andreus | 关 action.feint | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 - steal | feint disabled |
| battle | andreus | 全关 | chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle | free disabled, feint disabled, ambush disabled, steal disabled |
| battle | marcus | 全开 | flee 0 50 - roll<br>fight 0 -1 - battle | — |
| battle | marcus | 关 action.escape | fight 0 -1 - battle | flee disabled |
| battle | marcus | 关 action.steal | flee 0 50 - roll<br>fight 0 -1 - battle | — |
| battle | marcus | 关 action.ambush | flee 0 50 - roll<br>fight 0 -1 - battle | — |
| battle | marcus | 关 action.feint | flee 0 50 - roll<br>fight 0 -1 - battle | — |
| battle | marcus | 全关 | fight 0 -1 - battle | flee disabled |
| elite | andreus | 全开 | free 0 100 - stay<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 elite steal | — |
| elite | andreus | 关 action.escape | fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 elite steal | free disabled |
| elite | andreus | 关 action.steal | free 0 100 - stay<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | steal disabled |
| elite | andreus | 关 action.ambush | free 0 100 - stay<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 elite steal | ambush disabled |
| elite | andreus | 关 action.feint | free 0 100 - stay<br>fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 elite steal | feint disabled |
| elite | andreus | 全关 | fight 0 -1 - battle | free disabled, feint disabled, ambush disabled, steal disabled |
| elite | marcus | 全开 | flee 0 50 - roll<br>fight 0 -1 - battle | — |
| elite | marcus | 关 action.escape | fight 0 -1 - battle | flee disabled |
| elite | marcus | 关 action.steal | flee 0 50 - roll<br>fight 0 -1 - battle | — |
| elite | marcus | 关 action.ambush | flee 0 50 - roll<br>fight 0 -1 - battle | — |
| elite | marcus | 关 action.feint | flee 0 50 - roll<br>fight 0 -1 - battle | — |
| elite | marcus | 全关 | fight 0 -1 - battle | flee disabled |
| core | andreus | 全开 | free 0 100 core stay<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 no_steal steal | — |
| core | andreus | 关 action.escape | fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 no_steal steal | free disabled |
| core | andreus | 关 action.steal | free 0 100 core stay<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | steal disabled |
| core | andreus | 关 action.ambush | free 0 100 core stay<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 no_steal steal | ambush disabled |
| core | andreus | 关 action.feint | free 0 100 core stay<br>fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 no_steal steal | feint disabled |
| core | andreus | 全关 | fight 0 -1 - battle | free disabled, feint disabled, ambush disabled, steal disabled |
| core | marcus | 全开 | flee 0 50 core roll<br>fight 0 -1 - battle | — |
| core | marcus | 关 action.escape | fight 0 -1 - battle | flee disabled |
| core | marcus | 关 action.steal | flee 0 50 core roll<br>fight 0 -1 - battle | — |
| core | marcus | 关 action.ambush | flee 0 50 core roll<br>fight 0 -1 - battle | — |
| core | marcus | 关 action.feint | flee 0 50 core roll<br>fight 0 -1 - battle | — |
| core | marcus | 全关 | fight 0 -1 - battle | flee disabled |
| story | andreus | 全开 | free 0 100 story stay<br>fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 no_steal steal | — |
| story | andreus | 关 action.escape | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 no_steal steal | free disabled |
| story | andreus | 关 action.steal | free 0 100 story stay<br>fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | steal disabled |
| story | andreus | 关 action.ambush | free 0 100 story stay<br>fight 0 -1 - battle<br>steal 1 100 no_steal steal | ambush disabled |
| story | andreus | 关 action.feint | free 0 100 story stay<br>fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 no_steal steal | — |
| story | andreus | 全关 | fight 0 -1 - battle | free disabled, ambush disabled, steal disabled |
| story | marcus | 全开 | flee 0 50 story roll<br>fight 0 -1 - battle | — |
| story | marcus | 关 action.escape | fight 0 -1 - battle | flee disabled |
| story | marcus | 关 action.steal | flee 0 50 story roll<br>fight 0 -1 - battle | — |
| story | marcus | 关 action.ambush | flee 0 50 story roll<br>fight 0 -1 - battle | — |
| story | marcus | 关 action.feint | flee 0 50 story roll<br>fight 0 -1 - battle | — |
| story | marcus | 全关 | fight 0 -1 - battle | flee disabled |
| search | andreus | 全开 | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| search | andreus | 关 action.escape | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| search | andreus | 关 action.steal | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| search | andreus | 关 action.ambush | fight 0 -1 - battle | ambush disabled |
| search | andreus | 关 action.feint | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| search | andreus | 全关 | fight 0 -1 - battle | ambush disabled |
| search | marcus | 全开 | fight 0 -1 - battle | — |
| search | marcus | 关 action.escape | fight 0 -1 - battle | — |
| search | marcus | 关 action.steal | fight 0 -1 - battle | — |
| search | marcus | 关 action.ambush | fight 0 -1 - battle | — |
| search | marcus | 关 action.feint | fight 0 -1 - battle | — |
| search | marcus | 全关 | fight 0 -1 - battle | — |
| ambushed | andreus | 全开 | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| ambushed | andreus | 关 action.escape | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| ambushed | andreus | 关 action.steal | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| ambushed | andreus | 关 action.ambush | fight 0 -1 - battle | ambush disabled |
| ambushed | andreus | 关 action.feint | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| ambushed | andreus | 全关 | fight 0 -1 - battle | ambush disabled |
| ambushed | marcus | 全开 | fight 0 -1 - battle | — |
| ambushed | marcus | 关 action.escape | fight 0 -1 - battle | — |
| ambushed | marcus | 关 action.steal | fight 0 -1 - battle | — |
| ambushed | marcus | 关 action.ambush | fight 0 -1 - battle | — |
| ambushed | marcus | 关 action.feint | fight 0 -1 - battle | — |
| ambushed | marcus | 全关 | fight 0 -1 - battle | — |
| hunter | andreus | 全开 | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| hunter | andreus | 关 action.escape | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| hunter | andreus | 关 action.steal | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| hunter | andreus | 关 action.ambush | fight 0 -1 - battle | ambush disabled |
| hunter | andreus | 关 action.feint | fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | — |
| hunter | andreus | 全关 | fight 0 -1 - battle | ambush disabled |
| hunter | marcus | 全开 | fight 0 -1 - battle | — |
| hunter | marcus | 关 action.escape | fight 0 -1 - battle | — |
| hunter | marcus | 关 action.steal | fight 0 -1 - battle | — |
| hunter | marcus | 关 action.ambush | fight 0 -1 - battle | — |
| hunter | marcus | 关 action.feint | fight 0 -1 - battle | — |
| hunter | marcus | 全关 | fight 0 -1 - battle | — |

## 对照情形（安德烈乌斯，普通）

| 情形 | 开关 | 行动 | 拿掉 |
|---|---|---|---|
| 未偷零余量 | 全开 | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 left battle（剩 140）<br>steal 1 100 left steal | — |
| 未偷零余量 | 关 action.escape | chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 left battle（剩 140）<br>steal 1 100 left steal | free disabled |
| 未偷零余量 | 关 action.steal | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 left battle（剩 140） | steal disabled |
| 未偷零余量 | 关 action.ambush | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 left steal | ambush disabled |
| 未偷零余量 | 关 action.feint | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>ambush 1 -1 left battle（剩 140）<br>steal 1 100 left steal | feint disabled |
| 未偷零余量 | 全关 | chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle | free disabled, feint disabled, ambush disabled, steal disabled |
| 偷后（已偷 1、2 格） | 全开 | slip 1 100 - stay<br>chaos 0 60 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 - steal | — |
| 偷后（已偷 1、2 格） | 关 action.escape | chaos 0 60 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 - steal | slip disabled |
| 偷后（已偷 1、2 格） | 关 action.steal | slip 1 100 - stay<br>chaos 0 60 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140） | steal disabled |
| 偷后（已偷 1、2 格） | 关 action.ambush | slip 1 100 - stay<br>chaos 0 60 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 - steal | ambush disabled |
| 偷后（已偷 1、2 格） | 关 action.feint | slip 1 100 - stay<br>chaos 0 60 - roll<br>fight 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 - steal | feint disabled |
| 偷后（已偷 1、2 格） | 全关 | chaos 0 60 - roll<br>fight 0 -1 - battle | slip disabled, feint disabled, ambush disabled, steal disabled |
| 偷后零余量 | 全开 | slip 1 100 left stay<br>chaos 0 75 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 left steal | — |
| 偷后零余量 | 关 action.escape | chaos 0 75 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 left steal | slip disabled |
| 偷后零余量 | 关 action.steal | slip 1 100 left stay<br>chaos 0 75 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140） | steal disabled |
| 偷后零余量 | 关 action.ambush | slip 1 100 left stay<br>chaos 0 75 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 left steal | ambush disabled |
| 偷后零余量 | 关 action.feint | slip 1 100 left stay<br>chaos 0 75 - roll<br>fight 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 left steal | feint disabled |
| 偷后零余量 | 全关 | chaos 0 75 - roll<br>fight 0 -1 - battle | slip disabled, feint disabled, ambush disabled, steal disabled |
| 不能迎战 | 全开 | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 cant_fight battle<br>feint 0 -1 cant_fight battle<br>ambush 1 -1 cant_fight battle（剩 140）<br>steal 1 100 cant_fight steal | — |
| 不能迎战 | 关 action.escape | chaos 0 -1 not_stolen roll<br>fight 0 -1 cant_fight battle<br>feint 0 -1 cant_fight battle<br>ambush 1 -1 cant_fight battle（剩 140）<br>steal 1 100 cant_fight steal | free disabled |
| 不能迎战 | 关 action.steal | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 cant_fight battle<br>feint 0 -1 cant_fight battle<br>ambush 1 -1 cant_fight battle（剩 140） | steal disabled |
| 不能迎战 | 关 action.ambush | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 cant_fight battle<br>feint 0 -1 cant_fight battle<br>steal 1 100 cant_fight steal | ambush disabled |
| 不能迎战 | 关 action.feint | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 cant_fight battle<br>ambush 1 -1 cant_fight battle（剩 140）<br>steal 1 100 cant_fight steal | feint disabled |
| 不能迎战 | 全关 | chaos 0 -1 not_stolen roll<br>fight 0 -1 cant_fight battle | free disabled, feint disabled, ambush disabled, steal disabled |
| 已知空池 | 全开 | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 empty steal | — |
| 已知空池 | 关 action.escape | chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 empty steal | free disabled |
| 已知空池 | 关 action.steal | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle（剩 140） | steal disabled |
| 已知空池 | 关 action.ambush | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 empty steal | ambush disabled |
| 已知空池 | 关 action.feint | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>ambush 1 -1 - battle（剩 140）<br>steal 1 100 empty steal | feint disabled |
| 已知空池 | 全关 | chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle | free disabled, feint disabled, ambush disabled, steal disabled |
| 选物中 | 全开 | free 0 100 picking stay<br>chaos 0 -1 picking roll<br>fight 0 -1 picking battle<br>feint 0 -1 picking battle<br>ambush 1 -1 picking battle（剩 140）<br>steal 1 100 picking steal | — |
| 选物中 | 关 action.escape | chaos 0 -1 picking roll<br>fight 0 -1 picking battle<br>feint 0 -1 picking battle<br>ambush 1 -1 picking battle（剩 140）<br>steal 1 100 picking steal | free disabled |
| 选物中 | 关 action.steal | free 0 100 picking stay<br>chaos 0 -1 picking roll<br>fight 0 -1 picking battle<br>feint 0 -1 picking battle<br>ambush 1 -1 picking battle（剩 140） | steal disabled |
| 选物中 | 关 action.ambush | free 0 100 picking stay<br>chaos 0 -1 picking roll<br>fight 0 -1 picking battle<br>feint 0 -1 picking battle<br>steal 1 100 picking steal | ambush disabled |
| 选物中 | 关 action.feint | free 0 100 picking stay<br>chaos 0 -1 picking roll<br>fight 0 -1 picking battle<br>ambush 1 -1 picking battle（剩 140）<br>steal 1 100 picking steal | feint disabled |
| 选物中 | 全关 | chaos 0 -1 picking roll<br>fight 0 -1 picking battle | free disabled, feint disabled, ambush disabled, steal disabled |
| 回原页 | 全开 | slip 1 100 - stay<br>chaos 0 75 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 - steal | — |
| 回原页 | 关 action.escape | chaos 0 75 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 - steal | slip disabled |
| 回原页 | 关 action.steal | slip 1 100 - stay<br>chaos 0 75 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140） | steal disabled |
| 回原页 | 关 action.ambush | slip 1 100 - stay<br>chaos 0 75 - roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 - steal | ambush disabled |
| 回原页 | 关 action.feint | slip 1 100 - stay<br>chaos 0 75 - roll<br>fight 0 -1 - battle<br>ambush 1 -1 stolen battle（剩 140）<br>steal 1 100 - steal | feint disabled |
| 回原页 | 全关 | chaos 0 75 - roll<br>fight 0 -1 - battle | slip disabled, feint disabled, ambush disabled, steal disabled |
| 失手强制迎战 | 全开 | free 0 100 forced stay<br>chaos 0 -1 forced roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 forced battle（剩 140）<br>steal 1 100 forced steal | — |
| 失手强制迎战 | 关 action.escape | chaos 0 -1 forced roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 forced battle（剩 140）<br>steal 1 100 forced steal | free disabled |
| 失手强制迎战 | 关 action.steal | free 0 100 forced stay<br>chaos 0 -1 forced roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 forced battle（剩 140） | steal disabled |
| 失手强制迎战 | 关 action.ambush | free 0 100 forced stay<br>chaos 0 -1 forced roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 forced steal | ambush disabled |
| 失手强制迎战 | 关 action.feint | free 0 100 forced stay<br>chaos 0 -1 forced roll<br>fight 0 -1 - battle<br>ambush 1 -1 forced battle（剩 140）<br>steal 1 100 forced steal | feint disabled |
| 失手强制迎战 | 全关 | chaos 0 -1 forced roll<br>fight 0 -1 - battle | free disabled, feint disabled, ambush disabled, steal disabled |
| 隐藏敌情 | 全开 | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle<br>steal 1 100 - steal | — |
| 隐藏敌情 | 关 action.escape | chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle<br>steal 1 100 - steal | free disabled |
| 隐藏敌情 | 关 action.steal | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>ambush 1 -1 - battle | steal disabled |
| 隐藏敌情 | 关 action.ambush | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>feint 0 -1 - battle<br>steal 1 100 - steal | ambush disabled |
| 隐藏敌情 | 关 action.feint | free 0 100 - stay<br>chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle<br>ambush 1 -1 - battle<br>steal 1 100 - steal | feint disabled |
| 隐藏敌情 | 全关 | chaos 0 -1 not_stolen roll<br>fight 0 -1 - battle | free disabled, feint disabled, ambush disabled, steal disabled |

## 演练路线（种子 20261216，安德烈乌斯）

| 步 | 开关 | 动作 | 结果 | 余量 | 阶段 |
|---|---|---|---|---|---|
| 1 | 关偷取 | steal 旧按钮 | 拒 disabled | 3 | arrive |
| 2 | 全开 | steal 同凭据 | pick | 2 | pick |
| 3 | 全关 | 同请求重发 | pick（重发） | 2 | pick |
| 4 | 关偷取 | 选物 / 整理 | 成 / 成 | 2 | back |
| 5 | 关偷取 | 回页可选 | slip, fight | 2 | back |
| 6 | 全开 | 旧 steal 凭据新请求 | 拒 stale | 2 | back |

## 开关

| 键 | 管的动作 | 牌 |
|---|---|---|
| action.escape | flee, free, slip | — |
| action.steal | steal | — |
| action.ambush | ambush | — |
| action.feint | feint | 01S4 |
