extends RecoServicio
class_name RecoSupabase

## RECO contra el Supabase de la web (reco-test.vercel.app).
##
## El juego nunca ve la cuenta de Google ni la sesion de la web: llama solo a
## funciones del servidor (addons/reco/sql/reco.sql) con la clave publica, la
## misma que ya usa la web en el navegador. Esas funciones deciden que se puede
## leer. Asi el juego no necesita guardar contrasenas ni tokens de Google.

## La direccion del proyecto de Supabase, por ejemplo https://xxxx.supabase.co
var url: String = ""
## La clave publica ("anon") del proyecto. Es publica a proposito: la web la
## entrega a cualquier navegador.
var clave_publica: String = ""
var espera_maxima: float = 12.0


func _init(url_servidor: String = "", clave: String = "") -> void:
	url = url_servidor.trim_suffix("/")
	clave_publica = clave


func tiene_servidor() -> bool:
	return url != "" and clave_publica != ""


func pedir_codigo(juego: String) -> Dictionary:
	return await _llamar("reco_pedir_codigo", {"p_juego": juego})


func consultar(codigo: String, secreto: String) -> Dictionary:
	return await _llamar("reco_consultar", {"p_codigo": codigo, "p_secreto": secreto})


func perfil(llave: String) -> Dictionary:
	return await _llamar("reco_perfil", {"p_llave": llave})


func desvincular(llave: String) -> Dictionary:
	return await _llamar("reco_desvincular", {"p_llave": llave})


func registrar_sesion(llave: String, resumen: Dictionary) -> Dictionary:
	return await _llamar("reco_registrar_sesion", {"p_llave": llave, "p_resumen": resumen})


## Una funcion del servidor, por la API de Supabase (/rest/v1/rpc/...). Cada
## llamada usa su propio HTTPRequest, asi dos consultas no se pisan.
func _llamar(funcion: String, datos: Dictionary) -> Dictionary:
	if not tiene_servidor():
		return {"estado": "error", "motivo": "falta configurar el servidor"}

	var pedido := HTTPRequest.new()
	pedido.timeout = espera_maxima
	# En la web el navegador ya descomprime la respuesta, y Godot intentaba
	# descomprimirla otra vez y fallaba (stream_peer_gzip). Son JSON cortos:
	# pedirlos sin comprimir no cuesta nada y anda igual en todas partes.
	pedido.accept_gzip = false
	add_child(pedido)
	var cabeceras: PackedStringArray = [
		"apikey: " + clave_publica,
		"Authorization: Bearer " + clave_publica,
		"Content-Type: application/json",
	]
	var error: Error = pedido.request(url + "/rest/v1/rpc/" + funcion, cabeceras,
		HTTPClient.METHOD_POST, JSON.stringify(datos))
	if error != OK:
		pedido.queue_free()
		return {"estado": "error", "motivo": "no se pudo enviar (%s)" % error_string(error)}

	var respuesta: Array = await pedido.request_completed
	pedido.queue_free()
	var resultado: int = respuesta[0]
	var codigo_http: int = respuesta[1]
	var cuerpo: String = (respuesta[3] as PackedByteArray).get_string_from_utf8()
	if resultado != HTTPRequest.RESULT_SUCCESS:
		return {"estado": "error", "motivo": "sin conexión"}
	if codigo_http >= 300:
		return {"estado": "error", "motivo": "el servidor respondió %d" % codigo_http, "detalle": cuerpo}

	var leido: Variant = JSON.parse_string(cuerpo)
	if leido is Dictionary:
		return leido
	return {"estado": "error", "motivo": "respuesta rara del servidor"}
