class_name CoffeeRouteManager
extends Node2D

## CoffeeRouteManager (Capítulo 1 - A Rota do Café)
## Gerencia a validação dos trilhos nos ItemSlots para conectar a Fazenda Arindeúva à usina.
## Conecta os slots da cena, valida a sequência e gerencia o salvamento e retorno ao Hub.

signal puzzle_completed()

@export_group("Solução do Quebra-Cabeça")
## Sequência ordenada de itens esperada para a vitória do puzzle
@export var expected_solution: Array[String] = [
	"trilho_horizontal",
	"trilho_curvo",
	"trilho_vertical",
	"trilho_horizontal"
]

@export_group("Configurações de Transição")
## Tempo em segundos para retornar ao Hub após vencer o puzzle
@export var victory_delay: float = 2.0
## Caminho da cena do Hub Central
@export_file("*.tscn") var hub_scene_path: String = "res://hub/scenes/hub_main.tscn"

## Estado atual de preenchimento dos slots (mesmo tamanho de expected_solution)
var current_state: Array[String] = []

var _is_won: bool = false
var _slots: Array[ItemSlot] = []

# Referências opcionais de UI na cena
@onready var feedback_label: Label = get_node_or_null("HUD/Margin/Panel/VBox/FeedbackLabel") as Label
@onready var status_label: Label = get_node_or_null("HUD/Margin/Panel/VBox/StatusLabel") as Label
@onready var return_button: Button = get_node_or_null("HUD/Margin/Panel/VBox/ReturnButton") as Button


func _ready() -> void:
	_initialize_puzzle_state()
	_find_and_connect_slots()
	_update_ui()

	if return_button != null:
		return_button.pressed.connect(_on_return_pressed)


## Inicializa o array current_state com o mesmo tamanho da solução esperada
func _initialize_puzzle_state() -> void:
	current_state.clear()
	current_state.resize(expected_solution.size())
	current_state.fill("")


## Encontra todos os ItemSlots na cena e conecta seus sinais de preenchimento
func _find_and_connect_slots() -> void:
	_slots.clear()

	# 1. Procura slots adicionados ao grupo 'puzzle_slots'
	var group_nodes := get_tree().get_nodes_in_group("puzzle_slots")
	for node in group_nodes:
		if node is ItemSlot and node.is_inside_tree() and is_ancestor_of(node):
			_slots.append(node as ItemSlot)

	# 2. Se não houver nós no grupo, busca recursivamente na árvore de filhos
	if _slots.is_empty():
		_find_slots_recursive(self, _slots)

	# 3. Ordena os slots pelo slot_index para corresponder à ordem da solução
	_slots.sort_custom(func(a: ItemSlot, b: ItemSlot) -> bool:
		return a.slot_index < b.slot_index
	)

	# 4. Configura e conecta cada slot
	for i in range(_slots.size()):
		var slot := _slots[i]
		# Se slot_index não foi setado no editor, atribui pela posição sequencial
		if slot.slot_index == 0 and i > 0:
			slot.slot_index = i

		slot.item_placed.connect(_on_slot_filled)
		slot.item_removed.connect(_on_slot_cleared)

		# Sincroniza estado inicial caso o slot já inicie preenchido
		if not slot.slot_item.is_empty() and slot.slot_index < current_state.size():
			current_state[slot.slot_index] = slot.slot_item


## Busca recursiva auxiliar para encontrar ItemSlots
func _find_slots_recursive(node: Node, result: Array[ItemSlot]) -> void:
	for child in node.get_children():
		if child is ItemSlot:
			result.append(child as ItemSlot)
		else:
			_find_slots_recursive(child, result)


## Callback acionado quando um slot é preenchido com uma peça
func _on_slot_filled(item_id: String, slot_index: int) -> void:
	if _is_won:
		return

	if slot_index >= 0 and slot_index < current_state.size():
		current_state[slot_index] = item_id
		print("[CoffeeRouteManager] Slot %d preenchido com: %s" % [slot_index, item_id])
	else:
		push_warning("[CoffeeRouteManager] slot_index fora dos limites: %d (max: %d)" % [slot_index, current_state.size() - 1])

	_update_ui()
	_check_win_condition()


## Callback acionado quando um slot é esvaziado pelo jogador
func _on_slot_cleared(slot_index: int) -> void:
	if _is_won:
		return

	if slot_index >= 0 and slot_index < current_state.size():
		current_state[slot_index] = ""
		print("[CoffeeRouteManager] Slot %d esvaziado." % slot_index)

	_update_ui()


## Verifica se o estado atual dos slots corresponde exatamente à solução esperada
func _check_win_condition() -> void:
	if _is_won:
		return

	# Compara o estado atual com a solução esperada
	if current_state == expected_solution:
		_is_won = true
		print("Puzzle Concluído!")
		_handle_victory()


## Executa as ações de vitória, registro no save e retorno ao Hub
func _handle_victory() -> void:
	# Atualiza UI com mensagem de sucesso
	if feedback_label != null:
		feedback_label.text = "🚂 PUZZLE CONCLUÍDO!\nA rota de café foi conectada com sucesso! Retornando ao Hub..."
		feedback_label.modulate = Color(0.3, 0.95, 0.4)

	# Integração com SaveManager: conclui cap_1 e desbloqueia cap_2
	if is_instance_valid(SaveManager):
		SaveManager.mark_chapter_completed("cap_1")
		SaveManager.unlock_chapter("cap_2")
		print("[CoffeeRouteManager] Save atualizado: cap_1 concluído, cap_2 desbloqueado.")

	# Notificação opcional ao EventBus
	if is_instance_valid(EventBus):
		EventBus.puzzle_solved.emit("modulo_dumont", "rota_do_cafe", {
			"chapter": "cap_1",
			"solution": current_state,
			"success": true
		})

	puzzle_completed.emit()

	# Aguarda timer de 2 segundos antes de mudar de cena
	await get_tree().create_timer(victory_delay).timeout
	_return_to_hub()


## Retorna à cena do Hub Central
func _return_to_hub() -> void:
	if ResourceLoader.exists(hub_scene_path):
		get_tree().change_scene_to_file(hub_scene_path)
	else:
		push_error("[CoffeeRouteManager] Cena do Hub não encontrada: " + hub_scene_path)


func _on_return_pressed() -> void:
	_return_to_hub()


## Atualiza os textos de status na interface
func _update_ui() -> void:
	if status_label == null:
		return

	var filled_count: int = 0
	var correct_count: int = 0

	for i in range(current_state.size()):
		if not current_state[i].is_empty():
			filled_count += 1
			if i < expected_solution.size() and current_state[i] == expected_solution[i]:
				correct_count += 1

	status_label.text = "Trilhos posicionados: %d/%d (Corretos: %d/%d)" % [
		filled_count,
		expected_solution.size(),
		correct_count,
		expected_solution.size()
	]
