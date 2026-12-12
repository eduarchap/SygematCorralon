import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
import "Puente.js" as P

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Campo de fecha con boton de calendario (como "Con calendario" de la edicion de fecha nativa)
Campo {
    id: cf
    rightPadding: 36
    property int anio: 2026
    property int mes: 0
    readonly property var nombresMes: ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
    function hoy() { var d = new Date(); return new Date(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate(), 12, 0, 0)) }
    function abrirCal() {
        var d = P.parsearFecha(text); if (!d) d = hoy()
        anio = d.getUTCFullYear(); mes = d.getUTCMonth()
        cal.open()
    }
    function mover(n) {
        var m = mes + n
        anio += Math.floor(m / 12); mes = ((m % 12) + 12) % 12
    }
    function poner(d) { text = P.fecha(d); cal.close(); cf.forceActiveFocus(); cf.editingFinished() }
    Item {
        id: btnCal
        anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter
        width: 28; height: 26
        visible: cf.enabled
        Rectangle { anchors.fill: parent; radius: 4; color: maCal.containsMouse || cal.opened ? T.azul40 : "transparent" }
        Rectangle {   // icono de calendario dibujado
            anchors.centerIn: parent; width: 16; height: 15; radius: 2
            color: T.blanco; border.color: T.textoRO; border.width: 1
            Rectangle { x: 0; y: 0; width: parent.width; height: 5; color: T.textoRO; radius: 1 }
            Repeater {
                model: 6
                Rectangle { x: 2 + (index % 3) * 4; y: 7 + Math.floor(index / 3) * 3; width: 2; height: 2; color: T.textoRO }
            }
        }
        MouseArea { id: maCal; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: { if (cal.opened) cal.close(); else cf.abrirCal() } }
    }
    Popup {
        id: cal
        y: cf.height + 2; x: 0; width: 266; padding: 10
        focus: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        background: Rectangle { radius: 8; color: T.blanco; border.color: T.borde; border.width: 1 }
        contentItem: ColumnLayout {
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                ToolButton { text: "‹"; implicitWidth: 30; implicitHeight: 28; onClicked: cf.mover(-1)
                             contentItem: Label { text: parent.text; font.pixelSize: 18; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: T.texto }
                             background: Rectangle { radius: 4; color: parent.hovered ? T.azul40 : "transparent" } }
                Label { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; font.bold: true; color: T.texto
                        text: cf.nombresMes[cf.mes] + " " + cf.anio }
                ToolButton { text: "›"; implicitWidth: 30; implicitHeight: 28; onClicked: cf.mover(1)
                             contentItem: Label { text: parent.text; font.pixelSize: 18; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: T.texto }
                             background: Rectangle { radius: 4; color: parent.hovered ? T.azul40 : "transparent" } }
            }
            GridLayout {
                columns: 7; columnSpacing: 2; rowSpacing: 2
                Repeater {
                    model: ["L", "M", "X", "J", "V", "S", "D"]
                    Label { text: modelData; Layout.preferredWidth: 34; horizontalAlignment: Text.AlignHCenter; color: T.suave; font.pixelSize: 12 }
                }
                Repeater {
                    model: 42
                    delegate: Rectangle {
                        id: dc
                        readonly property var d: {
                            var primero = new Date(Date.UTC(cf.anio, cf.mes, 1, 12, 0, 0))
                            var desde = (primero.getUTCDay() + 6) % 7
                            return new Date(Date.UTC(cf.anio, cf.mes, 1 - desde + index, 12, 0, 0))
                        }
                        readonly property bool delMes: d.getUTCMonth() === cf.mes
                        readonly property bool esHoy: P.fecha(d) === P.fecha(cf.hoy())
                        readonly property bool esElegida: P.fecha(d) === cf.text.trim()
                        Layout.preferredWidth: 34; Layout.preferredHeight: 30; radius: 15
                        color: esElegida ? T.foco : (maDia.containsMouse ? T.azul40 : "transparent")
                        border.color: esHoy && !esElegida ? T.foco : "transparent"; border.width: 1
                        Label { anchors.centerIn: parent; text: dc.d.getUTCDate()
                                color: dc.esElegida ? T.blanco : (dc.delMes ? T.texto : T.resalto) }
                        MouseArea { id: maDia; anchors.fill: parent; hoverEnabled: true; onClicked: cf.poner(dc.d) }
                    }
                }
            }
            RowLayout {
                Layout.fillWidth: true
                Button { text: "Hoy"; flat: true; implicitHeight: 28; onClicked: cf.poner(cf.hoy())
                         contentItem: Label { text: parent.text; color: T.foco; verticalAlignment: Text.AlignVCenter }
                         background: Rectangle { radius: 4; color: parent.hovered ? T.azul40 : "transparent" } }
                Item { Layout.fillWidth: true }
                Button { text: "Borrar"; flat: true; implicitHeight: 28; onClicked: { cf.text = ""; cal.close(); cf.forceActiveFocus(); cf.editingFinished() }
                         contentItem: Label { text: parent.text; color: T.suave; verticalAlignment: Text.AlignVCenter }
                         background: Rectangle { radius: 4; color: parent.hovered ? T.azul40 : "transparent" } }
            }
        }
    }
}
