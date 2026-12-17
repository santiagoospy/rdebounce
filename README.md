# rdebounce

Arregla una tecla "R" que rebota (escribe `rr` cuando se presiona una vez) en MacBook Pro 2015 y similares.

Intercepta los eventos de teclado (CGEventTap) y descarta un segundo keyDown de "R" que llega
antes de N ms del anterior, junto con su keyUp.

## Uso

    make
    ./rdebounce --verbose        # muestra los ms entre cada "r"
    ./rdebounce --ms 60          # cambia el umbral (default 45)

Requiere permisos en Ajustes del Sistema > Privacidad y seguridad:
**Accesibilidad** y **Monitorización de entrada** (para Terminal o el binario).

## Calibrar

Con `--verbose`, escribe "r" normal y "rr" a propósito (perro, carro). El rebote suele ser < 30 ms,
las "rr" legítimas > 70 ms. Pon el umbral entre ambos.

Atajos (Cmd/Ctrl/Opt + R) y mantener la tecla (autorepeat) no se tocan.
