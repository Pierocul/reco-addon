extends Node

## RECO dentro de un juego. Es el autoload "Reco" que agrega el plugin.
##
## Hace cuatro cosas, y ninguna le exige al juego conocer a RECO:
##
##   1. Sabe quien juega: el perfil (arquetipo y ejes) que trae del test de la
##      web, o el que se elige en el modo demostracion. Lo guarda en el equipo.
##   2. Vincula la cuenta con un codigo, como un televisor: el juego pide un
##      codigo, abre reco-test.vercel.app/?vincular=CODIGO, la persona inicia
##      sesion alla (y hace el test si le falta) y el juego se entera solo.
##   3. Adapta: aplica los ajustes de la RecoAdaptacion del juego, que cambian
##      variables exportadas segun la familia o el arquetipo.
##   4. Observa: escucha las senales que el juego nombra en su RecoAdaptacion,
##      anota cada evento y al cerrar una sesion manda el resumen.
##
## Sin perfil, RECO no toca nada: el juego queda exactamente como lo hizo su
## desarrollador.

signal perfil_cambio(perfil: RecoPerfil)
## Como va el vinculo: &"pidiendo", &"esperando", &"sin_test", &"sin_conexion",
## &"listo", &"vencido", &"cancelado" o &"error".
signal vinculo_estado(estado: StringName, detalle: String)
signal codigo_listo(codigo: String, url: String)
signal ajuste_aplicado(nodo: Node, propiedad: StringName, valor: Variant)
signal evento_observado(evento: StringName, datos: Array)
signal sesion_terminada(resumen: Dictionary)

const PANEL := preload("res://addons/reco/ui/panel.gd")

const AJUSTE_URL := "reco/servidor/url"
const AJUSTE_CLAVE := "reco/servidor/clave_publica"
const AJUSTE_WEB := "reco/web/url"
const AJUSTE_JUEGO := "reco/juego/id"
const AJUSTE_ADAPTACION := "reco/juego/adaptacion"
const AJUSTE_DEMOSTRACION := "reco/juego/permitir_demostracion"

const WEB_POR_DEFECTO := "https://reco-test.vercel.app"
## El servidor de RECO. Viene puesto: los jugadores usan su misma cuenta en
## todos los juegos, y lo que se observa llega a RECO, no al desarrollador.
## La clave es la publica ("publishable"): la misma que la web entrega a
## cualquier navegador. Las tablas solo se tocan por funciones que devuelven
## lo justo (sql/reco.sql).
const SERVIDOR_POR_DEFECTO := "https://ixsnfnvcapaekpxreylg.supabase.co"
const CLAVE_POR_DEFECTO := "sb_publishable_kS_ZTcxNDIViuwVXBoSDgg_-4doXkNx"

## Donde queda el perfil en el equipo. Las pruebas lo cambian para no pisar el
## de verdad.
var ruta_guardado: String = "user://reco.cfg"
## Una linea por sesion terminada, en JSON: queda en el equipo aunque no haya
## internet, para analizar las pruebas de juego.
var ruta_sesiones: String = "user://reco_sesiones.jsonl"
## Cada cuanto se pregunta si ya pusieron el codigo, y cuanto vale un codigo.
var intervalo_consulta: float = 3.0
var duracion_codigo: float = 900.0
## Cuantos eventos sueltos se guardan por sesion; los conteos no tienen tope.
var maximo_eventos: int = 400
## Al pedir un codigo, abrir la web en el navegador.
var abrir_navegador: bool = true

var perfil: RecoPerfil = null
var adaptacion: RecoAdaptacion = null
var servicio: RecoServicio = null
var id_juego: String = ""
var url_web: String = WEB_POR_DEFECTO
var permitir_demostracion: bool = true

## La llave del equipo vinculado. Con ella se refresca el perfil y se mandan
## las sesiones; nunca es la sesion de Google.
var llave: String = ""
var vinculando: bool = false
var codigo: String = ""
var _secreto: String = ""

