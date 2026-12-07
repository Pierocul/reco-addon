extends Node
class_name RecoServicio

## Con quien habla RECO para vincular una cuenta y traer el perfil. Esta es la
## forma comun; las de verdad son RecoSupabase (el servidor de la web) y
## RecoSimulado (sin red, para pruebas y demostraciones).
##
## Separarlo asi permite cambiar de servidor sin tocar ni el addon ni el juego.
##
## Todas las respuestas son diccionarios con "estado":
##   pedir_codigo     "listo" con codigo y secreto, o "error".
##   consultar        "esperando" (nadie ha puesto el codigo), "sin_test" (la
##                    cuenta esta, pero no ha hecho el test), "listo" (con llave,
##                    nombre y perfil), "vencido" o "error".
##   perfil           "listo" con nombre y perfil, "sin_vinculo" o "error".


func pedir_codigo(_juego: String) -> Dictionary:
	return {"estado": "error", "motivo": "sin servicio"}


func consultar(_codigo: String, _secreto: String) -> Dictionary:
	return {"estado": "error", "motivo": "sin servicio"}


func perfil(_llave: String) -> Dictionary:
	return {"estado": "error", "motivo": "sin servicio"}


func desvincular(_llave: String) -> Dictionary:
	return {"estado": "listo"}


func registrar_sesion(_llave: String, _resumen: Dictionary) -> Dictionary:
	return {"estado": "listo"}


## Si este servicio puede vincular cuentas de verdad.
func tiene_servidor() -> bool:
	return false
