# Rata Glotona: ficha de la App Store

Textos listos para pegar en App Store Connect (español). Los límites de caracteres de Apple están entre paréntesis.

## Datos básicos

- **Nombre (30):** Rata Glotona
- **Subtítulo (30):** Come, escóndete y escapa
- **Categoría principal:** Juegos, subcategoría Acción. **Secundaria:** Arcade.
- **Dispositivos:** solo iPhone, en horizontal (`targeted_device_family=0` en `godot/export_presets.cfg`).
- **Precio:** por decidir.

## Texto promocional (170)

La cocina cerró y las hamburguesas siguen ahí. Corre, trepa y escóndete en la sombra para comértelas todas sin que te vea el turno de noche.

## Descripción (4000)

La cocina de Don Grasa cerró por hoy. Las luces se apagan, el turno de noche hace su ronda… y las hamburguesas siguen ahí.

Eres una rata con hambre. Cruza la cocina, el almacén, el callejón, el mercado, las alcantarillas y la azotea, cómete todo lo que puedas y no dejes que te atrapen.

COME
Cada puerta pide su cuota de hamburguesas. Encadena bocados para subir la racha hasta x5 y multiplicar tus puntos.

ESCÓNDETE
Las linternas de los empleados te buscan. Quédate en la sombra: el ojo del marcador te avisa cuando te pueden ver.

PISA, TREPA Y ROMPE
Salta encima de los enemigos para aturdirlos, sube por las paredes y cae fuerte sobre las cajas: a veces esconden comida.

SEIS JEFES
Cada cinco niveles te espera un jefe: el Chef Grasiento, El Encargado, Don Grasa, La Frutera, La Exterminadora y El Gato. Esquiva sus ataques y salta encima cuando estén mareados.

RETO DE HOY
Cada día hay un reto con los mismos niveles para todos. Vuelve mañana por uno nuevo.

HECHO PARA EL TELÉFONO
- Controles táctiles con los dos pulgares: desliza para moverte, toca para saltar. Un tutorial te enseña todo en el primer turno.
- Pixel art con luces y sombras, música propia y vibración.
- Se juega sin internet, sin anuncios y sin cuentas.

## Palabras clave (100)

```
plataformas,pixel art,rata,hamburguesa,arcade,sigilo,retro,jefes,reto diario,sin internet,cocina
```

96 caracteres. Apple ya indexa el nombre y el subtítulo, así que no hace falta repetirlos.

## Capturas

`store/screenshots/iphone-6.9/`: seis capturas de 2796×1290, en el orden en que conviene subirlas:

1. `1-racha.png`: racha de hamburguesas.
2. `2-jefe.png`: Don Grasa vencido.
3. `3-callejon.png`: el callejón.
4. `4-almacen.png`: el almacén.
5. `5-pisa.png`: la rata aturde a un empleado.
6. `6-menu.png`: el menú principal.

Ese tamaño cubre el requisito de iPhone de 6,9"; App Store Connect lo reduce para las demás pantallas. No hacen falta capturas de iPad porque la app es solo para iPhone.

## Privacidad

- **Datos recopilados:** ninguno. El juego no tiene red, analíticas ni cuentas; el récord y los ajustes se guardan solo en el teléfono (`user://save.cfg`).
- **Etiqueta de privacidad en App Store Connect:** "No se recopilan datos".
- **Rastreo (ATT):** no.
- **Cifrado:** `ITSAppUsesNonExemptEncryption = false`; ya está en el Info.plist que genera Godot.
- **Permisos:** el motor declara cámara, micrófono y fotos, pero el juego nunca los pide. Los textos de uso ya están puestos en `godot/export_presets.cfg`.

## Clasificación por edad

Cuestionario de Apple: "Violencia de dibujos animados o fantasía: poco frecuente o leve". Todo lo demás: no. El resultado esperado es 9+, pero lo decide el cuestionario.

## Lo que falta y solo puedes poner tú

- **Team ID y bundle id** reales en `godot/export_presets.cfg` (ahora tienen `ABCDE12345` y `com.example.ratagloton`).
- **URL de la política de privacidad** (obligatoria) y **URL de soporte**. Abajo va un texto de política listo para publicar.
- **Copyright:** "2026 <tu nombre o estudio>".
- **Información de contacto para la revisión** de Apple.

## Política de privacidad (texto para publicar)

> Rata Glotona no recopila, guarda ni comparte datos personales. El juego funciona sin conexión a internet. Tus récords y ajustes se guardan solo en tu dispositivo y se borran al desinstalar la app. No hay anuncios, analíticas, cuentas ni rastreo. Si tienes preguntas, escríbenos a <correo de contacto>.
