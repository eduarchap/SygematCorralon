import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
import "Puente.js" as P

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Imagen de la cache de la app con texto de reserva
Item {
    property string nombre
    property string reserva: ""
    property int lado: 16
    implicitWidth: img.status === Image.Ready ? img.implicitWidth : lado
    implicitHeight: lado
    Image { id: img; anchors.centerIn: parent; source: P.ico(typeof theRoot !== 'undefined' ? theRoot : null, parent.nombre); fillMode: Image.PreserveAspectFit
            sourceSize.height: parent.lado }
    Label { visible: img.status !== Image.Ready; anchors.centerIn: parent; text: parent.reserva; color: T.texto }
}
