extends RefCounted

const VALID_TYPES: Array[String] = ['battle', 'search', 'event', 'shop', 'rest', 'chest']

static func start(pool: Array, rank: int) -> Dictionary:
    if not _is_valid_pool(pool):
        return {}
    if rank < 0 or rank > 2:
        return {}
    var pool_size: int = pool.size()
    var visible_count: int = mini(pool_size, 3)
    var remaining: int = pool_size - visible_count
    var left: int = mini(rank, remaining)
    var cards: Array[String] = []
    for i in range(visible_count):
        cards.append(String(pool[i]))
    return {'cards': cards, 'left': left, 'cursor': visible_count}

static func replace_one(pool: Array, state: Dictionary, index: int) -> Dictionary:
    if not _is_valid_pool(pool):
        return {}
    if not (state is Dictionary):
        return {}
    var pool_size: int = pool.size()
    var visible_count: int = mini(pool_size, 3)
    var cards_value: Variant = state.get('cards', null)
    if not (cards_value is Array):
        return {}
    var cards: Array = cards_value
    if cards.size() != visible_count:
        return {}
    if index < 0 or index >= visible_count:
        return {}
    var remaining: int = pool_size - visible_count
    var left: int = _as_int(state.get('left', null), 0, remaining)
    if left <= 0:
        return {}
    var cursor: int = _as_int(state.get('cursor', null), visible_count, pool_size)
    if cursor < visible_count or cursor >= pool_size:
        return {}
    if not _is_state_reachable(pool, state):
        return {}
    var new_cards: Array[String] = []
    for i in range(visible_count):
        if i == index:
            new_cards.append(String(pool[cursor]))
        else:
            new_cards.append(String(cards[i]))
    return {'cards': new_cards, 'left': left - 1, 'cursor': cursor + 1}

static func valid(pool: Array, state: Dictionary, rank: int) -> bool:
    if not _is_valid_pool(pool):
        return false
    if rank < 0 or rank > 2:
        return false
    if not (state is Dictionary):
        return false
    var pool_size: int = pool.size()
    var visible_count: int = mini(pool_size, 3)
    var remaining: int = pool_size - visible_count
    if not _is_state_reachable(pool, state):
        return false
    var cursor: int = _as_int(state.get('cursor', null), visible_count, pool_size)
    var left: int = _as_int(state.get('left', null), 0, remaining)
    if cursor == -1 or left == -1:
        return false
    var used: int = cursor - visible_count
    var initial_left: int = left + used
    var expected_initial: int = mini(rank, remaining)
    return initial_left == expected_initial

static func _is_state_reachable(pool: Array, state: Dictionary) -> bool:
    var pool_size: int = pool.size()
    var visible_count: int = mini(pool_size, 3)
    var remaining: int = pool_size - visible_count
    var cards_value: Variant = state.get('cards', null)
    if not (cards_value is Array):
        return false
    var cards: Array = cards_value
    if cards.size() != visible_count:
        return false
    var cursor: int = _as_int(state.get('cursor', null), visible_count, pool_size)
    if cursor == -1:
        return false
    var left: int = _as_int(state.get('left', null), 0, remaining)
    if left == -1:
        return false
    var used: int = cursor - visible_count
    var initial_left: int = left + used
    if initial_left < 0 or initial_left > mini(2, remaining):
        return false
    if left > pool_size - cursor:
        return false
    var seen: Dictionary = {}
    var replaced_count: int = 0
    var has_last := false
    var last_key: String = String(pool[cursor - 1])
    for i in range(visible_count):
        var card_value: Variant = cards[i]
        if not (card_value is String or card_value is StringName):
            return false
        var key: String = String(card_value)
        if seen.has(key):
            return false
        seen[key] = true
        if not VALID_TYPES.has(key):
            return false
        var found: int = -1
        for j in range(pool_size):
            if String(pool[j]) == key:
                found = j
                break
        if found == -1:
            return false
        if used == 0:
            if found != i:
                return false
        else:
            if found < visible_count:
                if found != i:
                    return false
            elif found >= cursor:
                return false
            else:
                if key != String(pool[i]):
                    replaced_count += 1
                if key == last_key:
                    has_last = true
    if used > 0:
        if replaced_count == 0:
            return false
        if not has_last:
            return false
    return true

static func _is_valid_pool(pool: Array) -> bool:
    if pool.is_empty():
        return false
    var seen: Dictionary = {}
    for item in pool:
        if not (item is String or item is StringName):
            return false
        var key: String = String(item)
        if not VALID_TYPES.has(key):
            return false
        if seen.has(key):
            return false
        seen[key] = true
    return true

static func _as_int(value: Variant, low: int, high: int) -> int:
    if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
        return -1
    var f: float = float(value)
    if f < float(low) or f > float(high):
        return -1
    if f != floor(f):
        return -1
    return int(f)
