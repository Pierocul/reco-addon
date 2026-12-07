@tool
extends EditorPlugin

## Al activar el addon: registra el autoload "Reco" y agrega sus ajustes a
## Configuracion del proyecto, en la seccion "reco", para que el desarrollador
## los llene sin abrir ningun script.

const AUTOLOAD := "Reco"
const RUTA_AUTOLOAD := "res://addons/reco/reco.gd"

## Ajuste, valor por defecto, y como se edita.
const AJUSTES: Array[Dictionary] = [
	# Vacios usan el servidor de RECO (SERVIDOR_POR_DEFECTO en reco.gd). Solo se
	# llenan para probar contra otro servidor.
	{"nombre": "reco/servidor/url", "valor": "", "tipo": TYPE_STRING, "pista": PROPERTY_HINT_NONE, "texto": "Vacío: el servidor de RECO"},
	{"nombre": "reco/servidor/clave_publica", "valor": "", "tipo": TYPE_STRING, "pista": PROPERTY_HINT_NONE, "texto": "Vacío: la clave de RECO"},
	{"nombre": "reco/web/url", "valor": "https://reco-test.vercel.app", "tipo": TYPE_STRING, "pista": PROPERTY_HINT_NONE, "texto": ""},
	{"nombre": "reco/juego/id", "valor": "", "tipo": TYPE_STRING, "pista": PROPERTY_HINT_NONE, "texto": "Vacío: el nombre del proyecto"},
	{"nombre": "reco/juego/adaptacion", "valor": "", "tipo": TYPE_STRING, "pista": PROPERTY_HINT_FILE, "texto": "*.tres"},
	{"nombre": "reco/juego/permitir_demostracion", "valor": true, "tipo": TYPE_BOOL, "pista": PROPERTY_HINT_NONE, "texto": ""},
]


func _enable_plugin() -> void:
	add_autoload_singleton(AUTOLOAD, RUTA_AUTOLOAD)
	for ajuste in AJUSTES:
		var nombre: String = ajuste["nombre"]
		if not ProjectSettings.has_setting(nombre):
			ProjectSettings.set_setting(nombre, ajuste["valor"])
		ProjectSettings.set_initial_value(nombre, ajuste["valor"])
		ProjectSettings.add_property_info({
			"name": nombre,
			"type": ajuste["tipo"],
			"hint": ajuste["pista"],
			"hint_string": ajuste["texto"],
		})
	ProjectSettings.save()


func _disable_plugin() -> void:
	remove_autoload_singleton(AUTOLOAD)
