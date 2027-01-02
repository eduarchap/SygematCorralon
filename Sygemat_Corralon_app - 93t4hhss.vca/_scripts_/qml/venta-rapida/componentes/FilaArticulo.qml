import QtQuick
import QtQuick.Layouts
import "../logica.js" as L

// .vr-res: un resultado del buscador de artículos.
Rectangle {
    id: raiz
    property var articulo
    property real enCarrito: 0        // cantidad ya cargada en el carrito (0 = no está)
    property bool resaltada: false
    signal agregar()
    signal pasoPorEncima()
    Tema { id: t }
    implicitHeight: 48
    radius: 10
    color: resaltada ? t.brandSoft : t.white
    border.width: 1
    border.color: resaltada ? t.brand : t.line

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: raiz.pasoPorEncima()
        onClicked: raiz.agregar()
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        spacing: 12
        Etq { Layout.preferredWidth: 96; text: articulo.ref; tam: 11; negrita: true; color: t.muted2; elide: Text.ElideRight }
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Etq { text: articulo.descripcion; tam: 14; elide: Text.ElideRight; Layout.maximumWidth: 400 }
            Etq { visible: raiz.enCarrito > 0; text: "en carrito · " + L.formatCantidad(raiz.enCarrito); tam: 11; negrita: true; color: t.green }
            Item { Layout.fillWidth: true }
        }
        Etq {
            Layout.preferredWidth: 90
            textFormat: Text.RichText
            text: L.formatCantidad(articulo.stock) + " <font color='#65696C'>" + articulo.unidadMedida + "</font>"
            tam: 12
            negrita: articulo.stock <= 50
            color: articulo.stock <= 50 ? t.amber : t.muted
        }
        Etq { Layout.preferredWidth: 90; text: L.money(articulo.precio); tam: 13; negrita: true; horizontalAlignment: Text.AlignRight }
        Rectangle {   // botón "+" redondo
            Layout.preferredWidth: 26
            Layout.preferredHeight: 26
            radius: 13
            color: raiz.resaltada ? t.brand2 : t.brand
            Rectangle { anchors.centerIn: parent; width: 12; height: 2; radius: 1; color: t.white }
            Rectangle { anchors.centerIn: parent; width: 2; height: 12; radius: 1; color: t.white }
        }
    }
}
