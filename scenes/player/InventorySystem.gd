class_name InventorySystem
extends Node

## Sistema de inventário baseado em slots e recursos ItemData com serialização.

signal inventory_changed(used_slots: int, max_slots: int)
signal item_used(item_id: StringName, success: bool)

@export var max_slots: int = 6

var _slots: Array[Dictionary] = []


func configure_for_profile(profile: CharacterProfile, clear_existing: bool = true) -> void:
	if profile == null:
		return
	max_slots = maxi(1, profile.get_carry_slots())
	if clear_existing:
		_slots.clear()
	for item: ItemData in profile.starting_items:
		if item != null:
			add_item(item, 1)
	_emit_changed()


func add_item(item: ItemData, quantity: int = 1) -> int:
	if item == null or quantity <= 0:
		return 0

	var remaining: int = quantity
	var added: int = 0

	if item.stackable:
		for slot: Dictionary in _slots:
			var slot_item: ItemData = slot["item"] as ItemData
			if slot_item.id == item.id:
				var current_qty: int = int(slot["quantity"])
				var space: int = maxi(0, item.max_stack - current_qty)
				if space > 0:
					var to_add: int = mini(space, remaining)
					slot["quantity"] = current_qty + to_add
					remaining -= to_add
					added += to_add
					if remaining <= 0:
						break

	while remaining > 0 and _slots.size() < max_slots:
		var per_slot_cap: int = item.max_stack if item.stackable else 1
		var to_put: int = mini(per_slot_cap, remaining)
		_slots.append({"item": item, "quantity": to_put})
		remaining -= to_put
		added += to_put

	if added > 0:
		_emit_changed()
	return added


func remove_item(item_id: StringName, quantity: int = 1) -> bool:
	if quantity <= 0 or get_item_count(item_id) < quantity:
		return false

	var remaining: int = quantity
	for idx: int in range(_slots.size() - 1, -1, -1):
		var slot: Dictionary = _slots[idx]
		var slot_item: ItemData = slot["item"] as ItemData
		if slot_item.id != item_id:
			continue
		var current_qty: int = int(slot["quantity"])
		if current_qty <= remaining:
			remaining -= current_qty
			_slots.remove_at(idx)
		else:
			slot["quantity"] = current_qty - remaining
			remaining = 0
		if remaining <= 0:
			break

	_emit_changed()
	return true


func has_item(item_id: StringName, min_quantity: int = 1) -> bool:
	return get_item_count(item_id) >= min_quantity


func get_item_count(item_id: StringName) -> int:
	var total: int = 0
	for slot: Dictionary in _slots:
		var slot_item: ItemData = slot["item"] as ItemData
		if slot_item.id == item_id:
			total += int(slot["quantity"])
	return total


func get_used_slots_count() -> int:
	return _slots.size()


func get_slots() -> Array[Dictionary]:
	return _slots.duplicate(true)


func clear_inventory() -> void:
	_slots.clear()
	_emit_changed()


func use_item(item_id: StringName, player: Player = null, flashlight: FlashlightRig = null) -> bool:
	var target_item: ItemData = null
	for slot: Dictionary in _slots:
		var slot_item: ItemData = slot["item"] as ItemData
		if slot_item.id == item_id:
			target_item = slot_item
			break

	if target_item == null:
		item_used.emit(item_id, false)
		return false

	var applied: bool = false
	var should_consume: bool = target_item.category == ItemData.ItemCategory.CONSUMABLE

	match target_item.effect_tag:
		&"heal":
			if player != null:
				player.heal(target_item.effect_power)
				player.set_status(&"bleeding", false)
				applied = true
		&"battery":
			if flashlight != null:
				flashlight.recharge(target_item.effect_power)
				applied = true
		&"filter":
			if player != null:
				player.recharge_mask_filter(target_item.effect_power)
				player.set_status(&"coughing", false)
				player.set_status(&"intoxicated", false)
				applied = true
		&"flare":
			if player != null:
				EventBus.noise_emitted.emit(player.global_position, target_item.effect_power, 0.8, &"flare_ignited")
				EventBus.light_exposure_changed.emit(player.global_position, 1.0)
				applied = true
		_:
			applied = true

	if applied and should_consume:
		remove_item(item_id, 1)

	item_used.emit(item_id, applied)
	return applied


func serialize() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for slot: Dictionary in _slots:
		var slot_item: ItemData = slot["item"] as ItemData
		out.append({
			"id": String(slot_item.id),
			"quantity": int(slot["quantity"]),
		})
	return out


func deserialize(data: Array, item_registry: Dictionary) -> void:
	_slots.clear()
	for entry: Variant in data:
		if not (entry is Dictionary):
			continue
		var dict: Dictionary = entry as Dictionary
		var item_id: StringName = StringName(str(dict.get("id", "")))
		var qty: int = int(dict.get("quantity", 0))
		if qty <= 0 or not item_registry.has(item_id):
			continue
		var item_res: ItemData = item_registry[item_id] as ItemData
		if item_res != null:
			add_item(item_res, qty)
	_emit_changed()


func _emit_changed() -> void:
	inventory_changed.emit(_slots.size(), max_slots)
	EventBus.inventory_updated.emit(_slots.size(), max_slots)
