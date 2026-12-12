import QtQuick
import QtQuick.Controls.Basic

// Botón en forma de píldora (.vr-refresh, .vr-test-toggle, .vr-aviso-viejo button).
Button {
    id: b
    property color fondo: "#FFFFFF"
    property color fondoHover: "#eaf3fb"
    property color borde: "#E8EEF4"
    property color colorTexto: "#2F76A6"
    property int tam: 12
    property string ayuda: ""
    ToolTip.visible: hovered && ayuda !== ""
    ToolTip.delay: 500
    ToolTip.text: ayuda
    Tema { id: t }
    font.family: t.fuente
    font.bold: true
    font.pixelSize: tam
    leftPadding: 12
    rightPadding: 12
    topPadding: 5
    bottomPadding: 5
    hoverEnabled: true
    contentItem: Text {
        text: b.text
        font: b.font
        color: b.enabled ? b.colorTexto : t.muted
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    background: Rectangle {
        radius: height / 2
        color: b.hovered && b.enabled ? b.fondoHover : b.fondo
        border.width: 1
        border.color: b.visualFocus ? t.blue : b.borde
    }
}
