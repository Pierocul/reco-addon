extends Control

## El panel "Juega con RECO". Va encima del menu de cualquier juego y tiene
## cuatro pantallas:
##
##   inicio       sin perfil: conectar la cuenta o elegir un arquetipo de
##                demostracion.
##   vinculo      el codigo, la pagina donde ponerlo y como va.
##   perfil       el arquetipo, sus cuatro ejes y que cambia en este juego.
##   selector     los 16 arquetipos por familia, para la demostracion.
##
## Usa la identidad de RECO (blanco, azul y el color de cada familia) y no la
## del juego: es el addon el que habla. La letra es la del proyecto.
##
## No nombra al autoload: se lo pasan en "reco", asi se puede probar solo.

signal jugar()
signal cerrado()

const AZUL := Color("#0000ff")
const NEGRO := Color("#0a0a0a")
const GRIS := Color("#f5f5f7")
const GRIS_TEXTO := Color("#5c5c66")
const BLANCO := Color.WHITE
const VELO := Color(0.04, 0.04, 0.06, 0.62)
const ANCHO_TARJETA: float = 860.0

const TEXTO_ESTADO: Dictionary = {
	&"pidiendo": "Pidiendo un código…",
	&"esperando": "Esperando que inicies sesión con este código.",
	&"sin_test": "Tu cuenta ya está. Falta tu test: termínalo en la página y vuelve.",
	&"sin_conexion": "Sin conexión. Sigo intentando…",
	&"vencido": "El código venció. Pide otro.",
	&"error": "No se pudo conectar.",
	&"listo": "¡Listo!",
}

## El autoload Reco (o lo que lo reemplace en una prueba).
var reco: Node = null
var pantalla: StringName = &""
var cuerpo: VBoxContainer
var estado_vinculo: Label = null
var _fuentes: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	process_mode = Node.PROCESS_MODE_ALWAYS

	var velo := ColorRect.new()
	velo.color = VELO
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var tarjeta := PanelContainer.new()
	tarjeta.custom_minimum_size.x = ANCHO_TARJETA
	tarjeta.add_theme_stylebox_override("panel", _caja(BLANCO, 36, 56, 48))
	centro.add_child(tarjeta)
	var columna := _columna(26)
	tarjeta.add_child(columna)
	columna.add_child(_cabecera())
	cuerpo = _columna(22)
	columna.add_child(cuerpo)

	reco.perfil_cambio.connect(_al_cambiar_perfil)
	reco.vinculo_estado.connect(_al_cambiar_vinculo)
	reco.codigo_listo.connect(func(_codigo: String, _url: String) -> void:
		if pantalla == &"vinculo":
			_mostrar(&"vinculo"))
	if reco.vinculando:
		_mostrar(&"vinculo")
	else:
		_mostrar(&"perfil" if reco.conectado() else &"inicio")


func _unhandled_input(evento: InputEvent) -> void:
	# Mientras el panel esta abierto, el menu de atras no recibe teclas.
	if evento.is_action_pressed("ui_cancel"):
		_atras()
	if evento.is_action_type():
		get_viewport().set_input_as_handled()


func _atras() -> void:
	match pantalla:
		&"vinculo":
			reco.cancelar_vinculo()
			_mostrar(&"inicio")
		&"selector":
			_mostrar(&"perfil" if reco.conectado() else &"inicio")
		_:
			cerrar()


func cerrar() -> void:
	cerrado.emit()
	queue_free()


# --- Pantallas ---------------------------------------------------------------

func _mostrar(nueva: StringName) -> void:
	pantalla = nueva
	estado_vinculo = null
	for hijo in cuerpo.get_children():
		cuerpo.remove_child(hijo)
		hijo.queue_free()
	match nueva:
		&"inicio":
			_pantalla_inicio()
		&"vinculo":
			_pantalla_vinculo()
		&"perfil":
			_pantalla_perfil()
		&"selector":
			_pantalla_selector()
	_enfocar_primer_boton.call_deferred()


func _pantalla_inicio() -> void:
	cuerpo.add_child(_texto("Juega con RECO", 54, NEGRO, 900))
	cuerpo.add_child(_texto("RECO adapta este juego a tu forma de jugar. Conecta tu cuenta: si todavía no tienes arquetipo, haces el test ahí mismo.", 24, GRIS_TEXTO, 450, true))
	if reco.tiene_servidor():
		cuerpo.add_child(_boton("Conectar mi cuenta", true, func() -> void:
			_mostrar(&"vinculo")
			reco.conectar()))
	else:
		cuerpo.add_child(_texto("Este juego todavía no tiene un servidor de RECO configurado.", 19, GRIS_TEXTO, 450, true))
	if reco.permitir_demostracion:
		cuerpo.add_child(_boton("Elegir un arquetipo (demostración)", not reco.tiene_servidor(),
			func() -> void: _mostrar(&"selector")))
	cuerpo.add_child(_boton("Volver", false, cerrar, true))


