import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
ColumnLayout {
    property bool bloqueado: false   // la pantalla lo enlaza a su estado (solo lectura / ocupado)
    property string etiqueta
    property alias text: area.text
    property bool cambiado: false
    spacing: 6
    Label { text: etiqueta; color: T.suave; font.pixelSize: 12; Layout.leftMargin: 10 }
    ScrollView {
        Layout.fillWidth: true; Layout.fillHeight: true
        TextArea {
            id: area
            enabled: !bloqueado
            wrapMode: TextArea.Wrap
            color: enabled ? T.textoEdit : T.textoRO
            font.pixelSize: 14
            background: Rectangle {
                radius: 5
                color: area.enabled ? T.blanco : T.bgn2
                border.width: 1
                border.color: area.activeFocus ? T.foco : T.borde
            }
        }
    }
}
