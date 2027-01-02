import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
import "Puente.js" as P

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Flecha de los desplegables (ABA.png de la app; si no esta en cache, un chevron dibujado)
Item {
    implicitWidth: 12; implicitHeight: 8
    Image { id: imgFl; anchors.centerIn: parent; source: P.ico(typeof theRoot !== 'undefined' ? theRoot : null, "ABA"); sourceSize.width: 12; sourceSize.height: 8 }
    Label { visible: imgFl.status !== Image.Ready; anchors.centerIn: parent; text: "⌄"; color: T.texto; font.pixelSize: 14 }
}
