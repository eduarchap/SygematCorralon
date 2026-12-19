import QtQuick
import QtQuick.Controls.Basic

// .vr-btn: botón rectangular. variante: "primary" (naranja), "go" (verde),
// "ghost" (borde). grande / chico cambian el tamaño.
Button {
    id: b
    property string variante: "primary"
    property bool grande: false
    property bool chico: false
    Tema { id: t }
    opacity: enabled ? 1 : 0.4
    font.family: t.fuente
    font.bold: true
    font.pixelSize: grande ? 15 : chico ? 12 : 14
    leftPadding: grande ? 22 : chico ? 10 : 16
    rightPadding: leftPadding
    topPadding: grande ? 12 : chico ? 5 : 9
    bottomPadding: topPadding
    hoverEnabled: true

    contentItem: Text {
        text: b.text
        font: b.font
        color: b.variante === "ghost" ? t.ink2 : t.white
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    background: Rectangle {
        radius: 8
        color: b.variante === "go" ? t.green
             : b.variante === "ghost" ? (b.hovered && b.enabled ? t.line3 : "transparent")
             : (b.hovered && b.enabled ? t.brand2 : t.brand)
        border.width: b.variante === "ghost" ? 1 : 0
        border.color: t.line
        Rectangle {   // anillo de foco para el teclado
            anchors.fill: parent
            anchors.margins: -2
            radius: 10
            color: "transparent"
            border.width: b.visualFocus ? 2 : 0
            border.color: t.blue
        }
    }
}
