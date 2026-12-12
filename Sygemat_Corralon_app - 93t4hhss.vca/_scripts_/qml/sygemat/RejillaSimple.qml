import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
import "Puente.js" as P

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Rejilla de solo lectura con las columnas de la rejilla nativa (cabecera 26, cuerpo 25 o el que diga)
// columnas: [{t: titulo, rol: rol del auxModel, w: ancho, fill: bool, fmt: "txt"|"fecha"|"dinero0"|"num", der: bool}]
ColumnLayout {
    id: rs
    property var modelo: null
    property var columnas: []
    property int altoFila: 25
    property real elegido: 0
    property string vacio: ""
    signal abrir(real id)
    spacing: 0
    function txt(v, fmt) {
        if (fmt === "fecha") return P.fecha(v)
        if (fmt === "dinero0") return "$ " + P.numero(v, 0)
        if (fmt === "num") return P.numero(v, 2)
        if (fmt === "sino") return (v === 1 || v === true || ("" + v) === "1") ? "Sí" : ""
        return (v === undefined || v === null) ? "" : "" + v
    }
    Rectangle {
        Layout.fillWidth: true; height: 26; color: T.blanco
        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: T.linea }
        RowLayout {
            anchors.fill: parent; anchors.leftMargin: T.anchoCabVert; spacing: 0
            Repeater {
                model: rs.columnas
                delegate: Cabecera { text: modelData.t; Layout.preferredWidth: modelData.w; Layout.fillWidth: !!modelData.fill
                                     horizontalAlignment: modelData.der ? Text.AlignRight : (modelData.cen ? Text.AlignHCenter : Text.AlignLeft)
                                     Layout.minimumWidth: modelData.fill ? modelData.w : 0 }
            }
        }
    }
    ListView {
        id: lv
        Layout.fillWidth: true; Layout.fillHeight: true
        clip: true
        model: rs.modelo
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        delegate: Rectangle {
            id: fs
            readonly property var fila: model
            readonly property bool elegida: rs.elegido > 0 && Number(model.id) === rs.elegido
            width: ListView.view.width; height: rs.altoFila
            color: elegida ? T.filaElegida : (ma.containsMouse ? T.filaHover : T.blanco)
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: T.anchoCabVert; spacing: 0
                Repeater {
                    model: rs.columnas
                    delegate: Celda { Layout.preferredWidth: modelData.w; Layout.fillWidth: !!modelData.fill
                                      derecha: !!modelData.der; centro: !!modelData.cen
                                      Layout.minimumWidth: modelData.fill ? modelData.w : 0
                                      texto: rs.txt(fs.fila[modelData.rol], modelData.fmt)
                                      color: (fs.elegida || ma.containsMouse) ? T.negro : T.texto }
                }
            }
            MouseArea {
                id: ma
                anchors.fill: parent; hoverEnabled: true
                onClicked: rs.elegido = Number(fs.fila.id) || 0
                onDoubleClicked: { rs.elegido = Number(fs.fila.id) || 0; rs.abrir(rs.elegido) }
            }
        }
        Label { anchors.centerIn: parent; visible: lv.count === 0; text: rs.vacio; color: T.suave }
    }
}
