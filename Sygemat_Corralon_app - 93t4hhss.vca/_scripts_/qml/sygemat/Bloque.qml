import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Bloque de un formulario: rotulo arriba y, abajo, uno o mas campos en fila (los hijos van a la fila).
// Uso: Bloque { rotulo: "Ganancia bruta"; LecturaBlanca {...}; LecturaBlanca {...} }
ColumnLayout {
    property string rotulo
    property int fuenteRotulo: T.fuente
    default property alias campos: fila.data
    spacing: 4
    Layout.fillWidth: true; Layout.preferredWidth: 300
    Rotulo { text: parent.rotulo; Layout.fillWidth: true; leftPadding: 2; font.pixelSize: parent.fuenteRotulo }
    RowLayout { id: fila; Layout.fillWidth: true; spacing: 5 }
}
