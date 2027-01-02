import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Campo de solo lectura = QLineEdit:!enabled
Rectangle {
    property string texto
    property bool fuerte: false
    property int alinear: Text.AlignLeft
    implicitHeight: 32; implicitWidth: 120
    radius: 5; color: T.bgn2
    border.color: T.borde; border.width: 1
    Label {
        anchors.fill: parent; anchors.leftMargin: 7; anchors.rightMargin: 7
        verticalAlignment: Text.AlignVCenter; horizontalAlignment: parent.alinear
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11
        text: parent.texto
        color: parent.fuerte ? T.texto : T.textoRO; elide: Text.ElideRight
        font.bold: parent.fuerte
    }
}
