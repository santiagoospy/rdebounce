// rdebounce: descarta la "r" duplicada causada por una tecla que rebota.
// Uso: ./rdebounce [--ms 45] [--verbose]
import Cocoa
import CoreGraphics

let rKeyCode: Int64 = 15          // tecla "R" (ANSI/ISO, física)
var thresholdMs: Double = 45      // una segunda "r" antes de esto = rebote
var verbose = false

var args = CommandLine.arguments.dropFirst()
while let a = args.popFirst() {
    if a == "--ms", let v = args.popFirst(), let d = Double(v) { thresholdMs = d }
    else if a == "--verbose" { verbose = true }
    else { print("Uso: rdebounce [--ms 45] [--verbose]"); exit(1) }
}

var lastDown: UInt64 = 0          // timestamp (ns) del último keyDown aceptado de "r"
var pendingDropUps = 0            // keyUp que hay que tragar por cada keyDown descartado
var tap: CFMachPort?

func nowNs() -> UInt64 { DispatchTime.now().uptimeNanoseconds }

let callback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    guard event.getIntegerValueField(.keyboardEventKeycode) == rKeyCode else {
        return Unmanaged.passUnretained(event)
    }
    // Solo Shift/nada: si hay Cmd/Ctrl/Opt es un atajo, no lo tocamos.
    let blocking: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate]
    if !event.flags.intersection(blocking).isEmpty { return Unmanaged.passUnretained(event) }

    if type == .keyDown {
        if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
            return Unmanaged.passUnretained(event)   // mantener presionada: respetar
        }
        let t = nowNs()
        let deltaMs = Double(t &- lastDown) / 1_000_000
        if lastDown != 0 && deltaMs < thresholdMs {
            pendingDropUps += 1
            if verbose { print(String(format: "r descartada (%.1f ms)", deltaMs)) }
            return nil
        }
        lastDown = t
        if verbose { print(String(format: "r ok (%.1f ms desde la anterior)", deltaMs)) }
    } else if type == .keyUp, pendingDropUps > 0 {
        pendingDropUps -= 1
        return nil
    }
    return Unmanaged.passUnretained(event)
}

let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                options: .defaultTap, eventsOfInterest: CGEventMask(mask),
                                callback: callback, userInfo: nil) else {
    print("""
    No se pudo crear el event tap. Da permiso en:
    Ajustes del Sistema > Privacidad y seguridad > Accesibilidad  Y  Monitorización de entrada
    (agrega la app desde la que lo ejecutas, p. ej. Terminal, o este binario) y vuelve a correrlo.
    """)
    exit(1)
}
tap = t
let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
CGEvent.tapEnable(tap: t, enable: true)
print("rdebounce activo: umbral \(thresholdMs) ms. Ctrl+C para salir.")
CFRunLoopRun()