## Los valores originales de lo que RECO cambio en nodos fijos (autoloads),
## para devolverlos si cambia el perfil o se desconecta.
var _originales: Dictionary = {}
var sesion: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	id_juego = String(ProjectSettings.get_setting(AJUSTE_JUEGO, ""))
	if id_juego.is_empty():
		id_juego = String(ProjectSettings.get_setting("application/config/name", "juego"))
	url_web = String(ProjectSettings.get_setting(AJUSTE_WEB, WEB_POR_DEFECTO)).trim_suffix("/")
	permitir_demostracion = bool(ProjectSettings.get_setting(AJUSTE_DEMOSTRACION, true))
	var url_servidor: String = String(ProjectSettings.get_setting(AJUSTE_URL, ""))
	var clave: String = String(ProjectSettings.get_setting(AJUSTE_CLAVE, ""))
	if url_servidor.is_empty() or clave.is_empty():
		url_servidor = SERVIDOR_POR_DEFECTO
		clave = CLAVE_POR_DEFECTO
	usar_servicio(RecoSupabase.new(url_servidor, clave))
	var ruta_adaptacion: String = String(ProjectSettings.get_setting(AJUSTE_ADAPTACION, ""))
	if ruta_adaptacion != "" and ResourceLoader.exists(ruta_adaptacion):
		adaptacion = load(ruta_adaptacion) as RecoAdaptacion

	get_tree().node_added.connect(_al_aparecer)
	_empezar_sesion()
	_observar_fijos()
	cargar()
	if llave != "":
		refrescar_perfil()


func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_CLOSE_REQUEST:
		terminar_sesion()


# --- Perfil --------------------------------------------------------------------

func conectado() -> bool:
	return perfil != null


func usar_servicio(nuevo: RecoServicio) -> void:
	if servicio != null:
		servicio.queue_free()
	servicio = nuevo
	servicio.name = "Servicio"
	add_child(servicio)


func tiene_servidor() -> bool:
	return servicio != null and servicio.tiene_servidor()


## El modo demostracion: un perfil elegido a mano, sin cuenta ni test. Sirve
## para mostrar dos arquetipos lado a lado frente a la comision.
func simular(codigo_arquetipo: String) -> void:
	if not RecoArquetipos.existe(codigo_arquetipo):
		push_warning("RECO: arquetipo desconocido %s" % codigo_arquetipo)
		return
	cancelar_vinculo()
	llave = ""
	_poner_perfil(RecoPerfil.desde_diccionario({
		"codigo": codigo_arquetipo,
		"ejes": RecoArquetipos.ejes_desde_codigo(codigo_arquetipo),
		"simulado": true,
	}))


func desconectar() -> void:
	cancelar_vinculo()
	if llave != "":
		servicio.desvincular(llave)
	llave = ""
	_poner_perfil(null)


## Pregunta de nuevo por el perfil, por si la persona repitio el test.
func refrescar_perfil() -> void:
	if llave == "":
		return
	var respuesta: Dictionary = await servicio.perfil(llave)
	match String(respuesta.get("estado", "")):
		"listo":
			_poner_perfil(_perfil_de(respuesta))
		"sin_vinculo":
			# La llave se borro en el servidor: el equipo queda desconectado.
			llave = ""
			_poner_perfil(null)


func _poner_perfil(nuevo: RecoPerfil) -> void:
	perfil = nuevo
	guardar()
	_aplicar_a_fijos()
	sesion["arquetipo"] = perfil.codigo if perfil != null else ""
	perfil_cambio.emit(perfil)


func _perfil_de(respuesta: Dictionary) -> RecoPerfil:
	return RecoPerfil.desde_diccionario(respuesta.get("perfil", {}) as Dictionary)


func guardar() -> void:
	var archivo := ConfigFile.new()
	archivo.set_value("cuenta", "llave", llave)
	archivo.set_value("cuenta", "perfil", perfil.a_diccionario() if perfil != null else {})
	archivo.save(ruta_guardado)


func cargar() -> void:
	var archivo := ConfigFile.new()
	if archivo.load(ruta_guardado) != OK:
		return
	llave = String(archivo.get_value("cuenta", "llave", ""))
	var datos: Dictionary = archivo.get_value("cuenta", "perfil", {})
	if not datos.is_empty() and RecoArquetipos.existe(String(datos.get("codigo", ""))):
		perfil = RecoPerfil.desde_diccionario(datos)
		sesion["arquetipo"] = perfil.codigo
		_aplicar_a_fijos()
		perfil_cambio.emit(perfil)


# --- Vinculo ----------------------------------------------------------------------

func url_para(codigo_vinculo: String) -> String:
	return "%s/?vincular=%s" % [url_web, codigo_vinculo]


