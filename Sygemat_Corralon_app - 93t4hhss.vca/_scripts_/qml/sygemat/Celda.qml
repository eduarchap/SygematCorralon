import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Celda de la rejilla: icono (16 px como maximo, tamano natural si es menor) y texto a la izquierda
Item {
    property string texto
    property string icono: ""
    property color color: T.texto
    property bool derecha: false
    property bool centro: false
    Layout.fillHeight: true
    clip: true
    Image {
        id: imgCelda
        visible: parent.icono !== ""
        source: parent.icono
        x: 3; anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 16); height: Math.min(implicitHeight, 16)
        fillMode: Image.PreserveAspectFit; smooth: true
    }
    Label {
        anchors.fill: parent
        leftPadding: imgCelda.visible ? imgCelda.x + imgCelda.width + 4 : 2
        rightPadding: 2
        verticalAlignment: Text.AlignVCenter
        horizontalAlignment: parent.derecha ? Text.AlignRight : (parent.centro ? Text.AlignHCenter : Text.AlignLeft)
        text: parent.texto; color: parent.color
        elide: Text.ElideRight
    }
}
