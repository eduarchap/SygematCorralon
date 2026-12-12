import QtQuick
import "../logica.js" as L

// ======================================================================
// Puente con Velneo: ÚNICO lugar del formulario que habla con theRoot.
//
// Protocolo con el formulario contenedor (ver NATIVO-contrato-qml-contenedor.md):
//   1. escribe PET (JSON con "id" incremental) y, en la venta, CON_HTML;
//   2. escribe ACCION;
//   3. despierta al contenedor: theRoot["dataView"]().parentDataView().startTimer(100)
//      (siempre con corchetes: el validador del banco rechaza theRoot.dataView());
//   4. cada 150 ms mira ACCION; cuando está vacía corta el timer (stopTimer),
//      lee RES_* y descarta la respuesta si RES_ID no es el del pedido.
//
// Un pedido por vez. Si llegan otros mientras hay uno en curso quedan en cola;
// de las acciones con tope (búsquedas, PRECIOS) solo se guarda la última de
// cada clase, y la reemplazada se avisa como descartada. VENTA y CONFIGURAR
// (sinLimite) nunca se pierden ni vencen: abren cobro, impresión o diálogos.
//
// Cuando theRoot no existe (vista previa sin arnés) no rompe: avisa sinVelneo.
// ======================================================================
Item {
    id: puente
    visible: false
    width: 0
    height: 0

    readonly property int sondeoMs: 150
    readonly property int topeMs: 20000

    // Para mostrar estado en la pantalla.
    property bool ocupado: false
    property string accionActual: ""

    property int ultimoId: 0
    property var actual: null
    property var pendientes: []

    function hayVelneo() {
        return typeof theRoot !== "undefined" && theRoot !== null
    }

    // Texto de una variable del formulario ("" si no hay Velneo o falla).
    function leerVar(nombre) {
        try {
            if (!hayVelneo()) return ""
            var v = theRoot.varToString(nombre)
            return v === undefined || v === null ? "" : String(v)
        } catch (e) {
            console.log("Puente.leerVar(" + nombre + ") falló: " + e)
            return ""
        }
    }

    function escribirVar(nombre, valor) {
        try {
            if (!hayVelneo()) return false
            theRoot.setVar(nombre, valor)
            return true
        } catch (e) {
            console.log("Puente.escribirVar(" + nombre + ") falló: " + e)
            return false
        }
    }

    // El contenedor es el formulario padre de la vista de datos de este QML.
    function contenedor() {
        try {
            if (!hayVelneo()) return null
            var c = theRoot["dataView"]().parentDataView()
            return (c && c.startTimer) ? c : null
        } catch (e) {
            console.log("Puente.contenedor falló: " + e)
            return null
        }
    }

    // Pide una acción al contenedor.
    //   pet        = parámetros de la acción; la clave especial conHtml (texto) va a CON_HTML.
    //   alTerminar = function (res); res = { ok, id, accion, msg, art, tar, clt, ped, ventaOk,
    //                descartada, timeout, sinVelneo, error }. Se llama siempre una vez.
    //   sinLimite  = true para VENTA y CONFIGURAR (sin tope de espera).
    function pedir(accion, pet, alTerminar, sinLimite) {
        var p = { accion: accion, pet: pet || {}, alTerminar: alTerminar, sinLimite: !!sinLimite, id: 0, inicio: 0 }
        if (ocupado) { encolar(p); return }
        iniciar(p)
    }

    function encolar(p) {
        if (!p.sinLimite) {
            // Solo importa el último de cada clase: el anterior ya está viejo.
            for (var i = 0; i < pendientes.length; i++) {
                if (!pendientes[i].sinLimite && pendientes[i].accion === p.accion) {
                    var viejo = pendientes[i]
                    pendientes.splice(i, 1)
                    avisar(viejo, { ok: false, descartada: true, accion: viejo.accion })
                    break
                }
            }
        }
        pendientes.push(p)
    }

    function avisar(p, res) {
        try {
            if (p && p.alTerminar) p.alTerminar(res)
        } catch (e) {
            console.log("Puente: falló el callback de " + (p ? p.accion : "?") + ": " + e)
        }
    }

    function siguiente() {
        if (!ocupado && pendientes.length > 0) iniciar(pendientes.shift())
    }

    function terminar(res) {
        sondeo.stop()
        var p = actual
        actual = null
        ocupado = false
        accionActual = ""
        res.accion = p ? p.accion : ""
        avisar(p, res)
        siguiente()
    }

    function iniciar(p) {
        actual = p
        ocupado = true
        accionActual = p.accion
        try {
            if (!hayVelneo()) {
                console.log("Puente.pedir(" + p.accion + "): sin Velneo (vista previa), no se consulta nada")
                terminar({ ok: false, sinVelneo: true })
                return
            }
            var c = contenedor()
            if (!c) {
                console.log("Puente.pedir(" + p.accion + "): no hay formulario contenedor (parentDataView)")
                terminar({ ok: false, error: "sin contenedor" })
                return
            }
            ultimoId++
            p.id = ultimoId
            var pet = { id: p.id }
            for (var k in p.pet) if (k !== "conHtml") pet[k] = p.pet[k]
            // Orden del contrato: primero PET (y CON_HTML), recién después ACCION.
            theRoot.setVar("PET", JSON.stringify(pet))
            if (p.pet.conHtml !== undefined) theRoot.setVar("CON_HTML", String(p.pet.conHtml))
            theRoot.setVar("ACCION", p.accion)
            p.inicio = Date.now()
            c.startTimer(100)
            sondeo.restart()
        } catch (e) {
            console.log("Puente.pedir(" + p.accion + ") falló: " + e)
            terminar({ ok: false, error: String(e) })
        }
    }

    function detenerContenedor() {
        try {
            var c = contenedor()
            if (c && c.stopTimer) c.stopTimer()
        } catch (e) {
            console.log("Puente.stopTimer falló: " + e)
        }
    }

    // Cada 150 ms: ACCION vacía = el contenedor terminó. "EN_CURSO" (diálogo
    // nativo abierto) no está vacía, así que simplemente se sigue esperando.
    function sondear() {
        var p = actual
        if (!p) { sondeo.stop(); return }
        try {
            if (leerVar("ACCION") !== "") {
                if (!p.sinLimite && Date.now() - p.inicio > topeMs) {
                    console.log("Puente: " + p.accion + " no respondió en " + (topeMs / 1000) + " s")
                    sondeo.stop()
                    detenerContenedor()
                    escribirVar("ACCION", "")   // para que no se ejecute más tarde
                    terminar({ ok: false, timeout: true })
                }
                return
            }
            sondeo.stop()
            detenerContenedor()
            terminar(leerRespuesta(p))
        } catch (e) {
            console.log("Puente.sondear falló: " + e)
            terminar({ ok: false, error: String(e) })
        }
    }

    function leerRespuesta(p) {
        var res = { ok: true, id: p.id, msg: leerVar("RES_MSG") }
        // CONFIGURAR avisa con LISTO, no con RES_ID.
        if (p.accion !== "CONFIGURAR") {
            var resId = leerVar("RES_ID").trim()
            if (resId === "" || Number(resId) !== p.id) {
                console.log("Puente: respuesta descartada (RES_ID=" + resId + ", esperado " + p.id + ")")
                return { ok: false, descartada: true, id: p.id, msg: "" }
            }
        }
        if (p.accion === "BUSCAR_ART" || p.accion === "PRECIOS") {
            res.art = L.listaDeRespuesta(leerVar("RES_ART"))
            res.tar = L.listaDeRespuesta(leerVar("RES_TAR"))
        } else if (p.accion === "BUSCAR_CLT" || p.accion === "BUSCAR_CUIT") {
            res.clt = L.listaDeRespuesta(leerVar("RES_CLT"))
        } else if (p.accion === "VENTA") {
            res.ped = leerVar("RES_PED").trim()
            res.ventaOk = res.ped !== "" && res.ped !== "0"
        }
        return res
    }

    Timer {
        id: sondeo
        interval: puente.sondeoMs
        repeat: true
        onTriggered: puente.sondear()
    }
}
