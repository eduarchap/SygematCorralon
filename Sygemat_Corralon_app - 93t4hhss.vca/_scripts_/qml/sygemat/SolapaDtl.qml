import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Solapa chica del separador de detalle (QTabWidget#SEP_DTL): 156 x 25, radio 5, azul-40 la elegida, BGN3 las otras.
TabButton {
    id: sd
    implicitHeight: 25; implicitWidth: 156; width: 156
    font.pixelSize: 12
    contentItem: Label { text: sd.text; font.pixelSize: 12; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                         color: sd.checked ? T.negro : (sd.hovered ? T.texto : T.suave) }
    background: Rectangle { radius: 5; color: sd.checked ? T.azul40 : T.fondo }
}
