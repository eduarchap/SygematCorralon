import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// details.debug: "Ver JSON generado (solo para pruebas)". No forma parte del contrato.
ColumnLayout {
    id: raiz
    property var salida: null
    property bool abierto: false
    Tema { id: t }
    spacing: 6
    Button {
        padding: 0
        background: Item {}
        contentItem: Etq { text: (raiz.abierto ? "▾ " : "▸ ") + "Ver JSON generado (solo para pruebas)"; tam: 12; color: t.muted }
        onClicked: raiz.abierto = !raiz.abierto
    }
    Rectangle {
        visible: raiz.abierto
        Layout.fillWidth: true
        Layout.preferredHeight: 220
        radius: 8
        color: "#0b1020"
        clip: true
        Flickable {
            anchors.fill: parent
            anchors.margins: 12
            contentWidth: txt.implicitWidth
            contentHeight: txt.implicitHeight
            clip: true
            ScrollBar.vertical: ScrollBar {}
            Text {
                id: txt
                font.family: "Consolas"
                font.pixelSize: 11
                color: "#c9d1d9"
                text: raiz.salida ? JSON.stringify(raiz.salida, null, 2) : "(todavía no se finalizó ninguna venta)"
            }
        }
    }
}