## Empieza a vincular: pide un codigo, abre la web y espera a que alla alguien
## inicie sesion con ese codigo. Si a la cuenta le falta el test, la web lo
## lleva al test y aca se sigue esperando.
func conectar() -> void:
	if vinculando:
		return
	vinculando = true
	codigo = ""
	_avisar(&"pidiendo")
	var pedido: Dictionary = await servicio.pedir_codigo(id_juego)
	if not vinculando:
		return
	if String(pedido.get("estado", "")) != "listo":
		vinculando = false
		_avisar(&"error", String(pedido.get("motivo", "")))
		return

	codigo = String(pedido["codigo"])
	_secreto = String(pedido["secreto"])
	codigo_listo.emit(codigo, url_para(codigo))
	if abrir_navegador:
		abrir_web()
	_avisar(&"esperando")
	_esperar_vinculo(codigo)


func abrir_web() -> void:
	OS.shell_open(url_para(codigo) if codigo != "" else url_web)


func cancelar_vinculo() -> void:
	if not vinculando:
		return
	vinculando = false
	codigo = ""
	_avisar(&"cancelado")


func _esperar_vinculo(este_codigo: String) -> void:
	var vence: int = Time.get_ticks_msec() + roundi(duracion_codigo * 1000.0)
	while vinculando and codigo == este_codigo:
		await get_tree().create_timer(intervalo_consulta, true, false, true).timeout
		if not vinculando or codigo != este_codigo:
			return
		var respuesta: Dictionary = await servicio.consultar(este_codigo, _secreto)
		if not vinculando or codigo != este_codigo:
			return
		var estado: String = String(respuesta.get("estado", "error"))
		match estado:
			"listo":
				vinculando = false
				llave = String(respuesta.get("llave", ""))
				_poner_perfil(_perfil_de(respuesta))
				_avisar(&"listo")
				return
			"vencido":
				vinculando = false
				_avisar(&"vencido")
				return
			"esperando", "sin_test":
				_avisar(StringName(estado))
			_:
				# Sin internet un rato no corta el vinculo: se sigue intentando.
				_avisar(&"sin_conexion", String(respuesta.get("motivo", "")))
		if Time.get_ticks_msec() > vence:
			vinculando = false
			_avisar(&"vencido")


func _avisar(estado: StringName, detalle: String = "") -> void:
	vinculo_estado.emit(estado, detalle)


# --- Adaptar ------------------------------------------------------------------------

## Los ajustes a nodos fijos (por ruta) se aplican al tiro, sobre el valor
## original: cambiar de perfil no acumula cambios.
func _aplicar_a_fijos() -> void:
	if adaptacion == null:
		return
	for ajuste in adaptacion.ajustes:
		if not ajuste.objetivo.begins_with("/"):
			continue
		var nodo: Node = get_node_or_null(NodePath(ajuste.objetivo))
		if nodo == null:
			continue
		var clave: String = ajuste.objetivo + ":" + String(ajuste.propiedad)
		if not _originales.has(clave):
			_originales[clave] = _copia(nodo.get(ajuste.propiedad))
		var original: Variant = _copia(_originales[clave])
		var valor: Variant = ajuste.valor_para(perfil)
		var final: Variant = original if valor == null else ajuste.combinar(original, valor)
		nodo.set(ajuste.propiedad, final)
		if valor != null:
			ajuste_aplicado.emit(nodo, ajuste.propiedad, final)


## Los nodos que aparecen despues (un generador al cargar una escena) se
## ajustan al entrar al arbol, antes de su _ready: cuando el generador arma el
## departamento, ya tiene los valores del arquetipo.
func _al_aparecer(nodo: Node) -> void:
	if adaptacion == null:
		return
	if perfil != null:
		for ajuste in adaptacion.ajustes:
			if _coincide(nodo, ajuste.objetivo):
				var valor: Variant = ajuste.valor_para(perfil)
				if valor != null:
					var final: Variant = ajuste.combinar(nodo.get(ajuste.propiedad), valor)
					nodo.set(ajuste.propiedad, final)
					ajuste_aplicado.emit(nodo, ajuste.propiedad, final)
	for observacion in adaptacion.observaciones:
		if _coincide(nodo, observacion.objetivo):
			_escuchar(nodo, observacion)


## "res://algo.gd" coincide con ese script o con uno que herede de el, y
## "grupo:x" con los grupos que el nodo trae de su escena.
func _coincide(nodo: Node, objetivo: String) -> bool:
	if objetivo.begins_with("grupo:"):
		return nodo.is_in_group(objetivo.trim_prefix("grupo:"))
	if objetivo.begins_with("res://"):
		var script: Script = nodo.get_script() as Script
		while script != null:
			if script.resource_path == objetivo:
				return true
			script = script.get_base_script()
	return false


