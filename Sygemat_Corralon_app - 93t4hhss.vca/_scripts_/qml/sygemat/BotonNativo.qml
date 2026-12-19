import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// QPushButton de la barra (BTN_SUP, BTN_ANA_PRE, BTN_CNF, BTN_GRB, BTN_SAL, BTN_OPC):
// 40 px, radio 20, blanco con borde gris-30, icono a la izquierda; cada uno con su color al pasar el raton
Button {
    id: bn
    property string icono: ""          // PNG normal
    property string iconoHover: ""     // PNG al pasar el raton
    property string reserva: ""
    property color hoverFondo: T.blanco
    property color hoverTexto: T.negro
    property color hoverBorde: T.borde
    property int hoverBordeAncho: 1
    property bool flechaDerecha: false // BTN_OPC: ABA_OPC.png a la derecha
    property string aviso: ""
    property bool compacto: false      // ventana angosta (< 1260): botones 16 px mas estrechos
    implicitWidth: (flechaDerecha ? 136 : 124) - (compacto ? 16 : 0)
    implicitHeight: 40
    hoverEnabled: true
    ToolTip.visible: aviso !== "" && hovered
    ToolTip.text: aviso
    readonly property bool resaltado: hovered && enabled
    contentItem: Item {
        Icono {
            visible: !bn.flechaDerecha && bn.icono !== ""
            anchors.left: parent.left; anchors.leftMargin: -10; anchors.verticalCenter: parent.verticalCenter
            nombre: bn.resaltado && bn.iconoHover !== "" ? bn.iconoHover : bn.icono
            reserva: bn.reserva; lado: 16
            opacity: bn.enabled ? 1 : 0.4
        }
        Label {
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: bn.flechaDerecha ? -8 : 5
            text: bn.text; font.pixelSize: 14
            color: !bn.enabled ? T.suave : (bn.resaltado ? bn.hoverTexto : T.negro)
        }
        Icono {
            visible: bn.flechaDerecha
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            nombre: bn.resaltado ? "ABA_OPC_HOV" : "ABA_OPC"; reserva: "⌄"; lado: 21
        }
    }
    leftPadding: 10; rightPadding: 10
    background: Rectangle {
        radius: 20
        color: bn.resaltado ? bn.hoverFondo : T.blanco
        border.width: bn.resaltado ? bn.hoverBordeAncho : 1
        border.color: bn.resaltado ? bn.hoverBorde : T.borde
    }
}
