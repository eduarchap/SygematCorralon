import QtQuick
import QtQuick.Layouts

// Banner de aviso (.vr-fa-banner / .vr-banner): texto sobre fondo de color.
Rectangle {
    id: raiz
    property alias texto: txt.text
    property bool enriquecido: false
    property color colorTexto: "#8a5b06"
    property color colorFondo: Qt.rgba(224 / 255, 137 / 255, 11 / 255, 0.12)
    property bool negrita: false
    Layout.fillWidth: true
    radius: 8
    color: colorFondo
    implicitHeight: txt.implicitHeight + 20
    Etq {
        id: txt
        x: 14
        y: 10
        width: raiz.width - 28
        wrapMode: Text.WordWrap
        textFormat: raiz.enriquecido ? Text.RichText : Text.PlainText
        tam: 13
        negrita: raiz.negrita
        color: raiz.colorTexto
    }
}
