import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// QHeaderView::section
Label {
    color: T.suave; font.pixelSize: 12
    leftPadding: 2; rightPadding: 2
    elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter
    Layout.fillHeight: true
}
