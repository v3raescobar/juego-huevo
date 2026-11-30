extends Control

# Cambia esta ruta por la de tu primer nivel
const NIVEL_INICIAL = "res://node_2d.tscn"

@onready var boton_jugar: Button = $botones/botonJugar
@onready var boton_salir: Button = $botones/botonSalir


func _ready():

	boton_jugar.pressed.connect(
		_on_jugar_pressed
	)

	boton_salir.pressed.connect(
		_on_salir_pressed
	)

	boton_jugar.grab_focus()


func _on_jugar_pressed():

	get_tree().change_scene_to_file(
		NIVEL_INICIAL
	)


func _on_salir_pressed():

	get_tree().quit()