func _pantalla_vinculo() -> void:
	cuerpo.add_child(_texto("Conecta tu cuenta", 54, NEGRO, 900))
	cuerpo.add_child(_texto("Te abrimos RECO en el navegador: inicia sesión y, si te falta, haz el test. Si no se abrió, entra a esta dirección y escribe el código.", 22, GRIS_TEXTO, 450, true))
	var pagina: String = String(reco.url_web).trim_prefix("https://").trim_prefix("http://")
	cuerpo.add_child(_texto(pagina + "/#vincular", 26, AZUL, 800))

	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", _caja(GRIS, 24, 28, 22))
	var codigo: Label = _texto(_espaciado(String(reco.codigo)) if reco.codigo != "" else "· · · · · ·", 76, NEGRO, 900)
	codigo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(codigo)
	cuerpo.add_child(caja)

	estado_vinculo = _texto(TEXTO_ESTADO[&"pidiendo"] if reco.codigo == "" else TEXTO_ESTADO[&"esperando"], 21, GRIS_TEXTO, 600, true)
	cuerpo.add_child(estado_vinculo)
	var fila := _fila(16)
	fila.add_child(_boton("Abrir la página", true, func() -> void: reco.abrir_web()))
	fila.add_child(_boton("Cancelar", false, _atras))
	cuerpo.add_child(fila)


func _pantalla_perfil() -> void:
	var perfil: RecoPerfil = reco.perfil
	var color: Color = perfil.color()
	var saludo: String = "Tu arquetipo"
	if perfil.simulado:
		saludo += " · demostración"
	cuerpo.add_child(_texto(saludo.to_upper(), 17, GRIS_TEXTO, 700))

	var cabeza := _fila(20)
	var nombre: Label = _texto(perfil.nombre(), 58, color, 900)
	nombre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabeza.add_child(nombre)
	cabeza.add_child(_pastilla(perfil.familia(), color))
	cuerpo.add_child(cabeza)
	cuerpo.add_child(_texto(perfil.codigo, 22, NEGRO, 700))

	for eje in RecoArquetipos.EJES:
		cuerpo.add_child(_barra_eje(eje, perfil.eje(String(eje["clave"])), color))

	var experiencia: String = reco.adaptacion.experiencia_para(perfil) if reco.adaptacion != null else ""
	if experiencia != "":
		var nota := PanelContainer.new()
		nota.add_theme_stylebox_override("panel", _caja(GRIS, 22, 26, 20))
		var dentro := _columna(6)
		dentro.add_child(_texto("EN ESTA PARTIDA", 15, GRIS_TEXTO, 700))
		dentro.add_child(_texto(experiencia, 22, NEGRO, 500, true))
		nota.add_child(dentro)
		cuerpo.add_child(nota)

	var fila := _fila(16)
	fila.add_child(_boton("Jugar", true, func() -> void:
		jugar.emit()
		queue_free()))
	if perfil.simulado:
		fila.add_child(_boton("Elegir otro", false, func() -> void: _mostrar(&"selector")))
	fila.add_child(_boton("Desconectar", false, func() -> void: reco.desconectar()))
	cuerpo.add_child(fila)
	cuerpo.add_child(_boton("Volver", false, cerrar, true))


func _pantalla_selector() -> void:
	cuerpo.add_child(_texto("Elige un arquetipo", 54, NEGRO, 900))
	cuerpo.add_child(_texto("Modo demostración: sin cuenta ni test. El juego se adapta igual.", 22, GRIS_TEXTO, 450, true))
	var columnas := _fila(14)
	for familia in RecoArquetipos.FAMILIAS:
		var columna := _columna(10)
		columna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columna.add_child(_texto(familia.to_upper(), 16, RecoArquetipos.color_de(familia), 800))
		for codigo in RecoArquetipos.de_familia(familia):
			var boton: Button = _boton(RecoArquetipos.nombre_de(codigo), false,
				func() -> void: reco.simular(codigo))
			boton.add_theme_font_size_override("font_size", 18)
			boton.set_meta("codigo", codigo)
			boton.tooltip_text = codigo
			columna.add_child(boton)
		columnas.add_child(columna)
	cuerpo.add_child(columnas)
	cuerpo.add_child(_boton("Volver", false, _atras, true))


# --- Lo que llega de RECO ------------------------------------------------------

func _al_cambiar_perfil(_perfil: RecoPerfil) -> void:
	_mostrar(&"perfil" if reco.conectado() else &"inicio")


func _al_cambiar_vinculo(estado: StringName, detalle: String) -> void:
	if estado == &"cancelado" or pantalla != &"vinculo" or estado_vinculo == null:
		return
	var texto: String = String(TEXTO_ESTADO.get(estado, ""))
	if estado == &"error" and detalle != "":
		texto += " " + detalle
	estado_vinculo.text = texto
	estado_vinculo.add_theme_color_override("font_color", AZUL if estado == &"sin_test" else GRIS_TEXTO)


