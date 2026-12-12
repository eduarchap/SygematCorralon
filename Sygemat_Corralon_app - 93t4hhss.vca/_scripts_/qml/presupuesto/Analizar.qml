import QtQuick
import QtQml
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Velneo 38 + MCP 38. Analizar el presupuesto en QML: copia del dialogo nativo VTA_PRE_G_ANA_PRE (ola 4a, ~670x447).
// Lectura: theRoot.calcFormulaVelneo("#CAMPO") sobre la ficha en edicion del contenedor VTA_PRE_G_ANA_PRE_QML_CONT.
// Variables que deja el contenedor: SOLO_LECTURA, DEC_IMP (decimales de los importes). Variables de trabajo: ACCION, EN_CURSO, NUE_*.
// Escritura: setVar(NUE_*, ACCION) -> parentDataView().startTimer() -> QTIM_ANA del contenedor:
//   POR_VEN_COS -> modificarcampo POR_VEN_COS = NUE_POR_VEN_COS (radio)   MNT_IVA_VTA -> modificarcampo + copia de PIE_FOC_MNT_IVA_VTA (graba)
//   PLAZO       -> abre el contenedor de Plazo de pago (sin limite de espera; al volver se relee todo)
//   ACEPTAR / CANCELAR -> comandos de BTN_ACE / BTN_CNC_SYG
Rectangle {
    id: root
    implicitWidth: 680; implicitHeight: 460
    color: T.blanco

    // ---------- utilidades ----------
    function f(formula) {
        try {
            var v = theRoot.calcFormulaVelneo(formula)
            return (v === undefined || v === null) ? "" : v
        } catch (e) { return "" }
    }
    function n(formula) { var v = Number(f(formula)); return isNaN(v) ? 0 : v }
    function variable(nombre) { try { return ("" + theRoot.varToString(nombre)).trim() } catch (e) { return "" } }
    function numVar(nombre, defecto) {
        var s = variable(nombre)
        if (s === "") return defecto
        var x = Number(s.replace(",", "."))
        return isNaN(x) ? defecto : x
    }
    // "14.736,06" / "14736,06" / "14736.06" -> 14736.06 ; "" -> NaN
    function leerNumero(txt) {
        var s = ("" + txt).trim().replace(/\s/g, "")
        if (s === "") return NaN
        if (s.indexOf(",") >= 0) s = s.split(".").join("").replace(",", ".")
        return Number(s)
    }
    function num(v, dec) { return P.numero(v, dec) }
    function pct(v) { return P.numero(v, 2) + "%" }

    // ---------- datos ----------
    property var p: ({})
    property int decImp: 2
    property bool soloLectura: false
    property bool ocupado: false
    property string estadoMsg: ""
    property var cola: []            // acciones pedidas mientras el contenedor trabajaba (p.ej. Aceptar al salir de Venta de IVA)
    readonly property bool ivaEspecial: p.ivaEsp === 100
    readonly property bool ivaEditable: p.est === "P" && !soloLectura

    function cargar() {
        p = {
            porVenCos: n("#POR_VEN_COS"),
            venta:     n("#TOT_VTA_NET_CON_BON"),
            costo:     n("#TOT_COS_ART"),
            ganBru:    n("#TOT_GAN_BRU_VIS"),
            porGanBru: n("#POR_GAN_BRU"),
            iibb:      n("#MNT_ING_BRU"),
            tasIbb:    n("choose(#POR_IVA_ESP=100,0,#EMP.TAS_IBB)"),
            ivaCom:    n("#MNT_IVA_COM"),
            ivaVta:    n("#MNT_IVA_VTA"),
            comision:  n("#TOT_COM_VEN"),
            ganNet:    n("#TOT_GAN_NET_VIS"),
            porGanNet: n("#POR_GAN_NET"),
            ivaEsp:    n("#POR_IVA_ESP"),
            est:       ("" + f("#EST")).trim()
        }
    }
    function leerVars() {
        decImp = Math.round(numVar("DEC_IMP", decImp))
        soloLectura = variable("SOLO_LECTURA") === "1"
    }
    function volcar() {
        rbVentas.checked = p.porVenCos !== 2
        rbCostos.checked = p.porVenCos === 2
        edIvaVta.text = num(p.ivaVta, decImp)
    }
    function refrescar() { cargar(); leerVars(); volcar() }

    // ---------- protocolo con el contenedor ----------
    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }
    // acciones que abren algo nativo (dialogo): sin limite de espera
    readonly property var accionesUI: ["PLAZO", "ACEPTAR", "CANCELAR"]
    readonly property var mensajes: ({ POR_VEN_COS: "Recalculando los porcentajes…", MNT_IVA_VTA: "Guardando la venta de IVA…",
                                       PLAZO: "Plazo de pago…", ACEPTAR: "Aceptando…", CANCELAR: "Cancelando…" })
    // valores: { NUE_X: valor, ... } se pasan antes de la accion
    function pedir(accion, valores) {
        if (ocupado) { cola = cola.concat([{ a: accion, v: valores || {} }]); return }
        try {
            var v = valores || {}
            for (var k in v) theRoot.setVar(k, v[k])
            theRoot.setVar("ACCION", accion)
        } catch (e) { estadoMsg = "No se pudieron pasar los datos: " + e; return }
        var c = contenedor()
        if (!c || !c.startTimer) { estadoMsg = "No encuentro el formulario contenedor."; return }
        ocupado = true
        espera.accion = accion
        espera.intentos = 0
        estadoMsg = mensajes[accion] || "Aplicando…"
        c.startTimer(100)
        espera.restart()
    }
    Timer {   // espera a que el contenedor procese (ACCION vuelve a "") y para su timer
        id: espera
        property int intentos: 0
        property string accion: ""
        readonly property int limite: accionesUI.indexOf(accion) >= 0 ? 2147483647 : 400   // 60 s las rapidas
        interval: 150; repeat: true
        onTriggered: {
            intentos++
            var pendiente = variable("ACCION")
            if (pendiente !== "" && intentos <= limite) return
            stop()
            try { var c = contenedor(); if (c) c.stopTimer() } catch (e2) {}
            ocupado = false
            refrescar()
            if (intentos > limite) { estadoMsg = "El formulario no respondió. Probá de nuevo."; cola = []; return }
            estadoMsg = accion === "ACEPTAR" ? "El análisis sigue abierto: revisá el mensaje de Velneo."
                      : (accion === "PLAZO" || accion === "CANCELAR") ? "" : "Listo."
            if (cola.length > 0) { var s = cola[0]; cola = cola.slice(1); pedir(s.a, s.v) }
        }
    }

    // ---------- cambios de los campos ----------
    function cambioRadio(valor) {
        if (valor === p.porVenCos) return
        pedir("POR_VEN_COS", { NUE_POR_VEN_COS: valor })
    }
    function cambioIvaVenta() {   // Pierde foco / Enter del nativo (PIE_FOC_MNT_IVA_VTA)
        if (!ivaEditable || !ivaEspecial) return
        var x = leerNumero(edIvaVta.text)
        if (isNaN(x)) { estadoMsg = "La venta de IVA no es válida."; edIvaVta.text = num(p.ivaVta, decImp); return }
        if (Math.abs(x - p.ivaVta) < 0.005) return
        pedir("MNT_IVA_VTA", { NUE_MNT_IVA_VTA: x })
    }
    function plazo() { root.forceActiveFocus(); pedir("PLAZO") }
    function aceptar() { root.forceActiveFocus(); pedir("ACEPTAR") }
    function cancelar() { cola = []; pedir("CANCELAR") }

    Component.onCompleted: { refrescar(); releer.start() }
    Timer { id: releer; interval: 400; onTriggered: refrescar() }   // Post-Inicializado del contenedor corre despues de onCompleted

    Shortcut { sequence: "Esc"; enabled: !ocupado; onActivated: cancelar() }

    // ---------- piezas ----------
    // ---------- pantalla ----------
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {   // radio % sobre ventas / costos (centrado)
            Layout.alignment: Qt.AlignHCenter; Layout.topMargin: 12
            spacing: 14
            S.Radio { id: rbVentas; text: "% Sobre ventas"; enabled: !soloLectura && !ocupado; onClicked: cambioRadio(1) }
            S.Radio { id: rbCostos; text: "% Sobre costos"; enabled: !soloLectura && !ocupado; onClicked: cambioRadio(2) }
        }

        GridLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            Layout.leftMargin: 30; Layout.rightMargin: 30; Layout.topMargin: 12
            columns: 2; columnSpacing: 5; rowSpacing: 18

            S.Bloque {
                Layout.row: 0; Layout.column: 0; rotulo: "Total venta neta (Sin iva)"
                S.LecturaBlanca { texto: num(p.venta, decImp); Layout.fillWidth: true }
            }
            S.Bloque {
                Layout.row: 0; Layout.column: 1; rotulo: "Costo mercadería"
                S.LecturaBlanca { texto: num(p.costo, decImp); Layout.fillWidth: true }
            }
            S.Bloque {
                Layout.row: 1; Layout.column: 0; rotulo: "Ganancia bruta"
                S.LecturaBlanca { texto: num(p.ganBru, decImp); Layout.fillWidth: true }
                S.LecturaBlanca { texto: pct(p.porGanBru); Layout.preferredWidth: 80; Layout.minimumWidth: 60 }
            }
            S.Bloque {   // IIBB: visible si POR_IVA_ESP = 0 (con 100 no hay tasa)
                Layout.row: 1; Layout.column: 1; rotulo: "IIBB"; visible: !ivaEspecial
                S.LecturaBlanca { texto: num(p.iibb, decImp); Layout.fillWidth: true }
                S.LecturaBlanca { texto: pct(p.tasIbb); Layout.preferredWidth: 80; Layout.minimumWidth: 60 }
            }
            S.Bloque {   // IVA compras: visible si POR_IVA_ESP = 100
                Layout.row: 1; Layout.column: 1; rotulo: "IVA compras"; visible: ivaEspecial
                S.LecturaBlanca { texto: num(p.ivaCom, decImp); Layout.fillWidth: true }
            }
            S.Bloque {   // comision: solo si es distinta de 0
                Layout.row: 2; Layout.column: 0; rotulo: "Comisión del vendedor"; visible: p.comision !== 0
                S.LecturaBlanca { texto: num(p.comision, decImp); Layout.fillWidth: true }
            }
            S.Bloque {   // Venta de IVA: editable solo con el presupuesto abierto
                Layout.row: 2; Layout.column: 1; rotulo: "Venta de IVA"; visible: ivaEspecial
                S.Campo {
                    id: edIvaVta
                    Layout.fillWidth: true
                    bloqueado: !ivaEditable || ocupado
                    inputMethodHints: Qt.ImhFormattedNumbersOnly
                    onActiveFocusChanged: if (activeFocus) selectAll()
                    onEditingFinished: cambioIvaVenta()   // Enter o perdida de foco
                }
            }
            S.Bloque {
                Layout.row: 3; Layout.column: 0; rotulo: "Ganancia neta"
                S.LecturaBlanca { texto: num(p.ganNet, decImp); Layout.preferredWidth: 120 }
                S.LecturaBlanca { texto: pct(p.porGanNet); Layout.preferredWidth: 80; Layout.minimumWidth: 60; Layout.leftMargin: 5 }
                Item { Layout.fillWidth: true; Layout.preferredWidth: 90 }
            }
            Button {   // BTN «Plazo de pago» -> PLAZO
                id: btPlazo
                Layout.row: 4; Layout.column: 0; Layout.alignment: Qt.AlignLeft
                implicitHeight: 32; implicitWidth: 150
                hoverEnabled: true
                enabled: !ocupado
                onClicked: plazo()
                contentItem: RowLayout {
                    spacing: 6
                    Item { Layout.fillWidth: true }
                    S.Icono { nombre: "CLC"; reserva: "▦"; lado: 16 }
                    Label { text: "Plazo de pago"; font.pixelSize: T.fuente; color: btPlazo.enabled ? T.negro : T.suave }
                    Item { Layout.fillWidth: true }
                }
                background: Rectangle { radius: 16; color: btPlazo.hovered ? T.azul40 : T.blanco; border.color: T.borde; border.width: 1 }
            }
            Item { Layout.row: 5; Layout.column: 0; Layout.fillHeight: true }
        }

        S.PieDialogo {
            S.LineaEstado { text: estadoMsg; Layout.fillWidth: true }
            S.Pildora { text: "Cancelar"; enabled: !ocupado; onClicked: cancelar() }
            S.Pildora { text: "Aceptar"; principal: true; enabled: !ocupado; onClicked: aceptar() }
        }
    }
}
