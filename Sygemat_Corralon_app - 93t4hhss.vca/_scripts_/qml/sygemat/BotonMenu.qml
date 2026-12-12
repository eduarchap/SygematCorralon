import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// BTN_LOC_CLT: boton de menu de 30 px (BTN_MEN.png, fondo naranja al pasar)
AbstractButton {
    id: bm
    property var menu
    property string ayuda: ""
    implicitWidth: 30; implicitHeight: 30
    hoverEnabled: true
    ToolTip.visible: hovered && ayuda !== ""
    ToolTip.text: ayuda
    onClicked: if (menu) menu.popup(bm, 0, bm.height)
    contentItem: Icono { nombre: bm.hovered && bm.enabled ? "BTN_MEN_HOV" : "BTN_MEN"; reserva: "⋮"; lado: 30
                         opacity: bm.enabled ? 1 : 0.4 }
    background: Rectangle { radius: 5; color: bm.hovered && bm.enabled ? T.foco : "transparent" }
}