func _copia(valor: Variant) -> Variant:
	if valor is Array:
		return (valor as Array).duplicate()
	if valor is Dictionary:
		return (valor as Dictionary).duplicate()
	return valor


# --- Observar -------------------------------------------------------------------

func _observar_fijos() -> void:
	if adaptacion == null:
		return
	for observacion in adaptacion.observaciones:
		if observacion.objetivo.begins_with("/"):
			var nodo: Node = get_node_or_null(NodePath(observacion.objetivo))
			if nodo != null:
				_escuchar(nodo, observacion)


func _escuchar(nodo: Node, observacion: RecoObservacion) -> void:
	if not nodo.has_signal(observacion.senal):
		push_warning("RECO: %s no tiene la señal %s" % [nodo.name, observacion.senal])
		return
	var anotar: Callable = _anotar.bind(observacion)
	if not nodo.is_connected(observacion.senal, anotar):
		nodo.connect(observacion.senal, anotar)


## Recibe cualquier senal, con los argumentos que traiga: la observacion llega
## al final, pegada con bind.
func _anotar(...argumentos: Array) -> void:
	var observacion: RecoObservacion = argumentos.pop_back()
	var evento: StringName = observacion.nombre_evento()
	var datos: Array = []
	for argumento in argumentos:
		datos.append(_para_json(argumento))

	var conteos: Dictionary = sesion["conteos"]
	conteos[String(evento)] = int(conteos.get(String(evento), 0)) + 1
	var eventos: Array = sesion["eventos"]
	if eventos.size() < maximo_eventos:
		eventos.append({"t": _segundos_de_sesion(), "evento": String(evento), "datos": datos})
	evento_observado.emit(evento, datos)
	if observacion.cierra_sesion:
		terminar_sesion()


## Cierra la sesion de juego: arma el resumen, lo anota en el equipo y, si hay
## cuenta vinculada, lo manda. Despues empieza otra.
func terminar_sesion() -> Dictionary:
	var resumen: Dictionary = sesion.duplicate(true)
	resumen["duracion"] = _segundos_de_sesion()
	resumen["simulado"] = perfil != null and perfil.simulado
	_empezar_sesion()
	if (resumen["conteos"] as Dictionary).is_empty():
		return resumen

	var archivo := FileAccess.open(ruta_sesiones, FileAccess.READ_WRITE if FileAccess.file_exists(ruta_sesiones) else FileAccess.WRITE)
	if archivo != null:
		archivo.seek_end()
		archivo.store_line(JSON.stringify(resumen))
		archivo.close()
	if llave != "":
		servicio.registrar_sesion(llave, resumen)
	sesion_terminada.emit(resumen)
	return resumen


func _empezar_sesion() -> void:
	sesion = {
		"juego": id_juego,
		"arquetipo": perfil.codigo if perfil != null else "",
		"inicio": Time.get_datetime_string_from_system(true),
		"inicio_ms": Time.get_ticks_msec(),
		"conteos": {},
		"eventos": [],
	}


func _segundos_de_sesion() -> float:
	return snappedf((Time.get_ticks_msec() - int(sesion.get("inicio_ms", 0))) / 1000.0, 0.01)


## Los argumentos de una senal, en algo que se pueda guardar como JSON.
func _para_json(valor: Variant) -> Variant:
	match typeof(valor):
		TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_FLOAT, TYPE_STRING:
			return valor
		TYPE_STRING_NAME:
			return String(valor)
		TYPE_ARRAY:
			var lista: Array = []
			for elemento in valor:
				lista.append(_para_json(elemento))
			return lista
		TYPE_DICTIONARY:
			var diccionario: Dictionary = {}
			for clave in valor:
				diccionario[String(clave)] = _para_json(valor[clave])
			return diccionario
		TYPE_OBJECT:
			return String((valor as Object).get("name")) if valor is Node else str(valor)
	return str(valor)


# --- Panel -------------------------------------------------------------------------

## El panel "Juega con RECO", listo para poner encima del menu del juego.
## Emite "jugar" cuando la persona quiere empezar y "cerrado" al volver.
func abrir_panel(padre: Node) -> Control:
	var panel: Control = PANEL.new()
	panel.set("reco", self)
	padre.add_child(panel)
	return panel
