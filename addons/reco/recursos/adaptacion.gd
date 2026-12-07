@tool
extends Resource
class_name RecoAdaptacion

## Todo lo que un juego le entrega a RECO: que cambia segun el arquetipo y que
## se observa. Un juego tiene una sola, y se nombra en Configuracion del
## proyecto, en reco/juego/adaptacion.
##
## Es un recurso para que el desarrollador lo edite en el inspector sin tocar
## el codigo del addon ni el de su juego.

@export var ajustes: Array[RecoAjuste] = []
@export var observaciones: Array[RecoObservacion] = []
## Lo que se le cuenta a la persona de cada familia, en el panel de RECO:
## "En tu partida va a haber...". Familia -> texto.
@export var experiencia_por_familia: Dictionary = {}


func experiencia_para(perfil: RecoPerfil) -> String:
	if perfil == null:
		return ""
	return String(experiencia_por_familia.get(perfil.familia(), ""))
