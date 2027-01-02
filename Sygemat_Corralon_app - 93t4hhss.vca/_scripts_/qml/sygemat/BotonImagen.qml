import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// BTN_MAS / BTN_BAJ / BTN_DEF_REN: icono de 32 px sin borde, cambia a la version _NGO al pasar
AbstractButton {
    id: bimg
    property string icono
    property string reserva
    property string ayuda: ""
    implicitWidth: 32; implicitHeight: 32
    hoverEnabled: true
    ToolTip.visible: hovered && ayuda !== ""
    ToolTip.text: ayuda
    contentItem: Icono { nombre: bimg.hovered && bimg.enabled ? bimg.icono + "_NGO" : bimg.icono; reserva: bimg.reserva; lado: 32
                         opacity: bimg.enabled ? 1 : 0.35 }
    background: Item {}
}
