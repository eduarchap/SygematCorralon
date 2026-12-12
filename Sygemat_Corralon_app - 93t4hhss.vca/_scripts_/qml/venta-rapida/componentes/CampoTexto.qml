import QtQuick
import QtQuick.Controls.Basic
import "../logica.js" as L

// Campo de texto con el estilo de Venta Rápida. El texto sale de "valor" y
// cada edición del usuario se avisa con "editado(nuevo)"; el dueño actualiza
// "valor" (puede normalizarlo, ej. el CUIT con guiones) y el campo lo refleja.
// cantidad: true -> va poniendo los puntos de miles mientras se tipea.
TextField {
    id: c
    property string valor: ""
    property bool cantidad: false
    property bool seleccionarAlEnfocar: false
    property bool grande: false
    property bool alDerecha: false
    signal editado(string nuevo)
    Tema { id: t }

    font.family: t.fuente
    font.pixelSize: grande ? 15 : 14
    color: readOnly ? t.ink3 : t.ink
    placeholderTextColor: t.muted
    selectByMouse: true
    horizontalAlignment: alDerecha ? TextInput.AlignRight : (cantidad ? TextInput.AlignHCenter : TextInput.AlignLeft)
    leftPadding: 12
    rightPadding: 12
    topPadding: grande ? 12 : 9
    bottomPadding: topPadding

    Binding { target: c; property: "text"; value: c.valor }

    onTextEdited: {
        if (cantidad) {
            var r = L.reformatearTextoCantidad(text, cursorPosition)
            text = r.texto
            cursorPosition = r.cursor
            editado(text)
        } else {
            editado(text)
            text = valor
            cursorPosition = text.length
        }
    }
    onActiveFocusChanged: if (activeFocus && seleccionarAlEnfocar) selectAll()

    background: Rectangle {
        radius: 8
        color: c.readOnly ? t.line3 : t.white
        border.width: 1
        border.color: c.activeFocus ? t.brand : t.line
    }
}