# --- Piezas ----------------------------------------------------------------------

func _barra_eje(eje: Dictionary, valor: float, color: Color) -> Control:
	var caja := _columna(6)
	var nombres := _fila(0)
	var baja: Label = _texto(String(eje["nombre_baja"]), 17, GRIS_TEXTO, 600)
	baja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nombres.add_child(baja)
	nombres.add_child(_texto(String(eje["nombre_alta"]), 17, GRIS_TEXTO, 600))
	caja.add_child(nombres)

	var barra := ProgressBar.new()
	barra.show_percentage = false
	barra.custom_minimum_size.y = 12
	barra.max_value = 100.0
	barra.value = valor
	barra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	barra.add_theme_stylebox_override("background", _caja(GRIS, 6))
	barra.add_theme_stylebox_override("fill", _caja(color, 6))
	caja.add_child(barra)
	return caja


func _pastilla(texto: String, color: Color) -> Control:
	var pastilla := PanelContainer.new()
	pastilla.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pastilla.add_theme_stylebox_override("panel", _caja(color, 999, 20, 8))
	pastilla.add_child(_texto(texto.to_upper(), 16, BLANCO, 800))
	return pastilla


func _texto(contenido: String, tamano: int, color: Color, peso: int, envolver: bool = false) -> Label:
	var etiqueta := Label.new()
	etiqueta.text = contenido
	etiqueta.add_theme_font_size_override("font_size", tamano)
	etiqueta.add_theme_color_override("font_color", color)
	etiqueta.add_theme_font_override("font", _fuente(peso))
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if envolver:
		etiqueta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return etiqueta


func _boton(contenido: String, principal: bool, accion: Callable, plano: bool = false) -> Button:
	var boton := Button.new()
	boton.text = contenido
	boton.add_theme_font_size_override("font_size", 22)
	boton.add_theme_font_override("font", _fuente(800))
	boton.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var fondo: Color = AZUL if principal else (BLANCO if plano else GRIS)
	var letra: Color = BLANCO if principal else (GRIS_TEXTO if plano else NEGRO)
	var encima: Color = NEGRO if principal else Color("#e6e6ee")
	for clave in ["font_color", "font_focus_color"]:
		boton.add_theme_color_override(clave, letra)
	for clave in ["font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		boton.add_theme_color_override(clave, BLANCO if principal else NEGRO)
	boton.add_theme_stylebox_override("normal", _caja(fondo, 18, 24, 16))
	boton.add_theme_stylebox_override("hover", _caja(encima, 18, 24, 16))
	boton.add_theme_stylebox_override("pressed", _caja(encima, 18, 24, 16))
	var foco: StyleBoxFlat = _caja(fondo, 18, 24, 16)
	foco.border_color = AZUL if not principal else NEGRO
	foco.set_border_width_all(3)
	boton.add_theme_stylebox_override("focus", foco)
	boton.pressed.connect(accion)
	return boton


func _caja(color: Color, radio: int, margen_x: int = 0, margen_y: int = -1) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = color
	estilo.set_corner_radius_all(radio)
	estilo.content_margin_left = margen_x
	estilo.content_margin_right = margen_x
	estilo.content_margin_top = margen_x if margen_y < 0 else margen_y
	estilo.content_margin_bottom = margen_x if margen_y < 0 else margen_y
	return estilo


func _columna(separacion: int) -> VBoxContainer:
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", separacion)
	return caja


func _fila(separacion: int) -> HBoxContainer:
	var caja := HBoxContainer.new()
	caja.add_theme_constant_override("separation", separacion)
	return caja


func _cabecera() -> Control:
	var fila := _fila(12)
	var marca: Label = _texto("RECO", 30, AZUL, 900)
	marca.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(marca)
	fila.add_child(_texto("Perfilamiento ludométrico", 16, GRIS_TEXTO, 600))
	return fila


## La letra del proyecto en el peso pedido, si es variable. Si no, la misma.
func _fuente(peso: int) -> Font:
	if _fuentes.has(peso):
		return _fuentes[peso]
	var variacion := FontVariation.new()
	variacion.base_font = ThemeDB.fallback_font if get_theme_default_font() == null else get_theme_default_font()
	var eje_peso: int = TextServerManager.get_primary_interface().name_to_tag("wght")
	variacion.variation_opentype = {eje_peso: peso}
	_fuentes[peso] = variacion
	return variacion


func _espaciado(texto: String) -> String:
	var letras: PackedStringArray = []
	for i in texto.length():
		letras.append(texto[i])
	return " ".join(letras)


func _enfocar_primer_boton() -> void:
	if not is_inside_tree():
		return
	var botones: Array[Node] = cuerpo.find_children("*", "Button", true, false)
	if not botones.is_empty():
		(botones[0] as Button).grab_focus()
