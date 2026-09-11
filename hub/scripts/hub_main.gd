class_name HubMain
extends Node2D

## HubMain (Salão Central da Biblioteca)
## Controla o ambiente principal do Hub.
## A exibição de troféus e os gatilhos de memórias agora são gerenciados de forma
## modular por cada ExhibitionTable temática presente no salão.


func _ready() -> void:
	print("[HubMain] Salão Central inicializado com sucesso.")
