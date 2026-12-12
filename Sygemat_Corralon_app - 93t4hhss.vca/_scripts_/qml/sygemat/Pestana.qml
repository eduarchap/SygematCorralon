import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Pestanas del separador SEP: la elegida blanca con radio 10 arriba y texto negro; las otras sin fondo, texto gris-40
TabButton {
    id: pst
    implicitHeight: 25
    leftPadding: 27; rightPadding: 27
    width: visible ? implicitWidth : 0
    font.pixelSize: 14
    contentItem: Label {
        text: pst.text
        color: pst.checked ? T.negro : (pst.hovered ? T.texto : T.suave)
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
    }
    background: Item {
        Rectangle { visible: pst.checked; anchors.fill: parent; radius: 10; color: T.blanco }
        Rectangle { visible: pst.checked; anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 10; color: T.blanco }
        Rectangle { visible: pst.hovered && !pst.checked; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; height: 1; color: T.resalto }
    }
}
