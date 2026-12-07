class_name ExtractionPoint
extends Interactable3D

## Rota de extração de emergência do Bio-Lab (Z08): conclui a expedição e registra troféu.

signal extraction_completed(profile_id: StringName, ending_data: Dictionary)
signal extraction_blocked(reason: String)

@export var required_dossier_flag: StringName = &"clue_dossie_final_serra_negra"

var is_extracted: bool = false


func _ready() -> void:
	super._ready()
	interaction_kind = &"extraction_point"
	prompt_text = "Extração de Emergência (Concluir Expedição) [E]"


func interact(actor: Node) -> bool:
	if is_extracted:
		return false
	if not super.interact(actor):
		return false

	if required_dossier_flag != &"" and not SaveSystem.has_flag(required_dossier_flag):
		extraction_blocked.emit("Colete o Dossiê Final do Projeto Serra Negra antes de extrair.")
		return false

	var ending: Dictionary = SaveSystem.complete_expedition(SaveSystem.active_profile_id)
	is_extracted = true
	SaveSystem.set_zone_state(&"Z08_LaboratorioHidreletrica", "extracted", true)
	extraction_completed.emit(SaveSystem.active_profile_id, ending)
	return true
