class_name SaveManagerNode
extends Node

## SaveManager (Autoload / Singleton)
## Gerencia a persistência de dados em formato JSON no caminho user://save_data.json.
## Controla o desbloqueio e a conclusão de capítulos históricos.

const SAVE_FILE_PATH: String = "user://save_data.json"

## Estrutura padrão inicial com todos os capítulos desbloqueados para o protótipo
const DEFAULT_SAVE_DATA: Dictionary = {
	"unlocked_chapters": ["cap_1", "cap_2", "cap_3", "cap_4", "cap_5"],
	"completed_chapters": []
}

## Dicionário em memória com o estado atual do save
var data: Dictionary = {}


func _ready() -> void:
	load_game()


# ------------------------------------------------------------------------------
# OPERAÇÕES DE DISCO (PERSISTÊNCIA JSON)
# ------------------------------------------------------------------------------

## Salva os dados em user://save_data.json utilizando JSON.stringify
func save_game() -> bool:
	var file := FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
	if file == null:
		var err := FileAccess.get_open_error()
		push_error("[SaveManager] Falha ao abrir arquivo para escrita: %d" % err)
		return false

	var json_string := JSON.stringify(data, "\t")
	file.store_string(json_string)
	file.close()

	print("[SaveManager] Jogo salvo com sucesso em: ", SAVE_FILE_PATH)
	if has_node("/root/EventBus"):
		get_node("/root/EventBus").game_saved.emit()

	return true


## Lê o arquivo usando JSON.parse_string, ou inicializa os dados padrão se não existir
func load_game() -> bool:
	if not FileAccess.file_exists(SAVE_FILE_PATH):
		print("[SaveManager] Arquivo de save não encontrado. Inicializando novo save padrão.")
		data = DEFAULT_SAVE_DATA.duplicate(true)
		save_game()
		return true

	var file := FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
	if file == null:
		var err := FileAccess.get_open_error()
		push_error("[SaveManager] Falha ao abrir arquivo para leitura: %d" % err)
		data = DEFAULT_SAVE_DATA.duplicate(true)
		return false

	var content := file.get_as_text()
	file.close()

	var parsed: Variant = JSON.parse_string(content)
	if parsed is Dictionary:
		data = parsed
		# Garante que as chaves obrigatórias estejam presentes
		if not data.has("unlocked_chapters"):
			data["unlocked_chapters"] = DEFAULT_SAVE_DATA["unlocked_chapters"].duplicate()
		if not data.has("completed_chapters"):
			data["completed_chapters"] = []
		print("[SaveManager] Save carregado com sucesso.")
	else:
		push_warning("[SaveManager] Conteúdo do JSON inválido. Restaurando padrão inicial.")
		data = DEFAULT_SAVE_DATA.duplicate(true)
		save_game()

	if has_node("/root/EventBus"):
		get_node("/root/EventBus").game_loaded.emit()

	return true


# ------------------------------------------------------------------------------
# FUNÇÕES UTILITÁRIAS DE CAPÍTULOS
# ------------------------------------------------------------------------------

## Verifica se determinado capítulo está desbloqueado
func is_chapter_unlocked(cap_id: String) -> bool:
	var unlocked: Array = data.get("unlocked_chapters", [])
	return unlocked.has(cap_id)


## Verifica se determinado capítulo está concluído
func is_chapter_completed(cap_id: String) -> bool:
	var completed: Array = data.get("completed_chapters", [])
	return completed.has(cap_id)


## Verifica se a história completa de um personagem específico foi concluída
func is_story_completed(character_id: String) -> bool:
	if character_id in ["santos_dumont", "modulo_dumont"]:
		return is_chapter_completed("cap_3") or is_chapter_completed("cap_5") or is_chapter_completed("santos_dumont")
	var completed: Array = data.get("completed_chapters", [])
	return completed.has(character_id) or completed.has(character_id + "_completed")


## Marca um capítulo como concluído e persiste a alteração imediatamente no JSON
func mark_chapter_completed(cap_id: String) -> void:
	var completed: Array = data.get("completed_chapters", [])
	if not completed.has(cap_id):
		completed.append(cap_id)
		data["completed_chapters"] = completed
		save_game()
		print("[SaveManager] Capítulo marcado como concluído: ", cap_id)


## Desbloqueia um novo capítulo caso ainda não esteja na lista e persiste no JSON
func unlock_chapter(cap_id: String) -> void:
	var unlocked: Array = data.get("unlocked_chapters", [])
	if not unlocked.has(cap_id):
		unlocked.append(cap_id)
		data["unlocked_chapters"] = unlocked
		save_game()
		print("[SaveManager] Novo capítulo desbloqueado: ", cap_id)


# ------------------------------------------------------------------------------
# COMPATIBILIDADE RETROATIVA (HELPERS PARA O RESTANTE DO CORE)
# ------------------------------------------------------------------------------

func get_memory_data(memory_id: String) -> Dictionary:
	if not data.has("memories"):
		data["memories"] = {}
	if not data["memories"].has(memory_id):
		data["memories"][memory_id] = {
			"puzzles_solved": [],
			"completed": false
		}
	return data["memories"][memory_id]


func mark_puzzle_solved(memory_id: String, puzzle_id: String) -> void:
	var mem_data := get_memory_data(memory_id)
	var solved: Array = mem_data.get("puzzles_solved", [])
	if not solved.has(puzzle_id):
		solved.append(puzzle_id)
		mem_data["puzzles_solved"] = solved
		save_game()


func complete_memory(memory_id: String, _artifact_id: String = "") -> void:
	var mem_data := get_memory_data(memory_id)
	mem_data["completed"] = true
	mark_chapter_completed(memory_id)
