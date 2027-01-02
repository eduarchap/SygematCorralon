import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Linea de estado de un dialogo («Listo.», «Guardando…»): gris suave, 12 px; en rojo si error = true.
// Para que ocupe el sobrante de la fila: Layout.fillWidth: true en la pantalla.
Label {
    property bool error: false
    color: error ? T.peligro : T.suave; font.pixelSize: 12
    elide: Text.ElideRight
}
