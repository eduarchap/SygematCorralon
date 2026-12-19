import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
CheckBox {
    id: chq
    property bool estado: false
    checkable: false; checked: estado
    implicitHeight: 24; implicitWidth: (text === "" ? 20 : 28 + implicitContentWidth)
    // CHK_ON/OFF.png: 40x40 con el cuadro de 18 px centrado; se dibujan a tamano natural como el QSS (ola 3b).
    // El cuadro visible queda en x = leftPadding (el PNG se corre 11 px a la izquierda).
    indicator: Icono { nombre: chq.checked ? "CHK_ON" : "CHK_OFF"; reserva: chq.checked ? "☑" : "☐"; lado: 40
                       x: chq.leftPadding - 11; anchors.verticalCenter: parent.verticalCenter; opacity: chq.enabled ? 1 : 0.5 }
    contentItem: Label { text: chq.text; leftPadding: text === "" ? 0 : 28; color: T.texto; verticalAlignment: Text.AlignVCenter }
}
