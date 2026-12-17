# rdebounce

Filtro de rebote de teclado para macOS. Si una tecla de tu Mac se "aprieta de más" y escribe
`rr` cuando presionaste una sola vez (muy común en MacBook Pro 2015 y otros teclados desgastados),
`rdebounce` descarta la pulsación duplicada **antes** de que se escriba.

- Sin dependencias: un solo archivo en Swift.
- Elige qué tecla(s) filtrar.
- No toca atajos (Cmd/Ctrl/Opt + tecla) ni mantener la tecla presionada.
- Probado en macOS 12 (Monterey), Intel.

## Cómo funciona

Intercepta los eventos de teclado con un `CGEventTap`. Si llega un segundo "key down" de la misma
tecla antes de `--ms` milisegundos (default **100**), lo descarta junto con su "key up".

## Requisitos

- macOS con las Xcode Command Line Tools (`xcode-select --install`), para tener `swiftc`.

## Uso rápido

```sh
git clone https://github.com/santiagoospy/rdebounce.git
cd rdebounce
make
./rdebounce --verbose
```

La primera vez macOS pide permisos. En **Ajustes/Preferencias del Sistema > Privacidad y seguridad** activa
**Accesibilidad** y **Monitorización de entrada** para la Terminal (o el binario) y vuelve a correrlo.

### Opciones

| Opción | Qué hace |
|---|---|
| `--key r` | Tecla a filtrar. Acepta varias: `--key r,t,ñ`. Default: `r` |
| `--keycode N` | Tecla por código numérico (repetible), para teclas que no están en la lista |
| `--ms N` | Ventana de rebote en milisegundos. Default: `100` |
| `--verbose` | Muestra cada pulsación y los ms desde la anterior |
| `--list` | Lista los nombres de tecla disponibles |

Ejemplos:

```sh
./rdebounce --key e --ms 80
./rdebounce --key r,t --verbose
./rdebounce --keycode 15
```

## Calibrar el umbral

Corre con `--verbose` y escribe normalmente, incluyendo dobles legítimas (`perro`, `carro`):

```
[15] ok (3520.9 ms desde la anterior)
[15] descartada (29.1 ms)          <- rebote
```

Los rebotes de hardware suelen ser de 20–60 ms (en teclados muy gastados, hasta ~90 ms). Una doble
legítima tecleada rápido suele tardar más de 100 ms. Si se sigue colando alguno, sube `--ms`;
si te come dobles legítimas, bájalo.

## Dejarlo instalado (arranca al iniciar sesión)

```sh
./install.sh                    # defaults
./install.sh --key r,t --ms 80  # con opciones
```

Compila, copia el binario a `~/.local/bin/rdebounce` y crea un LaunchAgent. Después, agrega
`~/.local/bin/rdebounce` en **Accesibilidad** y **Monitorización de entrada** (en el selector
de archivos: `Cmd+Shift+G` y pega la ruta). Log en `~/Library/Logs/rdebounce.log`.

Para quitarlo: `./uninstall.sh`.

> No corras dos instancias a la vez (por ejemplo, una en Terminal y otra instalada): se pisan.
> `pkill rdebounce` cierra todas.

## Limitaciones

- Las teclas se identifican por posición física, así que el nombre corresponde al layout ANSI/ISO
  estándar. En otros layouts usa `--keycode`.
- Si el rebote es un problema de hardware serio, ningún software lo arregla del todo: limpiar el
  teclado o reparar/cambiar la tecla es la solución de fondo.

## Licencia

MIT
