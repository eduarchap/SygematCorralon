import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../logica.js" as L

// .vr-stepper: Cliente · Artículos · Carrito. Se puede volver a un paso ya hecho.
RowLayout {
    id: raiz
    property var app
    readonly property int indice: {
        for (var i = 0; i < L.STEPS.length; i++) if (L.STEPS[i][0] === app.paso) return i
        return -1
    }
    spacing: 0
    Tema { id: t }

    Repeater {
        model: L.STEPS.length
        delegate: RowLayout {
            id: paso
            readonly property bool hecho: index < raiz.indice
            readonly property bool actual: index === raiz.indice
            spacing: 6
            Button {
                id: btn
                enabled: paso.hecho || paso.actual
                hoverEnabled: true
                leftPadding: 10
                rightPadding: 10
                topPadding: 4
                bottomPadding: 4
                onClicked: if (paso.hecho) raiz.app.irAPaso(L.STEPS[index][0])
                background: Rectangle { radius: height / 2; color: "transparent"; border.width: btn.visualFocus ? 1 : 0; border.color: t.blue }
                contentItem: RowLayout {
                    spacing: 6
                    Rectangle {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20
                        radius: 10
                        color: paso.hecho ? t.green : paso.actual ? t.brand : t.line
                        Etq {
                            anchors.centerIn: parent
                            text: paso.hecho ? "✓" : String(L.STEPS[index][1])
                            tam: 11
                            negrita: true
                            color: paso.hecho || paso.actual ? t.white : t.muted2
                        }
                    }
                    Etq {
                        text: L.STEPS[index][2]
                        tam: 13
                        negrita: true
                        color: paso.actual ? t.brand2 : paso.hecho ? t.ink2 : t.muted2
                    }
                }
            }
            Rectangle {
                visible: index < L.STEPS.length - 1
                Layout.preferredWidth: 28
                Layout.preferredHeight: 2
                color: paso.hecho ? t.green : t.line
            }
        }
    }
}
