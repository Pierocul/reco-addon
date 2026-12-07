extends RefCounted
class_name RecoArquetipos

## Los 16 arquetipos del Modelo Estructural RECO, igual que en la web
## (reco-test.vercel.app). Es la unica copia de la taxonomia dentro del addon:
## si la web cambia un nombre, se cambia aca y en ningun otro lado.
##
## El codigo es una letra por eje, en este orden:
##   S/Z  Social o Solitario
##   O/C  Orden o Caos
##   I/K  Intenso o Casual
##   M/N  Mecanico o Narrativo

const FAMILIAS: Array[String] = ["Dominadores", "Narrativos", "Sociales", "Dinámicos"]

## Los colores de cada familia en la web.
const COLOR_FAMILIA: Dictionary = {
	"Dominadores": Color("#e84010"),
	"Narrativos": Color("#0e6e45"),
	"Sociales": Color("#7b2fbe"),
	"Dinámicos": Color("#0000ff"),
}

const AZUL_RECO := Color("#0000ff")

const TODOS: Dictionary = {
	"Z.O.K.M": {"nombre": "El Complecionista", "familia": "Dominadores", "lema": "100% coleccionables"},
	"Z.O.I.M": {"nombre": "El Optimizador", "familia": "Dominadores", "lema": "Granjas y eficiencia"},
	"S.O.I.M": {"nombre": "El Estratega", "familia": "Dominadores", "lema": "Dominar el meta"},
	"Z.C.I.M": {"nombre": "El Ejecutor", "familia": "Dominadores", "lema": "Speedruns y habilidad pura"},
	"Z.C.I.N": {"nombre": "Odiseo", "familia": "Narrativos", "lema": "Mundos épicos"},
	"Z.C.K.N": {"nombre": "El Errante", "familia": "Narrativos", "lema": "Mundo abierto, sin misión"},
	"Z.O.K.N": {"nombre": "El Contemplativo", "familia": "Narrativos", "lema": "Jueguitos lindos, relax"},
	"Z.O.I.N": {"nombre": "El Historiador", "familia": "Narrativos", "lema": "Lore profundo y wikis"},
	"S.C.K.N": {"nombre": "El Troll", "familia": "Sociales", "lema": "Caos y diversión grupal"},
	"S.O.I.N": {"nombre": "El Roleplayer", "familia": "Sociales", "lema": "Inmersión seria, GTA RP"},
	"S.C.I.M": {"nombre": "El Animal", "familia": "Sociales", "lema": "Reflejos y adrenalina"},
	"S.O.K.N": {"nombre": "El Tradicional", "familia": "Sociales", "lema": "Historia con amigos"},
	"S.C.K.M": {"nombre": "El Alma de la Fiesta", "familia": "Dinámicos", "lema": "Party games, caos grupal"},
	"S.O.K.M": {"nombre": "El Support", "familia": "Dinámicos", "lema": "Rol claro, ayudar al equipo"},
	"Z.C.K.M": {"nombre": "El Jackass", "familia": "Dinámicos", "lema": "Arcade rápido, sin ataduras"},
	"S.C.I.N": {"nombre": "El Bardo", "familia": "Dinámicos", "lema": "Narrativas espontáneas"},
}

## Los nombres de los cuatro ejes, en el orden del codigo, con la letra alta
## (la que el porcentaje mide) y la baja.
const EJES: Array[Dictionary] = [
	{"clave": "social", "alta": "S", "baja": "Z", "nombre_alta": "Social", "nombre_baja": "Solitario"},
	{"clave": "caos", "alta": "C", "baja": "O", "nombre_alta": "Caos", "nombre_baja": "Orden"},
	{"clave": "intenso", "alta": "I", "baja": "K", "nombre_alta": "Intenso", "nombre_baja": "Casual"},
	{"clave": "narrativo", "alta": "N", "baja": "M", "nombre_alta": "Narrativo", "nombre_baja": "Mecánico"},
]


static func existe(codigo: String) -> bool:
	return TODOS.has(codigo)


static func nombre_de(codigo: String) -> String:
	return String(TODOS.get(codigo, {}).get("nombre", codigo))


static func familia_de(codigo: String) -> String:
	return String(TODOS.get(codigo, {}).get("familia", ""))


static func color_de(familia: String) -> Color:
	return COLOR_FAMILIA.get(familia, AZUL_RECO)


static func de_familia(familia: String) -> Array[String]:
	var codigos: Array[String] = []
	for codigo in TODOS:
		if TODOS[codigo]["familia"] == familia:
			codigos.append(codigo)
	return codigos


## Si un resultado viejo no trae porcentajes, se arman desde las letras: 75 hacia
## la letra que salio. No es la medicion, pero deja el perfil usable.
static func ejes_desde_codigo(codigo: String) -> Dictionary:
	var letras: PackedStringArray = codigo.split(".")
	var ejes: Dictionary = {}
	for i in EJES.size():
		var eje: Dictionary = EJES[i]
		var letra: String = letras[i] if i < letras.size() else ""
		ejes[eje["clave"]] = 75 if letra == eje["alta"] else 25
	return ejes
