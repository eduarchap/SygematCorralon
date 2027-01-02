import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../logica.js" as L

// .vr-cl: una línea del carrito lateral (paso Artículos).
Rectangle {
    id: raiz
    property var it
    signal quitar()
    signal menos()
    signal mas()
    signal escrita(string texto)
    Tema { id: t }
    readonly property bool sinStock: it.cantidad > it.stock
    color: sinStock ? t.redBg : "transparent"
    implicitHeight: col.implicitHeight + 20

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: t.line2 }

    Button {   // ✕
        anchors.top: parent.top
        anchors.topMargin: 6
        anchors.right: parent.right
        width: 22
        height: 22
        padding: 0
        contentItem: Text { text: "✕"; font.pixelSize: 12; color: t.muted; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        background: Item {}
        onClicked: raiz.quitar()
    }
    ColumnLayout {
        id: col
        x: 4
        y: 10
        width: parent.width - 8
        spacing: 0
        Etq { Layout.fillWidth: true; Layout.rightMargin: 16; text: it.descripcion; tam: 13; negrita: true; wrapMode: Text.WordWrap }
        RowLayout {
            Layout.fillWidth: true
            Layout.topMargin: 5
            spacing: 6
            CantidadStepper {
                cantidad: it.cantidad
                coeficiente: it.coeficiente
                onMenos: raiz.menos()
                onMas: raiz.mas()
                onEscrita: function (txt) { raiz.escrita(txt) }
            }
            Etq {
                Layout.fillWidth: true
                text: it.unidadMedida + " × " + L.money(it.precioUnitario) + L.textoCoeficiente(it.coeficiente, it.unidadMedida)
                tam: 12
                color: t.muted
                wrapMode: Text.WordWrap
            }
            Etq { text: L.money(it.subtotalConIva); tam: 13 }
        }
        Etq {
            visible: raiz.sinStock
            Layout.fillWidth: true
            Layout.topMargin: 4
            text: "⚠ Sin stock suficiente (disp. " + L.formatCantidad(it.stock) + " " + it.unidadMedida + ")"
            tam: 11; negrita: true; color: t.red; wrapMode: Text.WordWrap
        }
        Etq {
            visible: it.precioAnterior != null
            Layout.fillWidth: true
            Layout.topMargin: 4
            text: "Precio actualizado (antes " + L.money(it.precioAnterior) + ")"
            tam: 11; negrita: true; color: t.amberInk; wrapMode: Text.WordWrap
        }
    }
}
