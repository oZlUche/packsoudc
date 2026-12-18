## options (free_mode seed 7)

| case | ok | why | event | state | wallet | clock | items |
|---|---|---|---|---|---|---|---|
| preview ["0:ok","1:ok","2:ok"] | - | - | event_supply_bundle | - | 0 | 0 | [] |
| bundle option 1 | true | - | event_supply_bundle | done | 0 | 0 | ["rope_coil"] |
| same req again | true | replay | event_supply_bundle | done | 0 | 0 | ["rope_coil"] |
| old ticket, new req | false | expired | - | - | 0 | 0 | ["rope_coil"] |
| stranger give, no money | false | locked | - | - | 0 | 0 | ["rope_coil"] |
| stranger give, money gone after preview | false | locked | - | - | 0 | 0 | ["rope_coil"] |
| stranger give, with money | true | - | event_stranger | done | 90 | 0 | ["rope_coil"] |
| foundry option 0, hunter catches up | true | - | event_cracked_foundry | held | 90 | 1 | ["rope_coil","iron_ore"] |
| resume after hunter | true | - | event_cracked_foundry | done | 90 | 1 | ["rope_coil","iron_ore"] |
| resume again | true | replay | event_cracked_foundry | done | 90 | 1 | ["rope_coil","iron_ore"] |
