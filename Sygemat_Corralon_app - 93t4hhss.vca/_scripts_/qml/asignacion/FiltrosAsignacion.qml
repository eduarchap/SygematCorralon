import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T

// «Mas filtros» de la Asignacion de mercaderia en QML (Velneo 38, programado con el MCP de la 38).
// Mismo molde que presupuesto/FiltrosListado.qml. Hoy el nativo SAC_G_MEN solo filtra por almacen (combo ALM);
// aca pasa al popup. Lee FIL_ALM / FIL_ALM_NOM que el contenedor deja en la lista al terminar cada BUS.
// El almacen se elige con el localizador nativo (accion ELEGIR_ALM -> SEL_ID, SEL_NOM).
// Aceptar escribe FIL_ALM y pide FILTRAR; «Borrar filtros» pide BORRAR_FIL.
Popup {
    id: pop
    property var listado          // Asignacion.qml: pedir(accion, mensaje, alTerminar), escala
    property int alm: 0
    property string almNom: ""
    property string error: ""
    readonly property var esc: listado.escala

    width: esc.px(460)
    padding: esc.px(20)
    modal: true
    dim: false
    focus: true
    closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

    function v(n) { try { return "" + theRoot.varToString(n) } catch (e) { return "" } }
    function num(n) { var x = parseInt(v(n)); return isNaN(x) ? 0 : x }
    function cargar() {
        alm = num("FIL_ALM"); almNom = v("FIL_ALM_NOM")
        error = ""
    }
    function elegir() {
        listado.pedir("ELEGIR_ALM", "Elegí el almacén…", function () {
            var id = num("SEL_ID")
            if (id <= 0) return
            alm = id; almNom = v("SEL_NOM")
        })
    }
    function aceptar() {
        try { theRoot.setVar("FIL_ALM", alm) } catch (e) { error = "No se pudo pasar el filtro: " + e; return }
        close()
        listado.pedir("FILTRAR", "Buscando…")
    }
    function borrar() { close(); listado.pedir("BORRAR_FIL", "Buscando…") }

    background: Rectangle {
        color: T.blanco; radius: pop.esc.px(8)
        border.color: T.borde; border.width: pop.esc.fino
        Rectangle { z: -1; anchors.fill: parent; anchors.topMargin: 3; anchors.leftMargin: -2; anchors.rightMargin: -2; anchors.bottomMargin: -5
                    radius: pop.esc.px(10); color: "#22000000" }   // sombra
    }

    component Pildora: S.Pildora { implicitHeight: pop.esc.px(40); leftPadding: pop.esc.px(22); rightPadding: pop.esc.px(22) }

    contentItem: ColumnLayout {
        spacing: pop.esc.px(14)
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: pop.esc.px(16); rowSpacing: pop.esc.px(12)
            Label { text: "Almacén"; color: T.texto; font.pixelSize: pop.esc.fuente; Layout.preferredWidth: pop.esc.px(90) }
            S.CampoLocalizador {
                Layout.fillWidth: true
                texto: pop.alm > 0 ? pop.almNom : ""
                vacio: "Todos"
                onElegir: pop.elegir()
                onQuitar: { pop.alm = 0; pop.almNom = "" }
            }
        }
        Label { visible: pop.error !== ""; text: pop.error; color: T.peligro; font.pixelSize: pop.esc.fuenteChica
                Layout.fillWidth: true; wrapMode: Text.WordWrap }
        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: pop.esc.px(4)
            spacing: pop.esc.px(10)
            Pildora { text: "Borrar filtros"; onClicked: pop.borrar() }
            Item { Layout.fillWidth: true }
            Pildora { text: "Cancelar"; onClicked: pop.close() }
            Pildora { text: "Aceptar"; principal: true; onClicked: pop.aceptar() }
        }
    }
}
