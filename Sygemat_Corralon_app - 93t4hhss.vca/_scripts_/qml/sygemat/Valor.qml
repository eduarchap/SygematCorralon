import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Valor de un dato de solo lectura (negro, 16 px), para usar bajo un Rotulo (ver Dato).
Label { color: T.negro; font.pixelSize: 16; elide: Text.ElideRight }
