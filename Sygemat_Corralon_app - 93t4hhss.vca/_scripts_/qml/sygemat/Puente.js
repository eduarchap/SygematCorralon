// Puente Sygemat QML <-> Velneo (Velneo 38 + MCP 38). Funciones puras: no guardan estado de la ficha.
// JS comun SIN '.pragma library' (el MCP 38 la rechaza) y en .js (vClient no baja .mjs del banco).
// Uso: import "../sygemat/Puente.js" as P
// Fechas: Velneo guarda medianoche UTC -> leer con getUTC*, escribir a mediodia UTC.

// Formato es_AR a mano: el validador del MCP 38 trata el .js como script Velneo y rechaza Qt.locale.
function _fmt(n, dec) {
    var t = Math.abs(n).toFixed(dec).split(".")
    var e = ""   // miles con punto, sin regex: el validador del MCP lee /\B…/ como una llamada B(...)
    for (var i = 0; i < t[0].length; i++) {
        if (i > 0 && (t[0].length - i) % 3 === 0) e += "."
        e += t[0].charAt(i)
    }
    return (n < 0 && Number(t.join("")) !== 0 ? "-" : "") + e + (dec > 0 ? "," + t[1] : "")
}
function dos(n) { return (n < 10 ? "0" : "") + n }
function esFecha(v) { return v && (v instanceof Date) && !isNaN(v.getTime()) && v.getUTCFullYear() >= 1900 }
function fecha(v) {
    if (!esFecha(v)) return ""
    return dos(v.getUTCDate()) + "/" + dos(v.getUTCMonth() + 1) + "/" + dos(v.getUTCFullYear() % 100)
}
// Hora como hh:mm (la ficha usa timeToString(#CAMPO,"hh:mm")). Acepta texto "hh:mm[:ss]", Date (hora local) o numero (segundos desde medianoche).
function hora(v) {
    if (v === undefined || v === null || v === "") return ""
    if (v instanceof Date) return isNaN(v.getTime()) ? "" : dos(v.getHours()) + ":" + dos(v.getMinutes())
    if (typeof v === "number") { var s = Math.round(v) % 86400; return dos(Math.floor(s / 3600)) + ":" + dos(Math.floor((s % 3600) / 60)) }
    var m = /^\s*(\d{1,2}):(\d{2})/.exec("" + v)
    return m ? dos(parseInt(m[1], 10)) + ":" + m[2] : "" + v
}
function parsearFecha(txt) {
    var m = /^\s*(\d{1,2})\/(\d{1,2})\/(\d{2}|\d{4})\s*$/.exec(txt)
    if (!m) return null
    var d = parseInt(m[1], 10), mo = parseInt(m[2], 10), a = parseInt(m[3], 10)
    if (a < 100) a += 2000
    var r = new Date(Date.UTC(a, mo - 1, d, 12, 0, 0))
    if (r.getUTCDate() !== d || r.getUTCMonth() !== mo - 1) return null
    return r
}
function parsearPorc(txt) {
    var t = ("" + txt).trim().replace(",", ".")
    if (t === "") return 0
    if (!/^-?\d+(\.\d+)?$/.test(t)) return NaN
    return parseFloat(t)
}
function dinero(v) {
    var n = Number(v); if (isNaN(n)) n = 0
    return "$ " + _fmt(n, 2)
}
function numero(v, dec) {
    var n = Number(v); if (isNaN(n)) n = 0
    return _fmt(n, dec)
}
function porcTxt(v) {   // 10 -> "10,00" (como el QDoubleSpinBox nativo)
    var n = Number(v); if (isNaN(n)) n = 0
    return n.toFixed(2).replace(".", ",")
}
function colorEstado(cod) {   // P abierto, A aceptado, R rechazado
    switch ("" + cod) {
    case "P": return "#00a94e"
    case "A": return "#0078b2"
    case "R": return "#ce220b"
    default:  return "#b58900"
    }
}
function fondoEstado(cod) {
    switch ("" + cod) {
    case "P": return "#d8e7e9"
    case "A": return "#dce9f3"
    case "R": return "#feedeb"
    default:  return "#f2ecd9"
    }
}
function mismo(a, b) { return ("" + a) === ("" + b) }
function entero(v, defecto) { var n = Number(v); return (v === "" || v === null || v === undefined || isNaN(n)) ? defecto : Math.round(n) }

// ---------- iconos ----------
// PNG del CSS de la app: los graba GUA_ICO_CSS en la cache del cliente (sysCacheClientPath).
var _cache = null
function cacheDe(r) {
    if (_cache === null && r) {
        try { _cache = ("" + r.calcFormulaVelneo("sysCacheClientPath")).split("\\").join("/").replace(/\/+$/, "") } catch (e) { return "" }
    }
    return _cache === null ? "" : _cache
}
function icoEn(c, n) {
    if (!c || !n) return ""
    c = ("" + c).split("\\").join("/").replace(/\/+$/, "")
    return (c.charAt(0) === "/" ? "file://" : "file:///") + c + "/" + n + ".png"
}
function ico(r, n) { return icoEn(cacheDe(r), n) }
// Icono de una tabla estatica (proyecto de datos): validado en vClient 38 (Fase 0).
var PRY_DAT = "93t4hhsr.vcd"
function estatica(tabla, valor, proyecto) {
    if (valor === undefined || valor === null || ("" + valor) === "") return ""
    return "image://velneo/I/" + (proyecto || PRY_DAT) + "/" + tabla + "/" + valor
}
// Objeto dibujo: va el proyecto donde vive el dibujo (BUS en la app; REL_VER, CIR_VER en datos).
function dibujo(id, proyecto) { return "image://velneo/D/" + (proyecto || PRY_DAT) + "/" + id }
