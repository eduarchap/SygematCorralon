import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// QMenu: blanco, borde gris-30, radio 5, padding 10, item elegido azul-40
Menu {
    padding: 10
    background: Rectangle { implicitWidth: 200; radius: 5; color: T.blanco; border.color: T.borde; border.width: 1 }
    delegate: MenuItem {
        id: mi
        implicitHeight: 30
        contentItem: Label { text: mi.text; leftPadding: 8; color: mi.enabled ? T.texto : T.suave; font.pixelSize: 14; verticalAlignment: Text.AlignVCenter }
        background: Rectangle { color: mi.highlighted ? T.azul40 : "transparent"; radius: 3 }
    }
}
