import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../logica.js" as L

// .vr-stepqty: [–] cantidad [+]. La cantidad escrita a mano se confirma al
// salir del campo o con Enter (evento "change" del HTML).
RowLayout {
    id: raiz
    property real cantidad: 1
    property real coeficiente: 0
    property int anchoCampo: 80
    signal menos()
    signal mas()
    signal escrita(string texto)
    spacing: 4
    Tema { id: t }

    component BotonPaso: Button {
        id: bp
        implicitWidth: 22
        implicitHeight: 22
        padding: 0
        font.family: t.fuente
        font.pixelSize: 14
        font.bold: true
        hoverEnabled: true
        contentItem: Text {
            text: bp.text
            font: bp.font
            color: t.ink
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle {
            radius: 6
            color: bp.hovered ? t.line3 : t.white
            border.width: 1
            border.color: bp.visualFocus ? t.blue : t.line
        }
    }

    BotonPaso { text: "–"; onClicked: raiz.menos() }
    CampoTexto {
        id: campo
        Layout.preferredWidth: raiz.anchoCampo
        Layout.preferredHeight: 26
        cantidad: true
        seleccionarAlEnfocar: true
        topPadding: 3
        bottomPadding: 3
        leftPadding: 4
        rightPadding: 4
        font.pixelSize: 13
        valor: L.formatCantidad(raiz.cantidad)
        onEditingFinished: {
            if (text !== valor) raiz.escrita(text)
            text = valor          // si no cambió nada, vuelve a mostrar el valor real
        }
    }
    BotonPaso { text: "+"; onClicked: raiz.mas() }
}
