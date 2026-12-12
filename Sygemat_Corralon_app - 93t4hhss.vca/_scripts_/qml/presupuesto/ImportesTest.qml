import QtQuick
import QtQml
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Velneo 38 + MCP 38. «Importes test» en QML: copia del dialogo nativo VTA_PRE_TEST (ola 4b, ~320x190, captura iva_test.png).
// Lectura: theRoot.calcFormulaVelneo("#TOT_TEST"). Variables del contenedor VTA_PRE_TEST_QML_CONT: ACCION, EN_CURSO, DEC_IMP.
// Escritura: setVar("ACCION") -> parentDataView().startTimer() -> QTIM_TST del contenedor:
//   CERRAR -> interfazcancelar (el nativo se cierra con la X o Esc; el boton «Cerrar» es un agregado del QML)
Rectangle {
    id: root
    implicitWidth: 320; implicitHeight: 190
    color: T.fondo

    function f(formula) {
        try {
            var v = theRoot.calcFormulaVelneo(formula)
            return (v === undefined || v === null) ? "" : v
        } catch (e) { return "" }
    }
    function variable(nombre) { try { return ("" + theRoot.varToString(nombre)).trim() } catch (e) { return "" } }
    function num(v, dec) { return P.numero(v, dec) }

    property real total: 0
    property int decImp: 2
    property bool ocupado: false

    function refrescar() {
        var s = variable("DEC_IMP")
        var d = Number(s.replace(",", "."))
        decImp = (s === "" || isNaN(d)) ? decImp : Math.round(d)
        var t = Number(f("#TOT_TEST"))
        total = isNaN(t) ? 0 : t
    }

    // ---------- protocolo con el contenedor ----------
    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }
    function cerrar() {
        if (ocupado) return
        try { theRoot.setVar("ACCION", "CERRAR") } catch (e) { return }
        var c = contenedor()
        if (!c || !c.startTimer) return
        ocupado = true
        c.startTimer(100)
        espera.restart()
    }
    Timer {   // CERRAR abre nada nativo pero cierra el dialogo: sin limite de espera
        id: espera
        interval: 150; repeat: true
        onTriggered: {
            if (variable("ACCION") !== "") return
            stop()
            try { var c = contenedor(); if (c) c.stopTimer() } catch (e2) {}
            ocupado = false
            refrescar()
        }
    }

    Component.onCompleted: { refrescar(); releer.start() }
    Timer { id: releer; interval: 400; onTriggered: refrescar() }   // Post-Inicializado del contenedor corre despues de onCompleted

    Shortcut { sequence: "Esc"; enabled: !ocupado; onActivated: cerrar() }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 12
        spacing: 10
        S.Tarjeta {
            titulo: "Importes test"
            Layout.fillWidth: true
            RowLayout {
                Layout.fillWidth: true; spacing: 14
                S.Etiqueta { text: "Total"; color: T.suave }
                S.Lectura { texto: num(total, decImp); Layout.fillWidth: true }
            }
        }
        Item { Layout.fillHeight: true }
        RowLayout {
            Layout.fillWidth: true
            Item { Layout.fillWidth: true }
            S.Pildora { text: "Cerrar"; enabled: !ocupado; onClicked: cerrar() }
        }
    }
}
