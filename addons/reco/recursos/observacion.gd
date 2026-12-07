@tool
extends Resource
class_name RecoObservacion

## Una senal del juego que RECO escucha y anota. Es la otra mitad del addon:
## los ajustes cambian el juego, las observaciones miden como se juega.
##
## RECO se conecta solo, igual que el sonido de Ultima Milla: el juego no sabe
## que lo estan mirando. Lo anotado se resume por sesion y, si la persona esta
## conectada, se manda al servidor para cruzarlo con su arquetipo.

## A quien se escucha, con las mismas tres formas que RecoAjuste.objetivo.
@export var objetivo: String = ""
## La senal, tal como esta declarada en el script.
@export var senal: StringName = &""
## Con que nombre queda anotada. Si va vacio, el de la senal.
@export var evento: StringName = &""
## Si al llegar esta senal termina la sesion (por ejemplo, el fin de una
## corrida): se manda el resumen y empieza otra.
@export var cierra_sesion: bool = false


func nombre_evento() -> StringName:
	return evento if evento != &"" else senal
