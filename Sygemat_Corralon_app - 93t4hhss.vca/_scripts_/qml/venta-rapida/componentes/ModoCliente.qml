import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// .vr-cmode: tarjeta de elección del tipo de comprobante / cliente.
Button {
    id: b
    property string icono: ""
    property string titulo: ""
    property string subtitulo: ""
    property bool activo: false
    signal navegar(int dir)
    Tema { id: t }
    hoverEnabled: true
    padding: 14
    Layout.fillWidth: true
    Layout.minimumWidth: 180

    Keys.onPressed: function (e) {
        var dir = (e.key === Qt.Key_Right || e.key === Qt.Key_Down) ? 1 : (e.key === Qt.Key_Left || e.key === Qt.Key_Up) ? -1 : 0
        if (dir !== 0) { e.accepted = true; b.navegar(dir) }
    }

    contentItem: RowLayout {
        spacing: 10
        Etq { Layout.alignment: Qt.AlignTop; text: b.icono; tam: 20 }
        ColumnLayout {
            spacing: 2
            Etq { text: b.titulo; tam: 14; negrita: true }
            Etq { text: b.subtitulo; tam: 12; color: t.muted }
        }
    }
    background: Rectangle {
        radius: 10
        color: b.activo ? t.brandSoft : t.white
        border.width: 2
        border.color: b.activo ? t.brand : (b.visualFocus ? t.blue : t.line)
    }
}
