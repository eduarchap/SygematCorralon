import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Icono de papelera de una fila de rejilla (BAJ, 16 px): 32 x 25, mas opaco al pasar el raton y atenuado si esta deshabilitado.
AbstractButton {
    id: bb
    implicitWidth: 32; implicitHeight: 25
    hoverEnabled: true
    contentItem: Icono { nombre: "BAJ"; reserva: "🗑"; lado: 16; opacity: bb.enabled ? (bb.hovered ? 1 : 0.8) : 0.35 }
    background: Item {}
}
