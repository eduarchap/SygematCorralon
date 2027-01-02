import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// «Mas filtros» del listado de presupuestos en QML (Velneo 38, programado con el MCP de la 38).
// Copia del formulario nativo VTA_PRE_G_MEN_FIL: Vendedor, Cliente, rango de fechas y estados.
// Lee el estado vigente de las variables que el contenedor deja en la lista al terminar cada BUS
// (FIL_CMR, FIL_CMR_NOM, FIL_CLT, FIL_CLT_NOM, FIL_DSD, FIL_HST, FIL_ABI, FIL_CON, FIL_ACO, FIL_CMR_FIJO).
// Vendedor y cliente se eligen con los localizadores nativos (acciones ELEGIR_CMR / ELEGIR_CLT -> SEL_ID, SEL_NOM).
// Aceptar escribe los FIL_* y pide FILTRAR (copia de BTN_ACE); «Borrar filtros» pide BORRAR_FIL (copia de BTN_LIM_FIL).
Popup {
    id: pop
    property var listado          // Listado.qml: pedir(accion, mensaje, alTerminar)
    property int cmr: 0
    property string cmrNom: ""
    property bool cmrFijo: false  // usuario con FLT_DOC_VTA: solo ve sus presupuestos, sin elegir vendedor
    property int clt: 0
    property string cltNom: ""
    property bool abi: false
    property bool con: false
    property bool aco: false
    property string error: ""

    width: 520
    padding: 20
    modal: true
    dim: false
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    function v(n) { try { return "" + theRoot.varToString(n) } catch (e) { return "" } }
    function num(n) { var x = parseInt(v(n)); return isNaN(x) ? 0 : x }
    function cargar() {
        cmr = num("FIL_CMR"); cmrNom = v("FIL_CMR_NOM"); cmrFijo = v("FIL_CMR_FIJO") === "1"
        clt = num("FIL_CLT"); cltNom = v("FIL_CLT_NOM")
        desde.text = v("FIL_DSD"); hasta.text = v("FIL_HST")
        abi = v("FIL_ABI") === "1"; con = v("FIL_CON") === "1"; aco = v("FIL_ACO") === "1"
        error = ""
    }
    function fecha4(t) {   // dd/MM/yyyy para stringToDate del contenedor
        var d = P.parsearFecha(t)
        return d ? P.dos(d.getUTCDate()) + "/" + P.dos(d.getUTCMonth() + 1) + "/" + d.getUTCFullYear() : ""
    }
    function elegir(que) {
        listado.pedir("ELEGIR_" + que, "Elegí el " + (que === "CMR" ? "vendedor" : "cliente") + "…", function () {
            var id = num("SEL_ID")
            if (id <= 0) return
            if (que === "CMR") { cmr = id; cmrNom = v("SEL_NOM") } else { clt = id; cltNom = v("SEL_NOM") }
        })
    }
    function aceptar() {
        var d = desde.text.trim(), h = hasta.text.trim()
        if (d !== "" && !P.parsearFecha(d)) { error = "La fecha desde no es válida."; desde.forceActiveFocus(); return }
        if (h !== "" && !P.parsearFecha(h)) { error = "La fecha hasta no es válida."; hasta.forceActiveFocus(); return }
        if (d !== "" && h !== "" && P.parsearFecha(h) < P.parsearFecha(d)) {
            error = "La fecha hasta no puede ser menor a la fecha desde"; hasta.forceActiveFocus(); return
        }
        try {
            theRoot.setVar("FIL_CMR", cmr); theRoot.setVar("FIL_CLT", clt)
            theRoot.setVar("FIL_DSD", fecha4(d)); theRoot.setVar("FIL_HST", fecha4(h))
            theRoot.setVar("FIL_ABI", abi ? "1" : "0"); theRoot.setVar("FIL_CON", con ? "1" : "0"); theRoot.setVar("FIL_ACO", aco ? "1" : "0")
        } catch (e) { error = "No se pudo pasar el filtro: " + e; return }
        close()
        listado.pedir("FILTRAR", "Buscando…")
    }
    function borrar() { close(); listado.pedir("BORRAR_FIL", "Buscando…") }

    background: Rectangle {
        color: T.blanco; radius: 8
        border.color: T.borde; border.width: 1
        Rectangle { z: -1; anchors.fill: parent; anchors.topMargin: 3; anchors.leftMargin: -2; anchors.rightMargin: -2; anchors.bottomMargin: -5
                    radius: 10; color: "#22000000" }   // sombra
    }

    component Pildora: S.Pildora { implicitHeight: 40; leftPadding: 22; rightPadding: 22 }   // aca de 40 px

    contentItem: ColumnLayout {
        spacing: 14
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 16; rowSpacing: 12
            Label { visible: !pop.cmrFijo; text: "Vendedor"; color: T.texto; font.pixelSize: T.fuente; Layout.preferredWidth: 110 }
            S.CampoLocalizador {
                visible: !pop.cmrFijo
                Layout.fillWidth: true
                texto: pop.cmr > 0 ? pop.cmrNom : ""
                vacio: "Todos"
                onElegir: pop.elegir("CMR")
                onQuitar: { pop.cmr = 0; pop.cmrNom = "" }
            }
            Label { text: "Cliente"; color: T.texto; font.pixelSize: T.fuente; Layout.preferredWidth: 110 }
            S.CampoLocalizador {
                Layout.fillWidth: true
                texto: pop.clt > 0 ? pop.cltNom : ""
                vacio: "Todos"
                onElegir: pop.elegir("CLT")
                onQuitar: { pop.clt = 0; pop.cltNom = "" }
            }
            Label { text: "Rango de fechas"; color: T.texto; font.pixelSize: T.fuente; Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 7 }
            RowLayout {
                Layout.fillWidth: true; spacing: 12
                ColumnLayout {
                    spacing: 2; Layout.fillWidth: true
                    Label { text: "Desde"; color: T.suave; font.pixelSize: 12 }
                    S.CampoFecha { id: desde; Layout.fillWidth: true; placeholderText: "dd/mm/aa"; onAccepted: pop.aceptar() }
                }
                ColumnLayout {
                    spacing: 2; Layout.fillWidth: true
                    Label { text: "Hasta"; color: T.suave; font.pixelSize: 12 }
                    S.CampoFecha { id: hasta; Layout.fillWidth: true; placeholderText: "dd/mm/aa"; onAccepted: pop.aceptar() }
                }
            }
            Label { text: "Estado"; color: T.texto; font.pixelSize: T.fuente }
            RowLayout {
                spacing: 4
                Repeater {
                    model: [{ t: "Abierto", k: "abi" }, { t: "Confirmado", k: "con" }, { t: "Acopio $", k: "aco" }]
                    RowLayout {
                        spacing: 2
                        Layout.rightMargin: 10
                        S.Casilla { marcada: pop[modelData.k]; onAlternada: pop[modelData.k] = !pop[modelData.k] }
                        Label { text: modelData.t; color: T.texto; font.pixelSize: T.fuente
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: pop[modelData.k] = !pop[modelData.k] } }
                    }
                }
            }
        }
        Label { visible: pop.error !== ""; text: pop.error; color: T.peligro; font.pixelSize: 12; Layout.fillWidth: true; wrapMode: Text.WordWrap }
        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: 4
            spacing: 10
            Pildora { text: "Borrar filtros"; onClicked: pop.borrar() }
            Item { Layout.fillWidth: true }
            Pildora { text: "Cancelar"; onClicked: pop.close() }
            Pildora { text: "Aceptar"; principal: true; onClicked: pop.aceptar() }
        }
    }
}
