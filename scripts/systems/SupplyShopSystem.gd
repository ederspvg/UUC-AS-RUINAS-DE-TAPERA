class_name SupplyShopSystem
extends Node

## Gerenciador econômico do Armazém de Suprimentos em Vila Nova de Tapera (Z01).

signal transaction_completed(item_id: StringName, quantity: int, remaining_brl: int)
signal transaction_failed(reason: String)

@export var catalog_paths: Array[String] = [
	"res://data/items/battery_pack.tres",
	"res://data/items/mask_filter.tres",
	"res://data/items/bandage.tres",
	"res://data/items/flare.tres",
]

var _catalog: Dictionary = {}


func _ready() -> void:
	reload_catalog()


func reload_catalog() -> void:
	_catalog.clear()
	for path: String in catalog_paths:
		var res: Resource = ResourceLoader.load(path)
		if res is ItemData:
			var item: ItemData = res as ItemData
			_catalog[item.id] = item


func get_catalog_items() -> Array[ItemData]:
	if _catalog.is_empty():
		reload_catalog()
	var list: Array[ItemData] = []
	for item_v: Variant in _catalog.values():
		list.append(item_v as ItemData)
	return list


func get_item(item_id: StringName) -> ItemData:
	if _catalog.is_empty():
		reload_catalog()
	return _catalog.get(item_id, null) as ItemData


func buy_item(item_id: StringName, quantity: int, inventory: InventorySystem) -> bool:
	if quantity <= 0 or inventory == null:
		transaction_failed.emit("Quantidade ou inventário inválido.")
		return false

	var item: ItemData = get_item(item_id)
	if item == null:
		transaction_failed.emit("Item não disponível no armazém: " + String(item_id))
		return false

	var total_cost: int = item.value_brl * quantity
	if SaveSystem.currency_brl < total_cost:
		transaction_failed.emit("Saldo insuficiente (necessário R$ %d)." % total_cost)
		return false

	var added: int = inventory.add_item(item, quantity)
	if added < quantity:
		if added > 0:
			inventory.remove_item(item_id, added)
		transaction_failed.emit("Mochila sem espaço suficiente.")
		return false

	SaveSystem.currency_brl -= total_cost
	transaction_completed.emit(item_id, quantity, SaveSystem.currency_brl)
	return true


func sell_item(item_id: StringName, quantity: int, inventory: InventorySystem) -> int:
	if quantity <= 0 or inventory == null:
		return 0
	var item: ItemData = get_item(item_id)
	if item == null or not inventory.has_item(item_id, quantity):
		return 0
	if not inventory.remove_item(item_id, quantity):
		return 0
	var refund: int = maxi(1, int(floor(float(item.value_brl) * 0.5))) * quantity
	SaveSystem.currency_brl += refund
	transaction_completed.emit(item_id, -quantity, SaveSystem.currency_brl)
	return refund
