import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Boton redondeado de los dialogos (Cancelar / Aceptar): 44 px de alto, radio = alto / 2, borde gris, principal = naranja.
// Para otro tamano se pisan implicitHeight / implicitWidth / leftPadding / rightPadding en la pantalla.
Button {
    id: pb
    property bool principal: false
    implicitHeight: 44
    leftPadding: 26; rightPadding: 26
    hoverEnabled: true
    contentItem: Label { text: pb.text; font.pixelSize: T.fuente; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                         color: !pb.enabled ? T.suave : (pb.principal ? T.blanco : (pb.hovered ? T.negro : T.texto)) }
    background: Rectangle {
        radius: height / 2
        color: !pb.enabled ? T.bgn2 : (pb.principal ? (pb.hovered ? T.naranja80 : T.naranja) : (pb.hovered ? T.azul40 : T.blanco))
        border.width: pb.principal ? 0 : 1; border.color: T.borde
    }
}
