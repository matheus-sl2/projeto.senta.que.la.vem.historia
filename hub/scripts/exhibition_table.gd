class_name ExhibitionTable
extends StaticBody2D

## ExhibitionTable (Mesa Temática de Memória e Conquista)
## Representa o espaço físico dedicado a cada figura histórica no Hub.
## Reúne o livro interativo (MemoryTrigger) e o espaço de troféu (AchievementMiniature).

@export_group("Configuração do Personagem")
## Identificador único da história/DLC (ex: "santos_dumont")
@export var character_id: String = "santos_dumont"

## Nome de exibição na placa da mesa
@export var character_display_name: String = "Santos Dumont"

@export_group("Em Breve (Coming Soon)")
## Se verdadeiro, esta mesa representa uma história futura em desenvolvimento
@export var is_coming_soon: bool = false
## Mensagem exibida ao encostar na mesa
@export var coming_soon_text: String = "Novas histórias estão chegando..."

@export_group("Nós Filhos")
@export var memory_trigger: MemoryTrigger
@export var achievement_miniature: CanvasItem
@export var table_label: Label


func _ready() -> void:
	_setup_memory_trigger()
	_update_table_visuals()
	_check_story_achievement()

	if has_node("Relic_Cap1_Gear"):
		if character_id == "santos_dumont":
			if is_instance_valid(SaveManager) and SaveManager.is_chapter_completed("cap_1"):
				$Relic_Cap1_Gear.visible = true
			else:
				$Relic_Cap1_Gear.visible = false
		else:
			$Relic_Cap1_Gear.visible = false



## Configura o gatilho da memória com o ID e o nome do personagem
func _setup_memory_trigger() -> void:
	if memory_trigger == null:
		memory_trigger = get_node_or_null("MemoryTrigger") as MemoryTrigger

	if memory_trigger != null:
		memory_trigger.memory_id = character_id
		memory_trigger.is_coming_soon = is_coming_soon
		memory_trigger.coming_soon_text = coming_soon_text

		if is_coming_soon:
			memory_trigger.position = Vector2(0, -4)
			memory_trigger.prompt_text = coming_soon_text
		else:
			if not character_display_name.is_empty():
				memory_trigger.prompt_text = "Pressione [E] ou [Enter] para abrir as memórias de %s" % character_display_name


## Atualiza o rótulo de identificação da mesa
func _update_table_visuals() -> void:
	if table_label == null:
		table_label = get_node_or_null("TableLabel") as Label
	if table_label != null and not character_display_name.is_empty():
		if is_coming_soon:
			table_label.text = "🔒 " + character_display_name
		else:
			table_label.text = "🏛️ " + character_display_name

	if is_coming_soon and memory_trigger != null:
		var book := memory_trigger.get_node_or_null("Visual/Book") as ColorRect
		if book != null:
			book.color = Color(0.28, 0.35, 0.52, 1)


## Consulta o SaveManager e exibe o troféu se o personagem tiver sua história concluída
func _check_story_achievement() -> void:
	if achievement_miniature == null:
		achievement_miniature = get_node_or_null("AchievementMiniature") as CanvasItem

	if achievement_miniature != null:
		if is_coming_soon:
			achievement_miniature.visible = false
			return

		var is_completed: bool = false
		if is_instance_valid(SaveManager):
			if SaveManager.has_method("is_story_completed"):
				is_completed = SaveManager.is_story_completed(character_id)
			elif SaveManager.has_method("is_chapter_completed"):
				is_completed = SaveManager.is_chapter_completed("cap_3")

		achievement_miniature.visible = is_completed
		print("[ExhibitionTable] Mesa de '%s' -> Troféu visível: %s" % [character_id, is_completed])

	if has_node("Relic_Cap1_Gear"):
		if character_id == "santos_dumont":
			var is_cap1_done: bool = false
			if is_instance_valid(SaveManager) and SaveManager.has_method("is_chapter_completed"):
				is_cap1_done = SaveManager.is_chapter_completed("cap_1")
			$Relic_Cap1_Gear.visible = is_cap1_done
		else:
			$Relic_Cap1_Gear.visible = false
