# Rata Glotona

Juego de plataformas en pixel art para iPhone, hecho con Godot 4.7. Eres una rata con hambre en una hamburguesería que acaba de cerrar: cómete las hamburguesas, escóndete de las linternas del turno de noche y vence a los jefes.

![Racha de hamburguesas](store/screenshots/iphone-6.9/1-racha.png)

**Juega en el navegador:** https://rata-glotona.onilabs-dev.workers.dev

Tráiler: [16:9](trailer/renders/rata-glotona-trailer-16x9.mp4) y [9:16](trailer/renders/rata-glotona-trailer-9x16.mp4).

## El juego

- **Come:** cada puerta pide su cuota de hamburguesas. Si encadenas bocados, la racha sube hasta x5 y multiplica los puntos.
- **Escóndete:** los empleados te buscan con la linterna. El ojo del marcador avisa cuando te pueden ver.
- **Pisa, trepa y rompe:** salta encima de los enemigos para aturdirlos, sube por las paredes y rompe cajas.
- **Seis mundos:** la cocina, el almacén, el callejón, el mercado, las alcantarillas y la azotea.
- **Seis jefes, uno cada cinco niveles:** el Chef Grasiento, El Encargado, Don Grasa, La Frutera, La Exterminadora y El Gato.
- **Reto de hoy:** cada día hay un reto con los mismos niveles para todos.
- **Tutorial:** el nivel 0 enseña los controles en el primer turno.
- Funciona sin internet, sin anuncios y sin cuentas. El récord y los ajustes se guardan solo en el teléfono (`user://save.cfg`).
- **Versión web con ranking:** se juega en el navegador del ordenador, el móvil o la tableta, con un ranking en línea de todos los tiempos y del reto de hoy. La versión de iPhone sigue sin conexión.

## Cómo jugar

Necesitas [Godot 4.7](https://godotengine.org/download).

```sh
godot --path godot
```

También puedes abrir `godot/project.godot` en el editor y pulsar Reproducir.

| Acción | Táctil | Teclado |
| --- | --- | --- |
| Moverse | Desliza con el pulgar izquierdo (45 % izquierdo de la pantalla) | Flechas o A / D |
| Correr | Desliza más lejos | Shift, X o J |
| Saltar | Toca con el pulgar derecho | Espacio, flecha arriba, W, Z o K |
| Bajar | Desliza hacia abajo | Flecha abajo o S |
| Pausa | Esquina superior derecha | Esc o P |
| Silenciar | Música y Efectos en Ajustes | M |

## Pruebas

Desde la carpeta `godot/`:

```sh
godot --headless --path . -s tests/smoke_test.gd   # reglas del juego, sin ventana
godot --path . -s tests/touch_test.gd              # controles táctiles, abre una ventana
```

## Versión web

La carpeta `web/` publica el juego en Cloudflare: un Worker sirve la exportación web de Godot y la API del ranking, que guarda las puntuaciones en D1. Necesitas Godot 4.7 con las plantillas de exportación web y Node 22 o posterior.

```sh
cd web
npm install
npm run export   # exporta el juego a web/public/ y comprime el motor
npm run dev      # servidor local con la API y una base D1 local
npm test         # pruebas de la API del ranking
npm run deploy   # publica en Cloudflare con cf
```

- El motor (`index.wasm`, 39 MB) se sube comprimido como `index.wasm.gz` porque Workers no acepta archivos de más de 25 MiB; el Worker lo sirve con `Content-Encoding: gzip`.
- El juego llama al ranking desde `web_call()` en `godot/scripts/main.gd`; la interfaz del ranking está en `web/public/rata.js` y la API en `web/src/index.ts`.
- La API rechaza puntuaciones imposibles para el nivel alcanzado o el tiempo jugado, partidas repetidas y nombres ofensivos, y limita las peticiones por IP. No impide del todo las trampas, porque el juego corre en el navegador.

## Exportar a iOS

El preset de iOS está en `godot/export_presets.cfg` y exporta solo el proyecto de Xcode (`build/ios/`). Antes de exportar, cambia estos dos valores provisionales:

- `application/app_store_team_id`: ahora es `ABCDE12345`.
- `application/bundle_identifier`: ahora es `com.example.ratagloton`.

Los textos de la ficha de la App Store, la política de privacidad y las capturas están en [`store/`](store/listing.md).

## Estructura

```
godot/            el juego (Godot 4.7, renderizador Compatibility, 480×270 escalado)
  scripts/        main.gd (bucle y estados), level_gen.gd (niveles), level_art.gd (dibujo), hud.gd, music.gd, sfx.gd
  tests/          smoke_test.gd y touch_test.gd
  tools/          capturas, icono, medición de rendimiento y grabación del tráiler
store/            ficha de la App Store y capturas de iPhone de 6,9"
trailer/          tráiler en HyperFrames (HTML renderizado a vídeo), 16:9 y 9:16
web/              versión web en Cloudflare: Worker, API del ranking (D1) e interfaz del ranking
index.html        prototipo original en HTML, se abre directamente en el navegador
```

## Rehacer el tráiler

Hacen falta Godot, ffmpeg, Node y Python 3 con Pillow y NumPy. Los pasos van en orden:

1. Graba las tomas desde el juego: `sh godot/tools/trailer_capture.sh`. Para repetir solo algunas: `SHOTS="bgato:200" sh godot/tools/trailer_capture.sh`.
2. Desde `trailer/`, convierte las tomas en clips: `python3 tools/encode.py`. Si una captura se congeló, avisa con `WARNING`. En ese caso, vuelve a grabar esa toma.
3. Genera las escenas y el audio: `python3 tools/build.py`.
4. Revisa las composiciones: `npm run check`. Para verlas en el navegador: `npm run dev`.
5. Renderiza las dos versiones:

   ```sh
   npx --yes hyperframes@0.10.17 render -o renders/raw-16x9.mp4
   (cd vertical && npx --yes hyperframes@0.10.17 render -o ../renders/raw-9x16.mp4)
   ```

6. Ajusta el volumen a -14 LUFS: `python3 tools/finish.py`.

El guion y las medidas del tráiler están en [`trailer/SPEC.md`](trailer/SPEC.md).

## Contribuir

Las ramas protegidas solo aceptan cambios por pull request, y cada pull request necesita la aprobación del dueño del repositorio (ver [`.github/CODEOWNERS`](.github/CODEOWNERS)).

## Licencia

Este repositorio no tiene licencia de código abierto: todos los derechos reservados. Puedes leer el código, pero no copiarlo, modificarlo ni distribuirlo sin permiso.
