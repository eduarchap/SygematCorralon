import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Titulo de columna de una rejilla hecha a mano (rejilla de 26 px). Para la flecha de orden se agrega al texto («  ▾»).
Label {
    color: T.suave; font.pixelSize: 12; elide: Text.ElideRight
    verticalAlignment: Text.AlignVCenter; Layout.fillHeight: true
}
