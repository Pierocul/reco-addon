@tool
extends Resource
class_name RecoAjuste

## Una cosa del juego que cambia segun el arquetipo: una propiedad de un nodo.
##
## Asi el desarrollador decide que se adapta sin escribir codigo de RECO: elige
## el nodo, la propiedad (una variable exportada de su juego) y que valor toma
## en cada familia. Lo que no se nombra aca, RECO no lo toca.
##
## Busqueda del valor: primero el arquetipo exacto (por_arquetipo), despues su
## familia (por_familia). Si ninguno lo nombra, la propiedad queda como estaba.

enum Operacion {
	## El valor reemplaza al del juego.
	REEMPLAZAR,
	## El valor del juego se multiplica por este numero (1.5 es 50% mas).
	MULTIPLICAR,
	## Este valor se suma al del juego.
	SUMAR,
}

## A quien se le cambia la propiedad. Tres formas:
##   "/root/Corrida"                   un autoload o un nodo fijo, por ruta.
##   "res://scripts/generador.gd"      todo nodo con ese script, al aparecer.
##   "grupo:enemigos"                  todo nodo de ese grupo, al aparecer.
@export var objetivo: String = ""
## El nombre de la variable exportada, tal como esta en el script.
@export var propiedad: StringName = &""
@export var operacion: Operacion = Operacion.REEMPLAZAR
## Familia (Dominadores, Narrativos, Sociales, Dinamicos) -> valor.
@export var por_familia: Dictionary = {}
## Codigo de arquetipo ("Z.C.I.M") -> valor. Gana sobre la familia.
@export var por_arquetipo: Dictionary = {}
## Para que esta este ajuste. Lo lee el que venga despues.
@export_multiline var motivo: String = ""


func valor_para(perfil: RecoPerfil) -> Variant:
	if perfil == null:
		return null
	if por_arquetipo.has(perfil.codigo):
		return por_arquetipo[perfil.codigo]
	return por_familia.get(perfil.familia())


## Lo que queda de combinar el valor del juego con el de RECO, sin cambiar el
## tipo: un entero sigue entero y un arreglo con tipo sigue con su tipo.
func combinar(base: Variant, valor: Variant) -> Variant:
	match operacion:
		Operacion.MULTIPLICAR:
			return _operar(base, valor, func(a: Variant, b: Variant) -> Variant: return a * b)
		Operacion.SUMAR:
			return _operar(base, valor, func(a: Variant, b: Variant) -> Variant: return a + b)
	if base is Array and (base as Array).is_typed() and valor is Array:
		var copia: Array = (base as Array).duplicate()
		copia.clear()
		copia.append_array(valor)
		return copia
	return valor


func _operar(base: Variant, valor: Variant, operar: Callable) -> Variant:
	if base is int:
		return roundi(float(operar.call(float(base), float(valor))))
	if base is Vector2i:
		var lado: Variant = Vector2(valor) if valor is Vector2i else valor
		return Vector2i((operar.call(Vector2(base), lado) as Vector2).round())
	return operar.call(base, valor)
