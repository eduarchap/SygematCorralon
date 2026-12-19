import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Campo de solo lectura con fondo blanco y texto de 14 px (los de «Analizar», que se ven como campos del nativo).
// Distinto de Lectura (fondo gris BGN2) y de Dato (rotulo + valor sin caja).
Rectangle {
    property string texto
    implicitHeight: 32; implicitWidth: 120
    radius: 5; color: T.blanco; border.color: T.borde; border.width: 1
    Label {
        anchors.fill: parent; anchors.leftMargin: 7; anchors.rightMargin: 7
        verticalAlignment: Text.AlignVCenter
        text: parent.texto; color: T.textoEdit; font.pixelSize: T.fuente
        fontSizeMode: Text.HorizontalFit; minimumPixelSize: 11; elide: Text.ElideRight
    }
}
