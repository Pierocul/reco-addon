# RECO para Godot

Addon de **RECO**, el sistema de perfilamiento ludométrico de Piero Pedemonte
(Taller de Título 2026, UDD). Hace tres cosas en cualquier juego de Godot 4.5 o
más nuevo:

1. **Conecta la cuenta de RECO** de quien juega, con su arquetipo del test de
   [reco-test.vercel.app](https://reco-test.vercel.app). Si todavía no hizo el
   test, la web lo lleva al test.
2. **Adapta el juego** según el arquetipo. El desarrollador decide qué cambia;
   RECO solo mueve las variables que él nombra.
3. **Observa cómo se juega**: anota las señales que el desarrollador nombra y
   manda un resumen por sesión, para cruzar el test con el juego real.

Sin perfil, RECO no toca nada: el juego queda exactamente como lo hizo su
desarrollador.

## Instalar

1. Copia la carpeta `addons/reco` a tu proyecto.
2. Proyecto > Configuración del proyecto > Plugins: activa **RECO**. Eso agrega
   el autoload `Reco` y la sección `reco` en la configuración.
3. En la sección `reco` de la configuración del proyecto:
   - `juego/adaptacion`: tu recurso `RecoAdaptacion` (abajo). Es lo único
     obligatorio.
   - `juego/id`: un nombre corto para tu juego. Vacío, usa el nombre del
     proyecto.
   - `servidor/url` y `servidor/clave_publica`: déjalos vacíos. El addon ya
     viene conectado al servidor de RECO, donde están las cuentas y los tests
     de los jugadores.

## Cómo se conecta una cuenta

Como un televisor: el juego no pide contraseña.

1. Quien juega aprieta "Conectar mi cuenta" en el panel de RECO.
2. El juego pide un código de seis letras y abre
   `reco-test.vercel.app/?vincular=CÓDIGO` en el navegador (o se escribe a mano
   en `reco-test.vercel.app/#vincular`).
3. En la web inicia sesión con Google. Si no tiene test, lo hace.
4. El juego pregunta cada 3 segundos; cuando la cuenta tiene test, recibe una
   **llave del equipo** y el perfil. Nunca ve la sesión de Google.

Funciona igual en web, Android y PC. El servidor necesita las funciones de
`sql/reco.sql`, que se corren una vez en Supabase.

## Privacidad: tú no sabes quién juega

RECO le entrega a tu juego **el arquetipo, la familia, los cuatro ejes y los
satélites**. Nunca el nombre, el correo, la cuenta ni las respuestas del test.
Tú decides cómo se adapta tu juego a cada arquetipo, sin saber quién es cada
jugador.

Lo que observa el addon (las señales que nombras) va directo a RECO, no a ti.
Antes de conectar, la web le explica a la persona qué recibe el juego y qué
anota RECO, y le pide permiso. Desde su cuenta, en "Juegos conectados", puede
desconectar sus juegos y borrar lo anotado cuando quiera.

## Decidir qué cambia: `RecoAdaptacion`

Crea un recurso nuevo de tipo `RecoAdaptacion` y edítalo en el inspector.

**Ajustes** (`RecoAjuste`): cada uno cambia una variable exportada de tu juego.

| Campo | Qué es |
|---|---|
| `objetivo` | A quién: `/root/MiAutoload` (por ruta), `res://scripts/generador.gd` (todo nodo con ese script, al aparecer) o `grupo:enemigos` |
| `propiedad` | El nombre de la variable exportada |
| `operacion` | Reemplazar, multiplicar o sumar |
| `por_familia` | Dominadores, Narrativos, Sociales, Dinámicos: el valor de cada una |
| `por_arquetipo` | Un código (`Z.C.I.M`) y su valor; gana sobre la familia |
| `motivo` | Para qué está, para quien venga después |

Los nodos que aparecen después (un generador al cargar una escena) se ajustan
al entrar al árbol, **antes de su `_ready`**. Los nodos fijos se ajustan al
cambiar de perfil, siempre desde su valor original: cambiar de perfil no
acumula.

**Observaciones** (`RecoObservacion`): una señal que RECO escucha. Con
`cierra_sesion` marcado, esa señal (por ejemplo, el fin de una partida) cierra
la sesión y manda el resumen.

**`experiencia_por_familia`**: lo que el panel le cuenta a la persona sobre su
partida.

## Usarlo desde el juego

```gdscript
# Un botón "Juega con RECO" en tu menú:
var panel: Control = Reco.abrir_panel(self)
panel.jugar.connect(_empezar_partida)
```

Si tu juego tiene que funcionar también sin el addon, búscalo por ruta:
`get_node_or_null("/root/Reco")`.

Señales del autoload: `perfil_cambio`, `vinculo_estado`, `codigo_listo`,
`ajuste_aplicado`, `evento_observado` y `sesion_terminada`.

## Archivos

| Archivo | Qué es |
|---|---|
| `reco.gd` | El autoload: perfil, vínculo, ajustes, observaciones |
| `arquetipos.gd` | Los 16 arquetipos y sus familias, como en la web |
| `recursos/` | `RecoPerfil`, `RecoAjuste`, `RecoObservacion`, `RecoAdaptacion` |
| `servicio/` | Con quién habla: `RecoSupabase` y `RecoSimulado` (sin red) |
| `ui/panel.gd` | El panel "Juega con RECO" |
| `sql/reco.sql` | Las tablas y funciones del servidor |

## Licencia y planes

El código del addon es **MIT**: úsalo, modifícalo y publícalo, también en
juegos comerciales. Lo que tiene planes es el servicio de RECO (la API de
perfiles):

| Plan | Precio | Para quién |
|---|---|---|
| Indie | Gratis, hasta 10.000 perfiles activos al mes | Estudios que facturan menos de US$200 mil al año |
| Pro | US$100 al mes por título | Presupuesto de hasta US$1,8 millones |
| Premium | US$500 al mes por título | Presupuesto sobre US$1,8 millones |

Durante la beta todo es gratis.
