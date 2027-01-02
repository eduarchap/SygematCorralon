// Puente Sygemat QML <-> Velneo (Velneo 38 + MCP 38). Funciones puras: no guardan estado de la ficha.
// Modulo ES (.mjs): QML lo comparte entre pantallas; el MCP 38 rechaza '.pragma library' en .js.
// Uso: import "../sygemat/Puente.mjs" as P
// Fechas: Velneo guarda medianoche UTC -> leer con getUTC*, escribir a mediodia UTC.

export function dos(n) { return (n < 10 ? "0" : "") + n }
export function esFecha(v) { return v && (v instanceof Date) && !isNaN(v.getTime()) && v.getUTCFullYear() >= 1900 }
export function fecha(v) {
    if (!esFecha(v)) return ""
    return dos(v.getUTCDate()) + "/" + dos(v.getUTCMonth() + 1) + "/" + dos(v.getUTCFullYear() % 100)
}
export function parsearFecha(txt) {
    var m = /^\s*(\d{1,2})\/(\d{1,2})\/(\d{2}|\d{4})\s*$/.exec(txt)
    if (!m) return null
    var d = parseInt(m[1], 10), mo = parseInt(m[2], 10), a = parseInt(m[3], 10)
    if (a < 100) a += 2000
    var r = new Date(Date.UTC(a, mo - 1, d, 12, 0, 0))
    if (r.getUTCDate() !== d || r.getUTCMonth() !== mo - 1) return null
    return r
}
export function parsearPorc(txt) {
    var t = ("" + txt).trim().replace(",", ".")
    if (t === "") return 0
    if (!/^-?\d+(\.\d+)?$/.test(t)) return NaN
    return parseFloat(t)
}
export function dinero(v) {
    var n = Number(v); if (isNaN(n)) n = 0
    return "$ " + n.toLocaleString(Qt.locale("es_AR"), 'f', 2)
}
export function numero(v, dec) {
    var n = Number(v); if (isNaN(n)) n = 0
    return n.toLocaleString(Qt.locale("es_AR"), 'f', dec)
}
export function porcTxt(v) {   // 10 -> "10,00" (como el QDoubleSpinBox nativo)
    var n = Number(v); if (isNaN(n)) n = 0
    return n.toFixed(2).replace(".", ",")
}
export function colorEstado(cod) {   // P abierto, A aceptado, R rechazado
    switch ("" + cod) {
    case "P": return "#00a94e"
    case "A": return "#0078b2"
    case "R": return "#ce220b"
    default:  return "#b58900"
    }
}
export function fondoEstado(cod) {
    switch ("" + cod) {
    case "P": return "#d8e7e9"
    case "A": return "#dce9f3"
    case "R": return "#feedeb"
    default:  return "#f2ecd9"
    }
}
export function mismo(a, b) { return ("" + a) === ("" + b) }
export function entero(v, defecto) { var n = Number(v); return (v === "" || v === null || v === undefined || isNaN(n)) ? defecto : Math.round(n) }

// ---------- iconos ----------
// PNG del CSS de la app: los graba GUA_ICO_CSS en la cache del cliente (sysCacheClientPath).
let _cache = null
export function cacheDe(r) {
    if (_cache === null && r) {
        try { _cache = ("" + r.calcFormulaVelneo("sysCacheClientPath")).split("\\").join("/").replace(/\/+$/, "") } catch (e) { return "" }
    }
    return _cache === null ? "" : _cache
}
export function icoEn(c, n) {
    if (!c || !n) return ""
    c = ("" + c).split("\\").join("/").replace(/\/+$/, "")
    return (c.charAt(0) === "/" ? "file://" : "file:///") + c + "/" + n + ".png"
}
export function ico(r, n) { return icoEn(cacheDe(r), n) }
// Icono de una tabla estatica (proyecto de datos): validado en vClient 38 (Fase 0).
export const PRY_DAT = "93t4hhsr.vcd"
export function estatica(tabla, valor, proyecto) {
    if (valor === undefined || valor === null || ("" + valor) === "") return ""
    return "image://velneo/I/" + (proyecto || PRY_DAT) + "/" + tabla + "/" + valor
}
// Objeto dibujo: va el proyecto donde vive el dibujo (BUS en la app; REL_VER, CIR_VER en datos).
export function dibujo(id, proyecto) { return "image://velneo/D/" + (proyecto || PRY_DAT) + "/" + id }
