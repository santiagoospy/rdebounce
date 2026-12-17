// rdebounce: descarta pulsaciones duplicadas causadas por teclas que rebotan.
// Uso: rdebounce [--key r[,t,...]] [--keycode N] [--ms 100] [--verbose] [--list]
import Cocoa
import CoreGraphics

// Teclas por posición física (layout ANSI/ISO). "ñ" es la tecla a la derecha de "l" en teclados españoles.
let keyNames: [String: Int64] = [
    "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9,
    "b": 11, "q": 12, "w": 13, "e": 14, "r": 15, "y": 16, "t": 17,
    "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "=": 24, "9": 25, "7": 26,
    "-": 27, "8": 28, "0": 29, "]": 30, "o": 31, "u": 32, "[": 33, "i": 34, "p": 35,
    "l": 37, "j": 38, "'": 39, "k": 40, ";": 41, "ñ": 41, "\\": 42, ",": 43, "/": 44,
    "n": 45, "m": 46, ".": 47, "space": 49, "`": 50,
]

var keys: Set<Int64> = []
var thresholdMs: Double = 100
var verbose = false

func usage() -> Never {
    print("""
    Uso: rdebounce [opciones]
      --key r[,t,...]   tecla(s) a filtrar por nombre (default: r)
      --keycode N       tecla por código numérico (repetible; ver --verbose)
      --ms N            ventana de rebote en milisegundos (default: 100)
      --verbose         muestra cada pulsación y los ms desde la anterior
      --list            lista los nombres de tecla disponibles
    """)
    exit(1)
}

var args = CommandLine.arguments.dropFirst()
while let a = args.popFirst() {
    switch a {
    case "--ms":
        guard let v = args.popFirst(), let d = Double(v), d > 0 else { usage() }
        thresholdMs = d
    case "--key":
        guard let v = args.popFirst() else { usage() }
        for name in v.lowercased().split(separator: ",") {
            guard let code = keyNames[String(name)] else {
                print("Tecla desconocida: \(name). Usa --list o --keycode."); exit(1)
            }
            keys.insert(code)
        }
    case "--keycode":
        guard let v = args.popFirst(), let c = Int64(v) else { usage() }
        keys.insert(c)
    case "--verbose": verbose = true
    case "--list": print(keyNames.keys.sorted().joined(separator: " ")); exit(0)
    default: usage()
    }
}
if keys.isEmpty { keys = [15] }   // por defecto: r

struct KeyState { var lastDown: UInt64 = 0; var pendingDropUps = 0 }
var states: [Int64: KeyState] = [:]
var tap: CFMachPort?

let callback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    let code = event.getIntegerValueField(.keyboardEventKeycode)
    guard keys.contains(code) else { return Unmanaged.passUnretained(event) }

    // Con Cmd/Ctrl/Opt es un atajo, no lo tocamos.
    let shortcut: CGEventFlags = [.maskCommand, .maskControl, .maskAlternate]
    if !event.flags.intersection(shortcut).isEmpty { return Unmanaged.passUnretained(event) }

    var st = states[code] ?? KeyState()
    defer { states[code] = st }

    if type == .keyDown {
        if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 {
            return Unmanaged.passUnretained(event)   // tecla mantenida: respetar
        }
        let now = DispatchTime.now().uptimeNanoseconds
        let deltaMs = Double(now &- st.lastDown) / 1_000_000
        if st.lastDown != 0 && deltaMs < thresholdMs {
            st.pendingDropUps += 1
            if verbose { print(String(format: "[%lld] descartada (%.1f ms)", code, deltaMs)) }
            return nil
        }
        st.lastDown = now
        if verbose { print(String(format: "[%lld] ok (%.1f ms desde la anterior)", code, deltaMs)) }
    } else if type == .keyUp, st.pendingDropUps > 0 {
        st.pendingDropUps -= 1
        return nil
    }
    return Unmanaged.passUnretained(event)
}

let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
guard let t = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap,
                                options: .defaultTap, eventsOfInterest: CGEventMask(mask),
                                callback: callback, userInfo: nil) else {
    FileHandle.standardError.write(Data("""
    No se pudo crear el event tap. Da permiso en Ajustes del Sistema > Privacidad y seguridad:
    Accesibilidad y Monitorización de entrada (agrega este binario o la Terminal desde donde lo corres).

    """.utf8))
    exit(1)
}
tap = t
let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
CGEvent.tapEnable(tap: t, enable: true)
setvbuf(stdout, nil, _IOLBF, 0)
print("rdebounce activo: teclas \(keys.sorted()), umbral \(thresholdMs) ms")
CFRunLoopRun()
