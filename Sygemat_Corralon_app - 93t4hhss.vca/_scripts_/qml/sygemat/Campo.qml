import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// ---------- piezas visuales: copia del CSS de la app (css.txt + tema.txt de Velneo) ----------
// QLineEdit / VBoundFieldEdit: 32 px, radio 5, borde gris-30, foco naranja-principal, deshabilitado BGN2
TextField {
    property bool bloqueado: false   // la pantalla lo enlaza a su estado (solo lectura / ocupado)
    property bool valido: true
    property bool cambiado: false
    implicitHeight: 32
    enabled: !bloqueado
    leftPadding: 6; rightPadding: 6
    color: enabled ? T.textoEdit : T.textoRO
    selectByMouse: true
    font.pixelSize: 14
    background: Rectangle {
        radius: 5
        color: parent.enabled ? T.blanco : T.bgn2
        border.width: 1
        border.color: !parent.valido ? T.peligro : (parent.activeFocus ? T.foco : T.borde)
    }
}
