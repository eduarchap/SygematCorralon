import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../logica.js" as L

// Paso final: "Datos listos" (renderConfirmacion del HTML).
Flickable {
    id: raiz
    property var app
    Tema { id: t }
    clip: true
    contentWidth: width
    contentHeight: col.implicitHeight + 80
    ScrollBar.vertical: ScrollBar {}

    readonly property var salida: app.salidaJson

    ColumnLayout {
        id: col
        y: 40
        x: (raiz.width - width) / 2
        width: Math.min(420, raiz.width - 44)
        spacing: 0

        Etq {
            visible: raiz.salida === null
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            text: "No hay una venta confirmada."
        }

        ColumnLayout {
            visible: raiz.salida !== null
            Layout.fillWidth: true
            spacing: 0

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 56
                Layout.preferredHeight: 56
                radius: 28
                color: app.ventaOk ? t.green : t.red
                Etq { anchors.centerIn: parent; text: app.ventaOk ? "✓" : "!"; tam: 26; color: t.white }
            }
            Etq { Layout.fillWidth: true; Layout.topMargin: 14; horizontalAlignment: Text.AlignHCenter; text: app.ventaOk ? "Datos listos" : "No se pudo registrar la venta"; tam: 19; negrita: true }
            Etq {
                Layout.fillWidth: true
                Layout.topMargin: 4
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                tam: 13
                color: t.muted
                text: !raiz.salida ? "" : app.ventaOk ? L.mensajeConfirmacion(raiz.salida) : "El carrito quedó como estaba: podés volver y reintentar."
            }
            // RES_MSG de Sygemat (aviso del pedido generado o motivo del error).
            Aviso {
                visible: app.mensajeVenta !== ""
                Layout.topMargin: 14
                texto: app.mensajeVenta
            }

            // Ticket
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 20
                implicitHeight: ticketCol.implicitHeight + 32
                radius: 10
                color: t.white
                border.width: 1
                border.color: t.line
                ColumnLayout {
                    id: ticketCol
                    x: 16
                    y: 16
                    width: parent.width - 32
                    spacing: 0
                    FilaTotal { etiqueta: "Cliente"; importe: raiz.salida ? (raiz.salida.cliente.razonSocial || "Consumidor Final") : "" }
                    FilaTotal { etiqueta: "Tipo sugerido"; importe: raiz.salida ? "Factura " + raiz.salida.comprobante.tipoSugerido : "" }
                    Repeater {
                        model: raiz.salida ? raiz.salida.items : []
                        delegate: FilaTotal {
                            etiqueta: L.formatCantidad(modelData.cantidad) + "x " + modelData.ref
                            importe: L.money(modelData.subtotalConIva)
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.topMargin: 6; Layout.preferredHeight: 1; color: t.line }
                    FilaTotal {
                        Layout.topMargin: 8
                        etiqueta: "Total"
                        importe: raiz.salida ? L.money(raiz.salida.totales.total) : ""
                        tam: 17
                        negrita: true
                        colorEtiqueta: t.ink
                    }
                }
            }

            Boton {
                visible: !app.ventaOk
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 20
                text: "← Volver al carrito"
                grande: true
                onClicked: app.volverAlCarrito()
            }
            Boton {
                visible: app.ventaOk
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 20
                text: "⚡ Nueva venta rápida"
                variante: "go"
                grande: true
                onClicked: app.resetVenta()
            }
        }

        Item { Layout.preferredHeight: 14 }
        JsonDebug { Layout.fillWidth: true; salida: app.salidaJson }
    }
}
