import QtQuick

// Texto con la tipografía y los colores de Venta Rápida.
Text {
    property int tam: 14
    property bool negrita: false
    Tema { id: t }
    font.family: t.fuente
    font.pixelSize: tam
    font.bold: negrita
    color: t.ink
    textFormat: Text.PlainText
}
