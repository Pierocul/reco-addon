extends Resource
class_name RecoPerfil

## Quien esta jugando, segun RECO: su arquetipo y donde cae en cada eje.
## Viene del test de la web (o del selector de demostracion) y es lo unico que
## el addon sabe de la persona: ni su nombre ni su cuenta. Quien hace el juego
## adapta por arquetipo sin saber quien juega.

## El codigo del arquetipo, por ejemplo "Z.O.I.N".
@export var codigo: String = ""
## Los cuatro ejes de 0 a 100, medidos hacia la letra alta: social, caos,
## intenso y narrativo.
@export var ejes: Dictionary = {}
## Los arquetipos que quedaron casi a la misma distancia (rasgos satelite).
@export var satelites: Array[String] = []
## Si salio del selector de demostracion y no de un test.
@export var simulado: bool = false


func nombre() -> String:
	return RecoArquetipos.nombre_de(codigo)


func familia() -> String:
	return RecoArquetipos.familia_de(codigo)


func color() -> Color:
	return RecoArquetipos.color_de(familia())


func eje(clave: String) -> float:
	return float(ejes.get(clave, 50))


func a_diccionario() -> Dictionary:
	return {
		"codigo": codigo,
		"ejes": ejes,
		"satelites": satelites,
		"simulado": simulado,
	}


## Arma un perfil desde lo que devuelve el servidor (o lo guardado). Acepta los
## nombres de la tabla de la web y los del addon.
static func desde_diccionario(datos: Dictionary) -> RecoPerfil:
	var perfil := RecoPerfil.new()
	perfil.codigo = String(datos.get("codigo", ""))
	var ejes_leidos: Variant = datos.get("ejes")
	if ejes_leidos is Dictionary and not (ejes_leidos as Dictionary).is_empty():
		for clave in ejes_leidos:
			perfil.ejes[String(clave)] = float(ejes_leidos[clave])
	else:
		perfil.ejes = RecoArquetipos.ejes_desde_codigo(perfil.codigo)
	var satelites_leidos: Variant = datos.get("satelites")
	if satelites_leidos is Array:
		for satelite in satelites_leidos:
			perfil.satelites.append(String(satelite))
	perfil.simulado = bool(datos.get("simulado", false))
	return perfil
