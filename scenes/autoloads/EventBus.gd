extends Node

## Barramento global de eventos tipados para desacoplamento entre jogador, luz, áudio e ameaças.

signal player_stamina_changed(current: float, max_stamina: float)
signal player_health_changed(current: float, max_health: float)
signal player_status_changed(status_name: StringName, active: bool)
signal player_state_changed(previous_state: StringName, new_state: StringName)

signal noise_emitted(origin: Vector3, radius: float, intensity: float, source_tag: StringName)
signal flashlight_toggled(is_on: bool)
signal flashlight_battery_changed(current: float, max_battery: float)
signal light_exposure_changed(origin: Vector3, intensity: float)

signal camera_mode_changed(is_first_person: bool)
signal interaction_prompt_changed(prompt_text: String, target: Node)
signal interact_requested(actor: Node, target: Node)

signal threat_alert_changed(level: float, source: Node)
signal zone_transition_requested(target_zone: String, spawn_id: String)
signal lore_collected(lore_id: StringName)

signal inventory_updated(used_slots: int, max_slots: int)
signal character_selected(profile: Resource)
signal time_period_changed(new_period: int, day_count: int)
signal save_completed(slot_name: String, success: bool)
signal load_completed(slot_name: String, success: bool)
