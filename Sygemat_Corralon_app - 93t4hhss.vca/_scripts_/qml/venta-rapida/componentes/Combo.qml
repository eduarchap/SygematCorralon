import QtQuick
import QtQuick.Controls.Basic

// Combo con el estilo de Venta Rápida. opciones: [{ valor, texto, habilitado }].
// valorActual: valor elegido ("" = ninguno). elegido(valor) al elegir.
ComboBox {
    id: c
    property var opciones: []
    property string valorActual: ""
    property bool destacado: false
    signal elegido(string valor)
    Tema { id: t }

    function indiceDe(v) {
        for (var i = 0; i < opciones.length; i++)
            if (String(opciones[i].valor) === String(v)) return i
        return -1
    }

    model: opciones
    textRole: "texto"
    currentIndex: indiceDe(valorActual)
    font.family: t.fuente
    font.pixelSize: destacado ? 15 : 14
    font.bold: destacado
    hoverEnabled: true
    leftPadding: 12
    topPadding: destacado ? 10 : 9
    bottomPadding: topPadding
    onActivated: function (i) { elegido(String(opciones[i].valor)) }

    contentItem: Text {
        leftPadding: 0
        rightPadding: c.indicator.width + 6
        text: c.currentIndex >= 0 ? c.displayText : (c.valorActual === "" ? c.placeholder : "")
        font: c.font
        color: c.enabled ? (c.currentIndex >= 0 ? t.ink : t.muted) : t.muted
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
    property string placeholder: ""

    background: Rectangle {
        radius: 8
        color: c.enabled ? t.white : t.line3
        border.width: 1
        border.color: c.visualFocus || c.popup.visible ? t.brand : (c.destacado ? t.brandTint : t.line)
    }
    indicator: Text {
        x: c.width - width - 12
        y: (c.height - height) / 2
        text: "▾"
        font.pixelSize: 14
        color: t.muted2
    }
    delegate: ItemDelegate {
        width: c.width
        enabled: modelData.habilitado !== false
        highlighted: c.highlightedIndex === index
        contentItem: Text {
            text: modelData.texto
            font: c.font
            color: parent.enabled ? t.ink : t.muted
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
        }
        background: Rectangle { color: parent.highlighted ? t.brandSoft : t.white }
    }
    popup: Popup {
        y: c.height + 2
        width: c.width
        implicitHeight: Math.min(contentItem.implicitHeight + 2, 320)
        padding: 1
        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: c.popup.visible ? c.delegateModel : null
            currentIndex: c.highlightedIndex
        }
        background: Rectangle { radius: 8; color: t.white; border.width: 1; border.color: t.line }
    }
}
