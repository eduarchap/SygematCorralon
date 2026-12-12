import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
RadioButton {
    id: rb
    padding: 0; spacing: 6
    font.pixelSize: 14
    indicator: Rectangle {
        implicitWidth: 14; implicitHeight: 14; radius: 7
        x: rb.leftPadding; anchors.verticalCenter: parent.verticalCenter
        color: T.blanco; border.color: T.suave; border.width: 1
        Rectangle { visible: rb.checked; anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: T.texto }
    }
    contentItem: Label { text: rb.text; leftPadding: rb.indicator.width + rb.spacing; color: T.texto; verticalAlignment: Text.AlignVCenter }
}
