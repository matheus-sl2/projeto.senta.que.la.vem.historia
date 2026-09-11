class_name GameManagerNode
extends Node

## GameManager (Autoload)
## Orquestrador do fluxo do jogo e troca de cenas entre o Hub e as Memórias (DLCs).
## Totalmente desacoplado: consome eventos via EventBus e delega dados ao SaveManager.

enum GameState {
	INITIALIZING,
	IN_HUB,
	LOADING_TRANSITION,
	IN_MEMORY
}

var current_state: GameState = GameState.INITIALIZING
var active_memory_id: String = ""

## Sinal direto de solicitação de memória
@warning_ignore("unused_signal")
signal memory_requested(memory_id: String)

## Caminho padrão da cena do Hub (biblioteca/salão central)
const HUB_SCENE_PATH: String = "res://hub/scenes/hub_main.tscn"

## Mapeamento de cenas de entrada de cada memória/DLC e capítulos
var memory_registry: Dictionary = {
	"modulo_dumont": "res://memories/modulo_dumont/scenes/dumont_entry.tscn",
	"cap_1": "res://memories/modulo_dumont/scenes/fazenda_arindeuva.tscn",
	"cap_1_fazenda": "res://memories/modulo_dumont/scenes/fazenda_arindeuva.tscn",
	"cap_1_trilhos": "res://memories/modulo_dumont/scenes/puzzle_trilhos.tscn",
	"cap_1_engrenagens": "res://memories/modulo_dumont/scenes/puzzle_engrenagens.tscn",
	"cap_2": "res://memories/modulo_dumont/scenes/dumont_entry.tscn",
	"cap_3": "res://memories/modulo_dumont/scenes/engineering_puzzle.tscn",
	"cap_4": "res://memories/modulo_dumont/scenes/dumont_entry.tscn",
	"cap_5": "res://memories/modulo_dumont/scenes/dumont_entry.tscn"
}


func _ready() -> void:
	memory_requested.connect(_on_memory_requested)
	_connect_signals()


func _connect_signals() -> void:
	if has_node("/root/EventBus"):
		var bus := get_node("/root/EventBus")
		bus.memory_requested.connect(_on_memory_requested)
		bus.memory_completed.connect(_on_memory_completed)
		bus.memory_exit_requested.connect(_on_memory_exit_requested)
		bus.puzzle_solved.connect(_on_puzzle_solved)
		bus.document_collected.connect(_on_document_collected)


# ------------------------------------------------------------------------------
# REGISTRO DINÂMICO DE MÓDULOS (PREPARAÇÃO PARA DLCs)
# ------------------------------------------------------------------------------

## Permite que novas DLCs registrem seu ponto de entrada dinamicamente ao iniciar
func register_memory_module(memory_id: String, entry_scene_path: String) -> void:
	memory_registry[memory_id] = entry_scene_path
	print("[GameManager] Memória registrada: %s -> %s" % [memory_id, entry_scene_path])


# ------------------------------------------------------------------------------
# TRANSIÇÃO: HUB -> MEMÓRIA
# ------------------------------------------------------------------------------

func _on_memory_requested(memory_id: String) -> void:
	if current_state == GameState.LOADING_TRANSITION:
		push_warning("[GameManager] Transição já em andamento.")
		return

	if not memory_registry.has(memory_id):
		push_error("[GameManager] Módulo de memória não encontrado no registro: " + memory_id)
		return

	var scene_path: String = memory_registry[memory_id]
	if not ResourceLoader.exists(scene_path):
		push_error("[GameManager] Arquivo de cena da memória não existe: " + scene_path)
		return

	_start_transition_to_memory(memory_id, scene_path)


func _start_transition_to_memory(memory_id: String, scene_path: String) -> void:
	current_state = GameState.LOADING_TRANSITION
	active_memory_id = memory_id
	print("[GameManager] Iniciando transição para a memória: %s (%s)" % [memory_id, scene_path])

	if has_node("/root/EventBus"):
		get_node("/root/EventBus").memory_loading_started.emit(memory_id)

	# Efetua a troca de cena padrão da Godot
	var err := get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("[GameManager] Falha ao trocar para a cena da memória: %s (Erro: %d)" % [scene_path, err])
		current_state = GameState.IN_HUB
		return

	# Aguarda a nova cena ser adicionada à árvore e estar pronta
	await get_tree().tree_changed
	await get_tree().process_frame

	var current := get_tree().current_scene
	if current != null:
		var initial_data := {}
		if has_node("/root/SaveManager"):
			initial_data = get_node("/root/SaveManager").get_memory_data(memory_id)

		if current.has_method("initialize_memory"):
			current.call("initialize_memory", initial_data)

		if current.has_signal("concluido") and not current.is_connected("concluido", Callable(self, "_on_memory_native_concluido")):
			current.connect("concluido", Callable(self, "_on_memory_native_concluido"))

	current_state = GameState.IN_MEMORY
	print("[GameManager] Memória carregada com sucesso: ", memory_id)

	if has_node("/root/EventBus"):
		get_node("/root/EventBus").memory_started.emit(memory_id)


# ------------------------------------------------------------------------------
# TRANSIÇÃO: MEMÓRIA -> HUB
# ------------------------------------------------------------------------------

func _on_memory_completed(memory_id: String, result_data: Dictionary) -> void:
	print("[GameManager] Memória concluída recebida pelo EventBus: ", memory_id)
	var artifact_id: String = result_data.get("artifact_id", "")

	if has_node("/root/SaveManager"):
		var sm := get_node("/root/SaveManager")
		sm.complete_memory(memory_id, artifact_id)

	_transition_back_to_hub()


func _on_memory_native_concluido(result_data: Dictionary = {}) -> void:
	print("[GameManager] Sinal nativo 'concluido' emitido pela cena da memória.")
	_on_memory_completed(active_memory_id, result_data)


func _on_memory_exit_requested(_memory_id: String) -> void:
	print("[GameManager] Retorno ao Hub solicitado.")
	_transition_back_to_hub()


func _transition_back_to_hub() -> void:
	current_state = GameState.LOADING_TRANSITION
	print("[GameManager] Retornando ao Hub principal...")

	var tree := get_tree()
	if ResourceLoader.exists(HUB_SCENE_PATH):
		tree.change_scene_to_file(HUB_SCENE_PATH)
	else:
		push_warning("[GameManager] HUB_SCENE_PATH ainda não criada: " + HUB_SCENE_PATH)

	active_memory_id = ""
	current_state = GameState.IN_HUB

	if has_node("/root/EventBus"):
		get_node("/root/EventBus").hub_entered.emit()


# ------------------------------------------------------------------------------
# TRATAMENTO DE PUZZLES E NOTAS HISTÓRICAS
# ------------------------------------------------------------------------------

func _on_puzzle_solved(memory_id: String, puzzle_id: String, _details: Dictionary) -> void:
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").mark_puzzle_solved(memory_id, puzzle_id)


func _on_document_collected(memory_id: String, doc_id: String) -> void:
	if has_node("/root/SaveManager"):
		get_node("/root/SaveManager").mark_document_collected(memory_id, doc_id)
