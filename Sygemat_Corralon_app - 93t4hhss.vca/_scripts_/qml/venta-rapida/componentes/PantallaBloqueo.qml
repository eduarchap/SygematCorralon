import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Pantalla de bloqueo "Falta configurar Venta Rápida" (.vr-config-falta).
Flickable {
    id: raiz
    property var app
    Tema { id: t }
    clip: true
    contentWidth: width
    contentHeight: tarjeta.y + tarjeta.height + 40
    ScrollBar.vertical: ScrollBar {}

    Tarjeta {
        id: tarjeta
        y: 40
        width: Math.min(520, raiz.width - 44)
        x: (raiz.width - width) / 2
        relleno: 22

        Etq {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "⚠ Falta configurar Venta Rápida"
            tam: 17
            negrita: true
            color: t.amberInk
        }
        Etq {
            Layout.fillWidth: true
            Layout.topMargin: 8
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            tam: 13
            color: t.ink2
            text: app.datos.configuracionLeida
                ? "Para poder vender falta configurar:"
                : "No se pudo leer la configuración (JSON_CFG). Sin configuración no se puede usar Venta Rápida."
        }
        Column {
            visible: app.datos.configuracionLeida
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 16
            spacing: 4
            Repeater {
                model: app.datos.configFaltante
                delegate: Etq { text: "•  " + modelData.nombre; tam: 13; negrita: true }
            }
        }
        Boton {
            visible: app.datos.esSupervisor
            Layout.alignment: Qt.AlignHCenter
            Layout.topMargin: 18
            text: "⚙ Configurar"
            grande: true
            onClicked: app.pedirConfigurar()
        }
        Etq {
            visible: !app.datos.esSupervisor
            Layout.fillWidth: true
            Layout.topMargin: 16
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            tam: 13
            color: t.muted
            text: "Pedile a un supervisor que la configure y volvé a abrir Venta Rápida."
        }
    }
}
