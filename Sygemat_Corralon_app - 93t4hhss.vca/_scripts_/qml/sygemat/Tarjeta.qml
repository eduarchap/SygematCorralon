import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Tarjeta: caja blanca con borde fino y titulo; los hijos van a su columna
Rectangle {
    id: tj
    property string titulo: ""
    default property alias contenido: cuerpo.data
    color: T.blanco; radius: 8; border.color: T.borde; border.width: 1
    implicitHeight: cuerpo.implicitHeight + (titulo !== "" ? 36 : 0) + 28
    Label { visible: tj.titulo !== ""; x: 14; y: 11; text: tj.titulo; font.bold: true; font.pixelSize: 13; color: T.texto }
    ColumnLayout {
        id: cuerpo
        anchors.fill: parent; anchors.margins: 14; anchors.topMargin: tj.titulo !== "" ? 40 : 14
        spacing: 8
    }
}
