import QtQuick
import QtQuick.Layouts

// .vr-cli-row: un cliente en los resultados de búsqueda.
Rectangle {
    id: raiz
    property var cliente
    property bool resaltada: false
    signal elegir()
    signal pasoPorEncima()
    Tema { id: t }
    implicitHeight: 54
    color: resaltada ? t.brandSoft : t.white
    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: t.line2 }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onEntered: raiz.pasoPorEncima()
        onClicked: raiz.elegir()
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 12
        spacing: 10
        Avatar { nombre: cliente.nombre }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Etq { text: cliente.nombre; tam: 13; negrita: true; elide: Text.ElideRight; Layout.fillWidth: true }
            Etq { text: cliente.condicionIva + " · " + cliente.listaPrecio; tam: 12; color: t.muted; elide: Text.ElideRight; Layout.fillWidth: true }
        }
        Etq { text: cliente.documento; tam: 12; color: t.muted }
    }
}
