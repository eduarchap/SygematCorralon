import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Minidialogo dentro del propio QML (edicion / confirmacion): velo oscuro que bloquea lo de abajo y tarjeta blanca centrada
// con el titulo y los hijos en columna. Cubre al padre (anchors.fill) y arranca oculto: se abre con visible = true.
Item {
    id: md
    property string titulo: ""
    property int anchoMax: 400
    default property alias contenido: cuerpo.data
    anchors.fill: parent
    visible: false
    z: 10
    Rectangle { anchors.fill: parent; color: "#66000000" }
    MouseArea { anchors.fill: parent; hoverEnabled: true; onWheel: function (w) { w.accepted = true } }   // bloquea lo de abajo
    Rectangle {
        anchors.centerIn: parent
        width: Math.min(parent.width - 40, md.anchoMax); height: cuerpo.implicitHeight + 40
        radius: 10; color: T.blanco; border.color: T.borde
        ColumnLayout {
            id: cuerpo
            anchors.fill: parent; anchors.margins: 20
            spacing: 12
            Label { text: md.titulo; font.pixelSize: 16; font.bold: true; color: T.negro }
        }
    }
}
