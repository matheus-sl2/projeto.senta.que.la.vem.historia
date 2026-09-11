class_name PuzzleEngrenagens
extends Node2D

## PuzzleEngrenagens (Capítulo 1 - Puzzle 2: Movimento Circular)
## Fazenda Arindeúva: Conversão do movimento oscilatório a vapor em rotação contínua.
## Encaixe mecânico de engrenagens pequenas e grandes nos ItemSlots.

signal puzzle_completed()

## Configuração mecânica correta para rotação e transmissão de torque
const REQUIRED_SEQUENCE: Dictionary = {
	"slot_motor": "engrenagem_grande",
	"slot_intermediario": "engrenagem_pequena",
	"slot_moinho": "engrenagem_grande"
}

@onready var slots_container: Node2D = $GearSlots
@onready var feedback_label: Label = $HUD/Margin/Panel/VBox/FeedbackLabel
@onready var status_label: Label = $HUD/Margin/Panel/VBox/StatusLabel
@onready var finish_button: Button = $HUD/Margin/Panel/VBox/FinishButton
@onready var return_button: Button = $HUD/Margin/Panel/VBox/ReturnButton

var _is_completed: bool = false
var _slots: Array[ItemSlot] = []


func _ready() -> void:
	_collect_and_connect_slots()
	_update_transmission_status()

	if finish_button != null:
		finish_button.visible = false
		finish_button.pressed.connect(_on_finish_chapter_pressed)

	if return_button != null:
		return_button.pressed.connect(_on_return_pressed)


func _collect_and_connect_slots() -> void:
	_slots.clear()
	if slots_container != null:
		for child in slots_container.get_children():
			if child is ItemSlot:
				var slot := child as ItemSlot
				_slots.append(slot)
				slot.item_placed.connect(_on_slot_changed)
				slot.item_removed.connect(_on_slot_changed)


func _on_slot_changed(_arg1 = null, _arg2 = null) -> void:
	if _is_completed:
		return

	_update_transmission_status()
	_check_victory_condition()


func _update_transmission_status() -> void:
	var placed_count: int = 0
	var correct_count: int = 0

	for slot in _slots:
		if not slot.slot_item.is_empty():
			placed_count += 1
			if REQUIRED_SEQUENCE.get(slot.slot_id, "") == slot.slot_item:
				correct_count += 1

	if status_label != null:
		status_label.text = "Engrenagens acopladas: %d/%d (Alinhadas: %d/%d)" % [
			placed_count,
			REQUIRED_SEQUENCE.size(),
			correct_count,
			REQUIRED_SEQUENCE.size()
		]


func _check_victory_condition() -> void:
	for slot in _slots:
		var expected_item: String = REQUIRED_SEQUENCE.get(slot.slot_id, "")
		if slot.slot_item != expected_item:
			return

	_handle_victory()


func _handle_victory() -> void:
	_is_completed = true
	print("[PuzzleEngrenagens] Movimento circular alcançado com sucesso!")

	if feedback_label != null:
		feedback_label.text = "⚙️ ROTAÇÃO CONTÍNUA ALCANÇADA!\nO jovem Alberto Santos Dumont compreende o poder da transmissão mecânica!\nCapítulo 1 concluído com sucesso!"
		feedback_label.modulate = Color(0.3, 0.95, 0.4)

	# Marca o Capítulo 1 como concluído e desbloqueia o Capítulo 2
	if is_instance_valid(SaveManager):
		SaveManager.mark_chapter_completed("cap_1")
		SaveManager.unlock_chapter("cap_2")

	# Notifica o EventBus
	if is_instance_valid(EventBus):
		EventBus.puzzle_solved.emit("modulo_dumont", "engrenagens_do_cafe", {
			"chapter": "cap_1",
			"puzzle": "engrenagens",
			"success": true
		})
		EventBus.memory_completed.emit("cap_1", {
			"artifact_id": "engrenagem_arindeuva",
			"score": 100
		})

	puzzle_completed.emit()

	if finish_button != null:
		finish_button.visible = true
		finish_button.text = "🏆 Concluir Capítulo 1 e Retornar ao Hub"


func _on_finish_chapter_pressed() -> void:
	get_tree().change_scene_to_file("res://hub/scenes/hub_main.tscn")


func _on_return_pressed() -> void:
	get_tree().change_scene_to_file("res://hub/scenes/hub_main.tscn")
