<p align="center"><img src="icon.png" width="128" alt="RECO"></p>

# RECO for Godot

**English** · [Español](#reco-para-godot)

RECO is a player profiling system: a short test sorts each player into one of
16 archetypes, grouped in 4 families (Dominators, Narratives, Socials and
Dynamics), along four axes: social, chaos, intensity and narrative. Take the
test at [reco-test.vercel.app](https://reco-test.vercel.app).

This addon brings that profile into your Godot game:

1. **Players connect their RECO account** from your menu, with a six-letter
   code, the way you log in to a streaming app on a TV. No passwords in your
   game. If they haven't taken the test yet, the website takes them there.
2. **Your game adapts to their archetype.** You decide what changes: more
   enemies for one family, more dialogue for another. RECO only touches the
   exported variables you name.
3. **RECO observes how they play** (the signals you name) to compare the test
   with real play.

Without a profile, RECO changes nothing: your game stays exactly as you made it.

Requires **Godot 4.5 or newer**. Works on desktop, web and Android.

## Install

1. Copy `addons/reco` into your project (or install it from the Asset Library).
2. **Project > Project Settings > Plugins**: enable **RECO**. This adds the
   `Reco` autoload and a `reco` section to your project settings.
3. Create a `RecoAdaptacion` resource and set it in `reco/juego/adaptacion`.

The addon already points to the RECO server. You don't need your own backend.

## Quick start

```gdscript
# A "Play with RECO" button in your menu:
func _on_reco_pressed() -> void:
	var panel: Control = Reco.abrir_panel(self)
	panel.jugar.connect(_start_game)
```

**Deciding what changes.** Each `RecoAjuste` in your `RecoAdaptacion` names a
target (`/root/MyAutoload`, `res://enemy_spawner.gd` or `group:enemies`), an
exported property, an operation (replace, multiply or add) and a value per
family or per archetype. Nodes that appear later are adjusted before their
`_ready`.

**Observing.** Each `RecoObservacion` names a signal of your game. One of them
can close the session (for example, the end of a run).

The full guide, in Spanish, is in [addons/reco/LEEME.md](addons/reco/LEEME.md).
The code is in Spanish too: `Reco.perfil.familia()`, `Reco.conectar()`.

## Privacy

Your game receives **the archetype, the family, the four axes and the
satellite traits**. Never the player's name, email, account or test answers:
you adapt by archetype without knowing who is playing. What the addon
observes goes to RECO, not to you. Before connecting, the website tells the
player what is shared and asks for consent, and they can disconnect and
delete their data at any time from "Connected games".

## Demo mode

The panel can also let anyone pick one of the 16 archetypes without an
account, to show how the game changes. Turn it off with
`reco/juego/permitir_demostracion`.

## License and plans

The addon code is **MIT**: use it, change it and ship it, in commercial games
too. The RECO profile service has plans:

| Plan | Price | For |
|---|---|---|
| Indie | Free, up to 10,000 active profiles a month | Studios earning under US$200k a year |
| Pro | US$100 a month per title | Budgets up to US$1.8M |
| Premium | US$500 a month per title | Budgets over US$1.8M |

Everything is free during the beta.

RECO is the degree project of Piero Pedemonte (Interaction Design, Universidad
del Desarrollo, Chile, 2026). Its first client is the game *Última Milla*.

---

# RECO para Godot

[English](#reco-for-godot) · **Español**

RECO es un sistema de perfilamiento ludométrico: un test corto ubica a cada
jugador en uno de 16 arquetipos, agrupados en 4 familias (Dominadores,
Narrativos, Sociales y Dinámicos), según cuatro ejes: social, caos, intensidad
y narrativa. El test está en [reco-test.vercel.app](https://reco-test.vercel.app).

Este addon lleva ese perfil a tu juego de Godot:

1. **El jugador conecta su cuenta de RECO** desde tu menú, con un código de seis
   letras, como cuando inicias sesión en una app de streaming en un televisor.
   Tu juego no pide contraseñas. Si todavía no hizo el test, la web lo lleva.
2. **Tu juego se adapta a su arquetipo.** Tú decides qué cambia: más enemigos
   para una familia, más diálogo para otra. RECO solo mueve las variables
   exportadas que nombras.
3. **RECO observa cómo juega** (las señales que nombras), para comparar el test
   con el juego real.

Sin perfil, RECO no toca nada: tu juego queda tal como lo hiciste.

Necesita **Godot 4.5 o más nuevo**. Funciona en PC, web y Android.

## Instalar

1. Copia `addons/reco` a tu proyecto (o instálalo desde la Asset Library).
2. **Proyecto > Configuración del proyecto > Plugins**: activa **RECO**. Eso
   agrega el autoload `Reco` y la sección `reco` en la configuración.
3. Crea un recurso `RecoAdaptacion` y ponlo en `reco/juego/adaptacion`.

El addon ya viene conectado al servidor de RECO. No necesitas un servidor propio.

## Para empezar

```gdscript
# Un botón "Juega con RECO" en tu menú:
func _al_apretar_reco() -> void:
	var panel: Control = Reco.abrir_panel(self)
	panel.jugar.connect(_empezar_partida)
```

**Decidir qué cambia.** Cada `RecoAjuste` de tu `RecoAdaptacion` nombra un
objetivo (`/root/MiAutoload`, `res://generador.gd` o `grupo:enemigos`), una
propiedad exportada, una operación (reemplazar, multiplicar o sumar) y un valor
por familia o por arquetipo. Los nodos que aparecen después se ajustan antes de
su `_ready`.

**Observar.** Cada `RecoObservacion` nombra una señal de tu juego. Una puede
cerrar la sesión (por ejemplo, el fin de una partida).

La guía completa está en [addons/reco/LEEME.md](addons/reco/LEEME.md).

## Privacidad

Tu juego recibe **el arquetipo, la familia, los cuatro ejes y los rasgos
satélite**. Nunca el nombre, el correo, la cuenta ni las respuestas del test:
adaptas por arquetipo sin saber quién juega. Lo que observa el addon va a RECO,
no a ti. Antes de conectar, la web le dice al jugador qué se comparte y le pide
permiso, y puede desconectar y borrar sus datos cuando quiera desde "Juegos
conectados".

## Modo demostración

El panel también puede dejar elegir uno de los 16 arquetipos sin cuenta, para
mostrar cómo cambia el juego. Se apaga con `reco/juego/permitir_demostracion`.

## Licencia y planes

El código del addon es **MIT**: úsalo, modifícalo y publícalo, también en
juegos comerciales. El servicio de perfiles de RECO tiene planes:

| Plan | Precio | Para quién |
|---|---|---|
| Indie | Gratis, hasta 10.000 perfiles activos al mes | Estudios que facturan menos de US$200 mil al año |
| Pro | US$100 al mes por título | Presupuesto de hasta US$1,8 millones |
| Premium | US$500 al mes por título | Presupuesto sobre US$1,8 millones |

Durante la beta todo es gratis.

RECO es el proyecto de título de Piero Pedemonte (Diseño de Interacción,
Universidad del Desarrollo, Chile, 2026). Su primer cliente es el juego
*Última Milla*.
