import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Etiqueta con forma de píldora (chip TEST, forma de pago, lista de precios, FACT. A/B).
Rectangle {
    id: raiz
    property alias texto: txt.text
    property color colorTexto: "#8a5b06"
    property color colorFondo: "transparent"
    property color colorBorde: "transparent"
    property int tam: 12
    property int relleno: 10
    property int radioFijo: -1
    property string ayuda: ""
    HoverHandler { id: encima }
    ToolTip.visible: encima.hovered && ayuda !== ""
    ToolTip.delay: 500
    ToolTip.text: ayuda
    Tema { id: t }
    color: colorFondo
    border.width: colorBorde.a > 0 ? 1 : 0
    border.color: colorBorde
    radius: radioFijo >= 0 ? radioFijo : height / 2
    implicitWidth: txt.implicitWidth + relleno * 2
    implicitHeight: txt.implicitHeight + 8
    Etq {
        id: txt
        anchors.centerIn: parent
        tam: raiz.tam
        negrita: true
        color: raiz.colorTexto
    }
}
