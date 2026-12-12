import QtQuick
import QtQuick.Controls.Basic

// Componente de la librería compartida qml/sygemat/ (sonda Fase 0).
// Si la ficha lo puede cargar desde qml/presupuesto/, la librería común funciona en el banco.
Button {
    property string texto: "Librería OK"
    text: texto
    height: 40; width: 160
    background: Rectangle { radius: 20; color: parent.hovered ? "#ef5526" : "#ef6933" }
    contentItem: Text { text: parent.text; color: "white"; font.family: "Arial"; font.pixelSize: 14
                        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
}
