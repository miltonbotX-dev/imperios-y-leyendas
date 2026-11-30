# Registro de versiones — Imperios y Leyendas

## v0.11.0 — Ritmo, peso y barrido final

- Simulación de partidas largas (sesión seguida de 90 min y 3 días casuales). Se ajustaron costos, almacén y desbloqueos para que el primer día llegue a la ceja de selva y al Supay.
- El centro ya no deja al jugador sin piedra ni lana a mitad de los primeros objetivos. El corral se abre en el centro 3. El almacén base cubre la cosecha inicial.
- Las leyendas del río pueden aparecer aunque las qollqas estén llenas. Empezar de cero desde la selva vuelve a crear el ayllu en la sierra.
- El APK se exporta en modo release con la misma clave de depuración (arm64 y 32 bits). Baja de unos 56 MiB a unos 51 MiB.
- Script: `godot -- --sim=/tmp/sim-balance.txt`


## v0.10.0 — Segundo pase de arte

- Kallanka redibujada como un salón alargado, no como una casa con bandera.
- Aldeanos y llamas más grandes y legibles.
- Humo en viviendas, tambo, kallanka y centro; un brillo de agua en andenes y orillas.
- Logo de arranque retocado y paneles un poco más sólidos.

## v0.9.0 — Combate en el mapa

- Las incursiones se pelean a la vista: guerreros se acercan, honderos lanzan piedras, y el kuraka (si el centro está en nivel 4 o más) sale con ellos.
- El panel de la incursión queda a un lado para no tapar la ladera. Se sigue tocando Defender para ayudar.
- El enemigo avanza y recibe golpes; al terminar, las figuras se retiran.

## v0.8.0 — Ceja de selva y leyendas del río

- Segunda región: la ceja de selva, se abre con el centro en nivel 5 y un tambo. Se viaja con el botón de la barra superior.
- Recurso nuevo: madera. Edificios de la selva: claro (campamento), chacra (madera) y orilla junto al río (comida).
- Encuentro de la Yacumama en la orilla, del Chullachaqui en el monte, y del Supay en el socavón (pacto o prueba), con relatos respetuosos en el bestiario.
- La partida se guarda en versión 5 (se añade la región a cada edificio).

## v0.7.0 — Tambo, chaskis y el Qhapaq Ñan

- Camino (desde centro 3): tramos de piedra que unen edificios con el centro. Los que están en la red cosechan un 20 por ciento más rápido.
- Tambo (único, centro 5): envía chaskis en misiones de trueque o recado, con tiempo reducido si hay más caminos o un tambo mejorado.
- El chaski se ve corriendo por la ladera mientras la misión está en curso.
- Cuatro objetivos nuevos. La partida se guarda en versión 4.
- Los aldeanos y llamas vuelven a aparecer en el pueblo (un error los dejaba sin salir).

## v0.6.0 — Pulido

- Panel de ajustes: silenciar música y efectos por separado, ver la versión y empezar de cero (el reinicio salió de la barra superior).
- El adiestramiento, las ofrendas y el temporizador de incursiones avanzan mientras el juego está cerrado; las batallas no empiezan a tus espaldas.
- Los edificios únicos ya construidos no se pueden colocar otra vez (el botón queda apagado).
- Las mejoras muestran la etiqueta Mejora junto al costo. Templo y kallanka ya construidos quedan apagados en la barra.
- Aldeanos y llamas un poco más visibles. Limpieza de audio al cerrar. Se excluyen herramientas y textos del APK (el peso sigue marcado por el motor y las dos arquitecturas).

## v0.5.0 — Leyendas y defensa

- Kallanka (unica, desde centro 4) para entrenar guerreros y honderos, con cupo segun su nivel y barra de adiestramiento.
- Templo de ofrendas (unico, desde centro 3): una ofrenda calma las leyendas un rato y retrasa la siguiente incursión.
- Incursiones periodicas del Ukuku cuando el centro llega a nivel 3; se defiende sola o tocando Defender. Si se pierde, se lleva parte de la cosecha; si se gana, hay premio.
- Tras varias victorias aparece el Amaru como desafio mayor.
- Evento del Muqui al recoger en la cantera: honrar el pacto o seguir extrayendo, con riesgo.
- Bestiario con relatos breves y respetuosos (Ukuku, Muqui, Amaru; el Chullachaqui queda evocado y sin encuentro).
- Seis objetivos nuevos al final de la guia. La partida se guarda en version 3, compatible con partidas de v0.2-v0.4.

## v0.4.0 — Graficos

- Edificios isométricos mas consistentes (vivienda, anden, qollqa, cantera, corral y centro) con tres o cinco niveles.
- Terreno con muros de andenes, rocas y matas de ichu.
- Aldeanos y llamas caminando por el pueblo.
- Ciclo de dia y noche (amanecer, mediodia, atardecer, noche suave).
- Particulas al recoger y al terminar una obra.
- Logo, icono y fondo del valle retocados.

## v0.3.0 — Audio

- Musica de fondo en bucle, de sabor andino (pentatonica, quena y charango sintetizados).
- Efectos al construir, recoger, mejorar, completar una obra, lograr un objetivo, tocar la interfaz o recibir un aviso.
- Boton para silenciar (se recuerda al volver a abrir el juego).

## v0.2.0 — Logica y objetivos

- Centro del ayllu (unico, niveles 1-5) que desbloquea edificios: vivienda y anden (1), qollqa (2), cantera (3), corral (4).
- Las mejoras de edificios tambien piden un nivel de centro.
- Construccion y mejora ya no son instantaneas: hay tiempo de obra y una barra de progreso.
- Las viviendas y el centro dan poblacion; andenes, canteras y corrales ocupan trabajadores (tambien mientras se construyen).
- Diez objetivos guiados con premio, en orden, para los primeros minutos.
- Mensajes cortos en espanol, numeros flotantes al recoger, avisos si faltan recursos, trabajadores o espacio.
- Produccion mientras el juego esta cerrado, con tope de 4 horas y un resumen al volver.
- Partidas viejas de v0.1 se migran (se agrega un centro si faltaba).

## v0.1.0 — Primera aldea

- Aldea isometrica, tres recursos, cinco edificios, camara tactil y guardado.
