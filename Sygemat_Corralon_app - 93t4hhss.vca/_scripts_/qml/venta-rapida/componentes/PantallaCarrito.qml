import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../logica.js" as L

// Paso 3: revisión del carrito + forma de pago + descuento adicional (renderCarrito del HTML).
Flickable {
    id: raiz
    property var app
    Tema { id: t }
    clip: true
    contentWidth: width
    contentHeight: col.implicitHeight + 42
    ScrollBar.vertical: ScrollBar {}

    readonly property int cambiados: {
        var n = 0
        for (var i = 0; i < app.calc.length; i++) if (app.calc[i].precioAnterior != null) n++
        return n
    }
    readonly property bool haySinStock: L.hayStockInsuficiente(app.calc)
    readonly property var opcionesPago: {
        var out = []
        var fps = app.datos.formasPago
        for (var i = 0; i < fps.length; i++)
            out.push({ valor: fps[i].id, texto: L.textoOpcionFormaPago(fps[i], app.ventaTest), habilitado: !(app.ventaTest && !fps[i].admiteTest) })
        return out
    }

    ColumnLayout {
        id: col
        y: 20
        x: (raiz.width - width) / 2
        width: Math.min(900, raiz.width - 44)
        spacing: 0

        Tarjeta {
            Layout.fillWidth: true
            relleno: 22

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 14
                Etq { Layout.fillWidth: true; text: "Revisá el carrito"; tam: 17; negrita: true }
                Boton { text: "+ Seguir agregando"; variante: "ghost"; chico: true; onClicked: app.irAArticulos() }
            }

            ListaPrecioBox {
                Layout.fillWidth: true
                Layout.bottomMargin: 14
                app: raiz.app
                soloLectura: true
                onVolver: app.irAArticulos()
            }

            Aviso {
                visible: raiz.cambiados > 0
                Layout.bottomMargin: 14
                texto: "⚠ Se actualizaron precios: " + raiz.cambiados + (raiz.cambiados === 1 ? " artículo cambió" : " artículos cambiaron") + " de precio. Revisá el total."
            }
            Aviso {
                visible: raiz.haySinStock
                Layout.bottomMargin: 14
                texto: "⚠ Hay artículos con cantidad mayor al stock disponible."
            }

            // ---- tabla ----
            Rectangle {
                id: tabla
                Layout.fillWidth: true
                implicitHeight: tablaCol.implicitHeight + 2
                radius: 10
                color: t.white
                border.width: 1
                border.color: t.line
                clip: true
                readonly property real unidad: (width - 2 - 28 - 32) / 5

                ColumnLayout {
                    id: tablaCol
                    x: 1
                    y: 1
                    width: tabla.width - 2
                    spacing: 0

                    Rectangle {   // encabezado
                        Layout.fillWidth: true
                        implicitHeight: 32
                        color: t.line3
                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 14
                            spacing: 0
                            Etq { Layout.preferredWidth: tabla.unidad * 2; text: "ARTÍCULO"; tam: 11; negrita: true; color: t.muted }
                            Etq { Layout.preferredWidth: tabla.unidad; horizontalAlignment: Text.AlignHCenter; text: "CANTIDAD"; tam: 11; negrita: true; color: t.muted }
                            Etq { Layout.preferredWidth: tabla.unidad; horizontalAlignment: Text.AlignRight; text: "P. UNITARIO"; tam: 11; negrita: true; color: t.muted }
                            Etq { Layout.preferredWidth: tabla.unidad; horizontalAlignment: Text.AlignRight; text: "SUBTOTAL"; tam: 11; negrita: true; color: t.muted }
                            Item { Layout.preferredWidth: 32 }
                        }
                    }

                    ColumnLayout {   // carrito vacío
                        visible: app.calc.length === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 24
                        Layout.bottomMargin: 24
                        spacing: 4
                        Etq { Layout.alignment: Qt.AlignHCenter; text: "El carrito está vacío."; tam: 13; color: t.muted }
                        Button {
                            Layout.alignment: Qt.AlignHCenter
                            padding: 0
                            background: Item {}
                            contentItem: Etq { text: "Agregar artículos"; tam: 13; negrita: true; color: t.brand2 }
                            onClicked: app.irAArticulos()
                        }
                    }

                    Repeater {
                        model: app.calc
                        delegate: Rectangle {
                            id: fila
                            required property var modelData
                            required property int index
                            readonly property bool sinStock: modelData.cantidad > modelData.stock
                            Layout.fillWidth: true
                            implicitHeight: Math.max(60, nombreCol.implicitHeight + 20)
                            color: sinStock ? t.redBg : "transparent"
                            Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: t.line2 }
                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 0
                                ColumnLayout {
                                    id: nombreCol
                                    Layout.preferredWidth: tabla.unidad * 2
                                    Layout.maximumWidth: tabla.unidad * 2
                                    spacing: 0
                                    Etq { Layout.fillWidth: true; text: modelData.descripcion; tam: 13; negrita: true; wrapMode: Text.WordWrap }
                                    Etq {
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        tam: 11
                                        negrita: fila.sinStock
                                        color: fila.sinStock ? t.red : t.muted
                                        text: (fila.sinStock ? "⚠ " : "") + "Stock: " + L.formatCantidad(modelData.stock) + " " + modelData.unidadMedida + L.textoCoeficiente(modelData.coeficiente, modelData.unidadMedida)
                                    }
                                    Etq {
                                        visible: modelData.precioAnterior != null
                                        Layout.fillWidth: true
                                        Layout.topMargin: 4
                                        wrapMode: Text.WordWrap
                                        tam: 11
                                        negrita: true
                                        color: t.amberInk
                                        text: "Precio actualizado (antes " + L.money(modelData.precioAnterior) + ")"
                                    }
                                }
                                Item {
                                    Layout.preferredWidth: tabla.unidad
                                    Layout.preferredHeight: 30
                                    CantidadStepper {
                                        anchors.centerIn: parent
                                        cantidad: modelData.cantidad
                                        coeficiente: modelData.coeficiente
                                        onMenos: app.restarPaso(fila.index)
                                        onMas: app.sumarPaso(fila.index)
                                        onEscrita: function (txt) { app.escribirCantidad(fila.index, txt) }
                                    }
                                }
                                Etq { Layout.preferredWidth: tabla.unidad; horizontalAlignment: Text.AlignRight; text: L.money(modelData.precioUnitario); tam: 13; color: t.muted }
                                Etq { Layout.preferredWidth: tabla.unidad; horizontalAlignment: Text.AlignRight; text: L.money(modelData.subtotalConIva); tam: 13; negrita: true }
                                Button {
                                    Layout.preferredWidth: 32
                                    padding: 0
                                    background: Item {}
                                    contentItem: Etq { horizontalAlignment: Text.AlignHCenter; text: "🗑"; tam: 14 }
                                    onClicked: app.quitarItem(fila.index)
                                }
                            }
                        }
                    }
                }
            }

            // ---- forma de pago ----
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 18
                implicitHeight: pagoCol.implicitHeight + 28
                radius: 10
                color: t.line3
                border.width: 1
                border.color: t.line
                ColumnLayout {
                    id: pagoCol
                    x: 16
                    y: 14
                    width: parent.width - 32
                    spacing: 0
                    RowLayout {
                        Layout.bottomMargin: 10
                        spacing: 8
                        Etq { text: "💳"; tam: 14 }
                        Etq { text: "¿Con qué forma de pago se abona?"; tam: 14; negrita: true }
                    }
                    Etq {
                        visible: app.datos.formasPago.length === 0
                        Layout.fillWidth: true
                        padding: 20
                        horizontalAlignment: Text.AlignHCenter
                        text: "No hay formas de pago cargadas"
                        tam: 13
                        color: t.muted
                    }
                    Combo {
                        visible: app.datos.formasPago.length > 0
                        Layout.fillWidth: true
                        Layout.maximumWidth: 420
                        placeholder: "Elegí una forma de pago…"
                        opciones: raiz.opcionesPago
                        valorActual: app.formaPagoSeleccionada ? app.formaPagoSeleccionada.id : ""
                        onElegido: function (v) { app.elegirFormaPago(v) }
                    }
                    Aviso {
                        visible: app.formaPagoNoAdmiteTest
                        Layout.topMargin: 10
                        texto: app.formaPagoSeleccionada ? "⚠ La forma de pago “" + app.formaPagoSeleccionada.nombre + "” no admite ventas TEST. Elegí otra o pasá la venta a normal." : ""
                    }
                }
            }

            // ---- descuento adicional ----
            Rectangle {
                Layout.fillWidth: true
                Layout.topMargin: 18
                implicitHeight: dtoCol.implicitHeight + 28
                radius: 10
                color: t.line3
                border.width: 1
                border.color: t.line
                ColumnLayout {
                    id: dtoCol
                    x: 16
                    y: 14
                    width: parent.width - 32
                    spacing: 0
                    RowLayout {
                        Layout.bottomMargin: 10
                        spacing: 8
                        Etq { text: "🏷"; tam: 14 }
                        Etq { text: "Descuento adicional"; tam: 14; negrita: true }
                    }
                    RowLayout {
                        spacing: 0
                        CampoTexto {
                            id: campoDto
                            Layout.preferredWidth: 90
                            alDerecha: true
                            seleccionarAlEnfocar: true
                            inputMethodHints: Qt.ImhFormattedNumbersOnly
                            placeholderText: "0"
                            topPadding: 9
                            leftPadding: 10
                            rightPadding: 10
                            valor: app.descuentoManualTexto
                            onEditado: function (v) { app.setDescuentoTexto(v) }
                        }
                        Etq { Layout.leftMargin: 6; text: "%"; tam: 14; negrita: true; color: t.ink2 }
                        Etq {
                            Layout.leftMargin: 12
                            tam: 12
                            color: t.ink2
                            text: (app.formaPagoSeleccionada && (app.formaPagoSeleccionada.porcentajeDescuento > 0 || app.formaPagoSeleccionada.porcentajeRecargo > 0))
                                ? "Se aplica después del ajuste de la forma de pago."
                                : "Se aplica sobre el neto de cada línea."
                        }
                    }
                }
            }

            // ---- totales ----
            RowLayout {
                Layout.fillWidth: true
                Layout.topMargin: 16
                Item { Layout.fillWidth: true }
                ColumnLayout {
                    Layout.preferredWidth: 260
                    spacing: 0
                    FilaTotal {
                        visible: app.listaPrecioSeleccionada !== null && (app.datos.listasPrecio || []).length > 1
                        etiqueta: "Lista de precios"
                        importe: L.nombreLista(app.datos, app.listaPrecioSeleccionada)
                    }
                    FilaTotal {
                        visible: app.descuentoManual > 0
                        etiqueta: "Descuento adicional " + String(app.descuentoManual).replace(".", ",") + "%"
                        importe: "−" + L.money(app.montoDto)
                        colorImporte: t.dto
                    }
                    FilaTotal { etiqueta: "Subtotal neto"; importe: L.money(app.tot.subtotalNeto) }
                    Repeater {
                        model: app.iva
                        delegate: FilaTotal {
                            etiqueta: L.etiquetaIva(modelData.alicuota, app.ventaTest)
                            importe: L.money(modelData.iva)
                        }
                    }
                    Rectangle { Layout.fillWidth: true; Layout.topMargin: 6; Layout.preferredHeight: 1; color: t.line }
                    FilaTotal {
                        Layout.topMargin: 8
                        etiqueta: "Total"
                        importe: L.money(app.tot.total)
                        tam: 18
                        negrita: true
                        colorEtiqueta: t.ink
                    }
                }
            }
        }

        Item { Layout.preferredHeight: 14 }
        JsonDebug { Layout.fillWidth: true; salida: app.salidaJson }
    }
}
