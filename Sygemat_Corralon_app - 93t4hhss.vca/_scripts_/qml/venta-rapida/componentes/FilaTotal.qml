import QtQuick
import QtQuick.Layouts

// Renglón "etiqueta ........ importe" de los bloques de totales.
RowLayout {
    id: raiz
    property string etiqueta: ""
    property string importe: ""
    property int tam: 13
    property bool negrita: false
    property color colorImporte: "#3A3C3E"
    property color colorEtiqueta: "#4B4E50"
    Layout.fillWidth: true
    Etq { Layout.fillWidth: true; text: raiz.etiqueta; tam: raiz.tam; negrita: raiz.negrita; color: raiz.colorEtiqueta }
    Etq { text: raiz.importe; tam: raiz.tam; negrita: true; color: raiz.colorImporte }
}
