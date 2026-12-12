import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Dato de solo lectura: Rotulo arriba y Valor abajo (verde si verde = true). Ficha de la linea (Articulo).
ColumnLayout {
    property string rotulo
    property string valor
    property bool verde: false
    spacing: 2
    Layout.fillWidth: true; Layout.preferredWidth: 150
    Rotulo { text: parent.rotulo; Layout.fillWidth: true }
    Valor { text: parent.valor; Layout.fillWidth: true; color: parent.verde ? "#0a8a44" : T.negro }
}
