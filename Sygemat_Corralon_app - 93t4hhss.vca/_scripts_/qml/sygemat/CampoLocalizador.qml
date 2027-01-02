import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
import "Puente.js" as P
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Campo con localizador nativo: muestra el nombre (o el texto vacio), lupa para elegir y cruz para quitar.
// Senales: elegir() (clic, Enter, espacio) y quitar() (cruz o Supr).
Rectangle {
    id: cl
    property string texto: ""
    property string vacio: ""
    signal elegir()
    signal quitar()
    implicitHeight: T.altoCampo
    radius: T.radioCampo
    color: T.blanco
    border.width: 1
    border.color: zona.containsMouse || cl.activeFocus ? T.foco : T.borde
    activeFocusOnTab: true
    Keys.onReturnPressed: elegir()
    Keys.onSpacePressed: elegir()
    Keys.onDeletePressed: quitar()
    MouseArea { id: zona; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { cl.forceActiveFocus(); cl.elegir() } }
    RowLayout {
        anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 6; spacing: 4
        Label { Layout.fillWidth: true; text: cl.texto !== "" ? cl.texto : cl.vacio; elide: Text.ElideRight
                color: cl.texto !== "" ? T.textoEdit : T.suave; font.pixelSize: T.fuente }
        Label {   // quitar
            visible: cl.texto !== ""; text: "✕"; color: T.suave; font.pixelSize: 12
            Layout.preferredWidth: 18; horizontalAlignment: Text.AlignHCenter
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: cl.quitar() }
        }
        Image { source: P.dibujo("BUS", "93t4hhss.vca"); sourceSize.height: 16; fillMode: Image.PreserveAspectFit
                Layout.preferredWidth: 18; Layout.preferredHeight: 16 }
    }
}
