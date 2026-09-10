class_name SaveManagerNode
extends Node

## SaveManager (Autoload)
## Gerencia a persistência de dados em formato JSON em user://save_game.json.
## Mantém estrita separação entre o estado do Hub e o progresso individual de cada Memória (DLC).

const SAVE_FILE_PATH: String = "user://save_game.json"

## Dicionário em memória com o estado completo do jogo
var data: Dictionary = {}

## Estrutura padrão inicial (usada para novos jogos ou reset)
const DEFAULT_SAVE_STRUCTURE: Dictionary = {
	"meta": {
		"version": "1.0.0",
		"timestamp": 0,
		"game_name": "Senta que lá vem História"
	},
	"hub": {
		"player_position": { "x": 0.0, "y": 0.0 },
		"unlocked_artifacts": [], # IDs de objetos/troféus exibidos no salão da biblioteca
		"read_books": [],
		"flags": {}
	},
	"memories": {
		"modulo_dumont": {
			"unlocked": true,
			"completed": false,
			"current_phase": "infancia_cabangu",
			"solved_puzzles": [],
			"collected_documents": [],
			"custom_state": {}
		}
	},
	"settings": {
		"master_volume": 1.0,
		"music_volume": 0.8,
		"sfx_volume": 0.8
	}
}


func _ready() -> void:
	load_game()


# ------------------------------------------------------------------------------
# OPERAÇÕES DE DISCO (PERSISTÊNCIA JSON)
# ------------------------------------------------------------------------------

## Carrega os dados do arquivo JSON local. Se não existir, gera a estrutura default.
func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_FILE_PATH):
		print("[SaveManager] Arquivo de save não encontrado. Inicializando novo save padrão.")
		data = DEFAULT_SAVE_STRUCTURE.duplicate(true)
		save_game()
		return true

	var file := FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	if file == null:
		var err := FileAccess.get_open_error()
		var msg := "[SaveManager] Erro ao abrir arquivo de save para leitura: %d" % err
		push_error(msg)
		if has_node("/root/EventBus"):
			get_node("/root/EventBus").save_error.emit(msg)
		return false

	var json_text := file.get_as_text()
	file.close()

	var json := JSON.new()
	var error := json.parse(json_text)
	if error != OK:
		var msg := "[SaveManager] Erro ao processar JSON (Linha %d): %s" % [json.get_error_line(), json.get_error_message()]
		push_error(msg)
		if has_node("/root/EventBus"):
			get_node("/root/EventBus").save_error.emit(msg)
		return false

	if not (json.data is Dictionary):
		push_error("[SaveManager] Formato inválido de save (esperado Dicionário raiz).")
		return false

	# Mescla com os padrões para garantir compatibilidade retroativa com novos módulos
	data = _merge_dictionaries(DEFAULT_SAVE_STRUCTURE.duplicate(true), json.data)
	print("[SaveManager] Save carregado com sucesso.")

	if has_node("/root/EventBus"):
		get_node("/root/EventBus").game_loaded.emit()

	return true


## Serializa o dicionário de dados em JSON formatado e grava em disco.
func save_game() -> bool:
	data["meta"]["timestamp"] = Time.get_unix_time_from_system()

	var file := FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	if file == null:
		var err := FileAccess.get_open_error()
		var msg := "[SaveManager] Falha ao abrir save para escrita: %d" % err
		push_error(msg)
		if has_node("/root/EventBus"):
			get_node("/root/EventBus").save_error.emit(msg)
		return false

	var json_string := JSON.stringify(data, "\t")
	file.store_string(json_string)
	file.close()

	print("[SaveManager] Jogo salvo com sucesso em: ", SAVE_FILE_PATH)
	if has_node("/root/EventBus"):
		get_node("/root/EventBus").game_saved.emit()

	return true


## Reinicia todos os dados para o padrão de fábrica
func reset_save() -> void:
	data = DEFAULT_SAVE_STRUCTURE.duplicate(true)
	save_game()


# ------------------------------------------------------------------------------
# ACESSORES MODULARES - ESTADO DO HUB
# ------------------------------------------------------------------------------

func get_hub_data() -> Dictionary:
	return data.get("hub", {})


func set_hub_player_position(pos: Vector2) -> void:
	if not data.has("hub"):
		data["hub"] = {}
	data["hub"]["player_position"] = { "x": pos.x, "y": pos.y }


func get_hub_player_position() -> Vector2:
	var pos_dict: Dictionary = data.get("hub", {}).get("player_position", { "x": 0.0, "y": 0.0 })
	return Vector2(pos_dict.get("x", 0.0), pos_dict.get("y", 0.0))


func unlock_hub_artifact(artifact_id: String) -> void:
	var artifacts: Array = data.get("hub", {}).get("unlocked_artifacts", [])
	if not artifacts.has(artifact_id):
		artifacts.append(artifact_id)
		data["hub"]["unlocked_artifacts"] = artifacts
		save_game()


# ------------------------------------------------------------------------------
# ACESSORES MODULARES - ESTADO DE MEMÓRIAS (DLCs)
# ------------------------------------------------------------------------------

## Retorna os dados da memória informada. Se não existir no save, inicializa um registro limpo.
func get_memory_data(memory_id: String) -> Dictionary:
	if not data.has("memories"):
		data["memories"] = {}

	if not data["memories"].has(memory_id):
		data["memories"][memory_id] = {
			"unlocked": true,
			"completed": false,
			"current_phase": "start",
			"solved_puzzles": [],
			"collected_documents": [],
			"custom_state": {}
		}

	return data["memories"][memory_id]


## Atualiza campos genéricos da memória sem acoplamento de código
func update_memory_data(memory_id: String, key: String, value: Variant) -> void:
	var mem_data := get_memory_data(memory_id)
	mem_data[key] = value
	data["memories"][memory_id] = mem_data


## Registra um puzzle resolvido em uma memória específica
func mark_puzzle_solved(memory_id: String, puzzle_id: String) -> void:
	var mem_data := get_memory_data(memory_id)
	var solved: Array = mem_data.get("solved_puzzles", [])
	if not solved.has(puzzle_id):
		solved.append(puzzle_id)
		mem_data["solved_puzzles"] = solved
		data["memories"][memory_id] = mem_data
		save_game()


## Registra documento histórico coletado
func mark_document_collected(memory_id: String, doc_id: String) -> void:
	var mem_data := get_memory_data(memory_id)
	var docs: Array = mem_data.get("collected_documents", [])
	if not docs.has(doc_id):
		docs.append(doc_id)
		mem_data["collected_documents"] = docs
		data["memories"][memory_id] = mem_data
		save_game()


## Marca a memória como concluída e desbloqueia o artefato correspondente na biblioteca (Hub)
func complete_memory(memory_id: String, unlocked_artifact_id: String = "") -> void:
	var mem_data := get_memory_data(memory_id)
	mem_data["completed"] = true
	data["memories"][memory_id] = mem_data

	if not unlocked_artifact_id.is_empty():
		unlock_hub_artifact(unlocked_artifact_id)

	save_game()


# ------------------------------------------------------------------------------
# UTILITÁRIOS INTERNOS
# ------------------------------------------------------------------------------

## Mesclagem recursiva de dicionários para preservar chaves novas sem perder dados salvos do usuário
func _merge_dictionaries(base: Dictionary, patch: Dictionary) -> Dictionary:
	var result := base.duplicate(true)
	for key in patch:
		if result.has(key) and (result[key] is Dictionary) and (patch[key] is Dictionary):
			result[key] = _merge_dictionaries(result[key], patch[key])
		else:
			result[key] = patch[key]
	return result
