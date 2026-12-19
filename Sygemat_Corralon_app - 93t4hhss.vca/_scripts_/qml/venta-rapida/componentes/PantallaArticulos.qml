import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../logica.js" as L

// Paso 2: Artículos + carrito lateral (renderArticulos del HTML).
Item {
    id: raiz
    property var app
    Tema { id: t }

    readonly property var resultados: app.resultadosArticulos
    readonly property string consulta: app.busquedaArticulo.trim()

    function enfocarBuscador() { campoBuscar.forceActiveFocus() }
    Component.onCompleted: Qt.callLater(enfocarBuscador)

    // Cantidad que ya hay en el carrito de un artículo (0 si no está).
    function cantidadEnCarrito(codigo) {
        var its = app.items
        for (var i = 0; i < its.length; i++) if (its[i].codigo === codigo) return its[i].cantidad
        return 0
    }
    function agregarResaltado() {
        var a = resultados[app.hiResultados]
        if (a) app.agregarArticulo(a)
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 22
        anchors.rightMargin: 22
        anchors.topMargin: 20
        anchors.bottomMargin: 22
        spacing: 18

        // ---------------- columna de búsqueda ----------------
        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumWidth: 300
            spacing: 0

            ListaPrecioBox {
                Layout.fillWidth: true
                Layout.bottomMargin: 12
                app: raiz.app
                onCambiada: function (id) { app.cambiarListaPrecio(id); Qt.callLater(raiz.enfocarBuscador) }
            }

            Tarjeta {   // .vr-bigsearch
                Layout.fillWidth: true
                relleno: 0
                implicitHeight: 52
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 16
                    Layout.rightMargin: 16
                    Layout.preferredHeight: 52
                    spacing: 10
                    Etq { text: "🔍"; tam: 18 }
                    TextField {
                        id: campoBuscar
                        Layout.fillWidth: true
                        background: Item {}
                        padding: 0
                        font.family: t.fuente
                        font.pixelSize: 16
                        color: t.ink
                        placeholderText: "Buscar artículo por nombre o referencia…"
                        placeholderTextColor: t.muted
                        selectByMouse: true
                        Binding { target: campoBuscar; property: "text"; value: app.busquedaArticulo }
                        onTextEdited: app.setBusquedaArticulo(text)
                        Keys.onPressed: function (e) {
                            if (e.key === Qt.Key_Down) { e.accepted = true; app.moverResaltado(1); lista.positionViewAtIndex(app.hiResultados, ListView.Contain) }
                            else if (e.key === Qt.Key_Up) { e.accepted = true; app.moverResaltado(-1); lista.positionViewAtIndex(app.hiResultados, ListView.Contain) }
                            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { e.accepted = true; raiz.agregarResaltado() }
                            else if (e.key === Qt.Key_F2 && app.items.length > 0) { e.accepted = true; app.irACarrito() }
                        }
                    }
                    Rectangle { Layout.preferredWidth: 1; Layout.preferredHeight: 30; color: t.line }
                    Etq { text: "Cant."; tam: 12; negrita: true; color: t.muted }
                    CampoTexto {
                        Layout.preferredWidth: 88
                        Layout.preferredHeight: 34
                        cantidad: true
                        seleccionarAlEnfocar: true
                        topPadding: 6
                        bottomPadding: 6
                        leftPadding: 8
                        rightPadding: 8
                        valor: app.cantidadBuscador
                        onEditado: function (v) { app.cantidadBuscador = v }
                        Keys.onPressed: function (e) {
                            if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { e.accepted = true; raiz.agregarResaltado() }
                        }
                    }
                }
            }

            RowLayout {   // .vr-hint
                Layout.fillWidth: true
                Layout.topMargin: 10
                Layout.bottomMargin: 10
                Layout.leftMargin: 2
                spacing: 14
                Etq { text: "↑↓ navegar"; tam: 12; color: t.muted }
                Etq { text: "Enter agregar"; tam: 12; color: t.muted }
                Item { Layout.fillWidth: true }
                Etq { text: "F2 ir a carrito"; tam: 12; color: t.muted }
            }

            // Resultados
            Etq {
                visible: raiz.resultados.length === 0
                Layout.fillWidth: true
                Layout.topMargin: 12
                padding: 20
                horizontalAlignment: Text.AlignHCenter
                text: app.buscandoArticulos ? "Buscando…"
                    : raiz.consulta ? 'Sin artículos para "' + raiz.consulta + '"' : "No hay artículos cargados"
                tam: 13
                color: t.muted
            }
            Etq {
                visible: raiz.resultados.length > 0 && raiz.consulta === ""
                Layout.fillWidth: true
                Layout.topMargin: 12
                padding: 12
                horizontalAlignment: Text.AlignHCenter
                text: "Mostrando los primeros " + raiz.resultados.length + " — escribí para buscar en todo el catálogo"
                tam: 13
                color: t.muted
            }
            ListView {
                id: lista
                visible: raiz.resultados.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: raiz.resultados
                ScrollBar.vertical: ScrollBar {}
                delegate: FilaArticulo {
                    width: ListView.view.width - 10
                    articulo: modelData
                    enCarrito: raiz.cantidadEnCarrito(modelData.codigo)
                    resaltada: index === app.hiResultados
                    onPasoPorEncima: app.hiResultados = index
                    onAgregar: app.agregarArticulo(modelData)
                }
                footer: Etq {
                    visible: raiz.consulta !== "" && raiz.resultados.length === L.MAX_RESULTADOS_ARTICULO
                    width: lista.width
                    height: visible ? 52 : 0
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: "Hay más resultados — seguí escribiendo para acotar la búsqueda"
                    tam: 13
                    color: t.muted
                }
            }
            Item { visible: raiz.resultados.length === 0; Layout.fillHeight: true }
        }

        // ---------------- carrito lateral ----------------
        Tarjeta {
            Layout.fillHeight: true
            Layout.preferredWidth: Math.max(280, Math.min(360, (raiz.width - 44 - 18) / 2.4))
            relleno: 0
            clip: true

            // Cabecera
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 48
                color: "transparent"
                Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: t.line }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    spacing: 8
                    Etq { text: "🛒 Carrito"; tam: 14; negrita: true }
                    Chip {
                        visible: app.items.length > 0
                        texto: String(app.items.length)
                        tam: 11
                        relleno: 7
                        colorTexto: t.white
                        colorFondo: t.brand
                    }
                    Item { Layout.fillWidth: true }
                }
            }

            // Líneas
            Flickable {
                id: flickCarrito
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: colLineas.implicitHeight + 16
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: colLineas
                    x: 12
                    y: 8
                    width: flickCarrito.width - 24
                    spacing: 0
                    ColumnLayout {
                        visible: app.calc.length === 0
                        Layout.fillWidth: true
                        Layout.topMargin: 30
                        spacing: 6
                        Etq { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "📦"; tam: 26 }
                        Etq { Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: "Todavía no agregaste artículos."; tam: 13; color: t.muted }
                    }
                    Repeater {
                        model: app.calc
                        delegate: LineaCarrito {
                            Layout.fillWidth: true
                            it: modelData
                            onQuitar: app.quitarItem(index)
                            onMenos: app.restarPaso(index)
                            onMas: app.sumarPaso(index)
                            onEscrita: function (txt) { app.escribirCantidad(index, txt) }
                        }
                    }
                }
            }

            // Pie con totales
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: pieCol.implicitHeight + 28
                color: t.line3
                Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: t.line }
                ColumnLayout {
                    id: pieCol
                    x: 16
                    y: 14
                    width: parent.width - 32
                    spacing: 4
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
                    FilaTotal {
                        Layout.topMargin: 2
                        Layout.bottomMargin: 6
                        etiqueta: "Total"
                        importe: L.money(app.tot.total)
                        tam: 16
                        negrita: true
                        colorEtiqueta: t.ink
                    }
                    Boton {
                        Layout.fillWidth: true
                        text: "Revisar carrito (" + app.items.length + ") →"
                        grande: true
                        enabled: app.items.length > 0
                        onClicked: app.irACarrito()
                    }
                }
            }
        }
    }
}
