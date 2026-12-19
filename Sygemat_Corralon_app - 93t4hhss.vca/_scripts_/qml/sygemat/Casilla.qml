import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
import "Puente.js" as P

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
Item {
    property bool marcada: false
    signal alternada()
    implicitWidth: T.anchoCabVert; implicitHeight: 32
    Image {
        id: imgChk
        anchors.centerIn: parent
        source: P.ico(typeof theRoot !== 'undefined' ? theRoot : null, parent.marcada ? "CHK_ON" : "CHK_OFF")
        // CHK_ON/OFF.png miden 40x40 con el cuadro (18 px) centrado: el QSS nativo los dibuja a tamano natural.
        // A 20x20 el cuadro quedaba de 9 px (ola 3b).
        width: 40; height: 40; sourceSize.width: 40; sourceSize.height: 40
        smooth: true
    }
    Rectangle {   // reserva si el PNG no esta en la cache
        visible: imgChk.status !== Image.Ready
        anchors.centerIn: parent; width: 18; height: 18; radius: 3
        color: parent.marcada ? T.foco : T.blanco
        border.color: parent.marcada ? T.foco : T.suave; border.width: 1
        Label { anchors.centerIn: parent; text: "✓"; visible: parent.parent.marcada; color: T.blanco; font.pixelSize: 13; font.bold: true }
    }
    MouseArea { anchors.fill: parent; onClicked: parent.alternada() }
}
