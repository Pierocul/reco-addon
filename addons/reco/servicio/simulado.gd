extends RecoServicio
class_name RecoSimulado

## RECO sin red. Hace como el servidor, con respuestas armadas: sirve para las
## pruebas y para mostrar el vinculo sin internet. El modo demostracion del
## panel no lo necesita: arma el perfil directo.

## Cuantas consultas responde "esperando" antes de que alguien ponga el codigo.
var consultas_hasta_vincular: int = 2
## Y cuantas mas responde "sin_test", como si la persona estuviera haciendo el
## test en la web.
var consultas_haciendo_test: int = 1
## El perfil que entrega al final, con los nombres de la web.
var perfil_de_la_cuenta: Dictionary = {
	"codigo": "Z.O.I.N",
	"ejes": {"social": 30, "caos": 35, "intenso": 70, "narrativo": 80},
	"satelites": ["Z.O.K.N"],
}

var consultas: int = 0
var sesiones_recibidas: Array[Dictionary] = []
var llaves_validas: Array[String] = []


func tiene_servidor() -> bool:
	return true


func pedir_codigo(_juego: String) -> Dictionary:
	consultas = 0
	return {"estado": "listo", "codigo": "PRB234", "secreto": "secreto-de-prueba"}


func consultar(codigo: String, secreto: String) -> Dictionary:
	if codigo != "PRB234" or secreto != "secreto-de-prueba":
		return {"estado": "vencido"}
	consultas += 1
	if consultas <= consultas_hasta_vincular:
		return {"estado": "esperando"}
	if consultas <= consultas_hasta_vincular + consultas_haciendo_test:
		return {"estado": "sin_test"}
	var llave: String = "llave-%d" % llaves_validas.size()
	llaves_validas.append(llave)
	return {"estado": "listo", "llave": llave, "perfil": perfil_de_la_cuenta}


func perfil(llave: String) -> Dictionary:
	if not llaves_validas.has(llave):
		return {"estado": "sin_vinculo"}
	return {"estado": "listo", "perfil": perfil_de_la_cuenta}


func desvincular(llave: String) -> Dictionary:
	llaves_validas.erase(llave)
	return {"estado": "listo"}


func registrar_sesion(llave: String, resumen: Dictionary) -> Dictionary:
	if not llaves_validas.has(llave):
		return {"estado": "sin_vinculo"}
	sesiones_recibidas.append(resumen)
	return {"estado": "listo"}
