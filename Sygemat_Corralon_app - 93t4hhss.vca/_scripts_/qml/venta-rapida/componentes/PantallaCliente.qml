import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../logica.js" as L

// Paso 1: Cliente (renderCliente del HTML).
Flickable {
    id: raiz
    property var app
    Tema { id: t }
    clip: true
    contentWidth: width
    contentHeight: col.implicitHeight + 42
    ScrollBar.vertical: ScrollBar {}

    readonly property var modos: [
        { id: "cf", icono: "👤", titulo: "Consumidor Final", sub: "Factura B · sin CUIT" },
        { id: "factA", icono: "📄", titulo: "Factura A manual", sub: "Con CUIT · datos fiscales" },
        { id: "regis", icono: "🔍", titulo: "Cliente registrado", sub: "Buscar en el padrón" }
    ]

    // Pone el foco en el campo principal del modo actual (refocus del HTML).
    function enfocarCampo() {
        if (app.cliMode === "cf") campoNombre.forceActiveFocus()
        else if (app.cliMode === "factA") campoCuit.forceActiveFocus()
        else campoBuscar.forceActiveFocus()
    }
    function enfocarModo(id) {
        for (var i = 0; i < modos.length; i++)
            if (modos[i].id === id) repModos.itemAt(i).forceActiveFocus()
    }
    Component.onCompleted: Qt.callLater(enfocarCampo)

    ColumnLayout {
        id: col
        y: 20
        x: (raiz.width - width) / 2
        width: Math.min(760, raiz.width - 44)
        spacing: 0

        Tarjeta {
            Layout.fillWidth: true
            relleno: 22

            Pildora {
                Layout.bottomMargin: 14
                text: app.ventaTest ? "🧪 Venta TEST" : "Venta normal"
                fondo: app.ventaTest ? t.amberBg : t.white
                fondoHover: app.ventaTest ? t.amberBg : t.line3
                borde: app.ventaTest ? t.amber : t.line
                colorTexto: app.ventaTest ? t.amberInk : t.muted2
                onClicked: app.toggleTest()
            }
            Aviso {
                visible: app.avisoTest !== ""
                Layout.bottomMargin: 16
                texto: "⚠ " + app.avisoTest
            }

            Etq { text: "¿Qué tipo de comprobante emitimos?"; tam: 17; negrita: true }
            Etq { text: "Definilo antes de cargar artículos."; tam: 13; color: t.muted; Layout.topMargin: 2; Layout.bottomMargin: 18 }

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 20
                spacing: 12
                Repeater {
                    id: repModos
                    model: raiz.modos
                    delegate: ModoCliente {
                        required property var modelData
                        required property int index
                        icono: modelData.icono
                        titulo: modelData.titulo
                        subtitulo: modelData.sub
                        activo: app.cliMode === modelData.id
                        Layout.fillWidth: true
                        onClicked: { app.setModo(modelData.id); Qt.callLater(raiz.enfocarCampo) }
                        onNavegar: function (dir) {
                            var d = raiz.modos[(index + dir + raiz.modos.length) % raiz.modos.length]
                            app.setModo(d.id)
                            Qt.callLater(function () { raiz.enfocarModo(d.id) })
                        }
                    }
                }
            }

            // ---- Consumidor Final ----
            ColumnLayout {
                visible: app.cliMode === "cf"
                Layout.fillWidth: true
                spacing: 0
                Etq {
                    textFormat: Text.RichText
                    text: "Se emite <b>Factura B</b> a Consumidor Final."
                    tam: 14
                }
                Etq { Layout.topMargin: 16; Layout.bottomMargin: 5; text: "Nombre para el ticket (opcional)"; tam: 12; negrita: true; color: t.muted2 }
                CampoTexto {
                    id: campoNombre
                    Layout.fillWidth: true
                    placeholderText: "ej. Pedro mostrador"
                    valor: app.nombreLibre
                    onEditado: function (v) { app.nombreLibre = v }
                    Keys.onPressed: function (e) {
                        if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && app.puedeContinuarCliente) { e.accepted = true; app.irAArticulos() }
                    }
                }
            }

            // ---- Factura A manual ----
            ColumnLayout {
                visible: app.cliMode === "factA"
                Layout.fillWidth: true
                spacing: 0
                Aviso {
                    Layout.bottomMargin: 16
                    enriquecido: true
                    texto: "La Factura A requiere <b>CUIT</b> y <b>razón social</b> válidos."
                }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 180
                        spacing: 0
                        Etq { Layout.bottomMargin: 5; textFormat: Text.RichText; text: "CUIT <font color='#CE220B'>*</font>"; tam: 12; negrita: true; color: t.muted2 }
                        CampoTexto {
                            id: campoCuit
                            Layout.fillWidth: true
                            grande: true
                            maximumLength: 13
                            placeholderText: "20-12345678-9"
                            valor: app.faCuit
                            onEditado: function (v) { app.setFaCuit(v) }
                            Keys.onPressed: function (e) {
                                if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && app.puedeContinuarCliente) { e.accepted = true; app.irAArticulos() }
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 180
                        spacing: 0
                        Etq { Layout.bottomMargin: 5; textFormat: Text.RichText; text: "Razón social <font color='#CE220B'>*</font>"; tam: 12; negrita: true; color: t.muted2 }
                        CampoTexto {
                            Layout.fillWidth: true
                            grande: true
                            maximumLength: 120
                            readOnly: app.faEncontrado
                            placeholderText: "Empresa SA"
                            valor: app.faRazon
                            onEditado: function (v) { app.setFaRazon(v) }
                            Keys.onPressed: function (e) {
                                if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && app.puedeContinuarCliente) { e.accepted = true; app.irAArticulos() }
                            }
                        }
                    }
                }
                Etq {
                    visible: app.faEncontrado
                    Layout.topMargin: 10
                    text: "✓ Cliente encontrado en el padrón — para editar la razón social, modificá el CUIT"
                    tam: 13
                    negrita: true
                    color: t.green
                }
                Aviso {
                    visible: !app.faEncontrado && app.faCoincidencias.length > 0
                    Layout.topMargin: 12
                    enriquecido: true
                    texto: "Hay <b>" + app.faCoincidencias.length + " clientes</b> registrados con ese CUIT. Elegí cuál es:"
                }
                Rectangle {
                    visible: !app.faEncontrado && app.faCoincidencias.length > 0
                    Layout.fillWidth: true
                    Layout.topMargin: 8
                    implicitHeight: colCoinc.implicitHeight + 2
                    color: t.white
                    radius: 8
                    border.width: 1
                    border.color: t.line
                    clip: true
                    Column {
                        id: colCoinc
                        x: 1
                        y: 1
                        width: parent.width - 2
                        Repeater {
                            model: app.faCoincidencias
                            delegate: FilaCliente {
                                width: parent.width
                                cliente: modelData
                                onElegir: app.elegirClientePorCuit(modelData)
                            }
                        }
                    }
                }
            }

            // ---- Cliente registrado ----
            ColumnLayout {
                visible: app.cliMode === "regis"
                Layout.fillWidth: true
                spacing: 0

                Rectangle {   // .vr-srch
                    Layout.fillWidth: true
                    Layout.bottomMargin: 12
                    implicitHeight: 42
                    radius: 8
                    color: t.white
                    border.width: 1
                    border.color: campoBuscar.activeFocus ? t.brand : t.line
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8
                        Etq { text: "🔍"; tam: 14 }
                        TextField {
                            id: campoBuscar
                            Layout.fillWidth: true
                            background: Item {}
                            padding: 0
                            font.family: t.fuente
                            font.pixelSize: 14
                            color: t.ink
                            placeholderText: "Nombre, razón social o CUIT…"
                            placeholderTextColor: t.muted
                            selectByMouse: true
                            Binding { target: campoBuscar; property: "text"; value: app.busquedaCliente }
                            onTextEdited: app.setBusquedaCliente(text)
                            Keys.onPressed: function (e) {
                                if (e.key === Qt.Key_Down) { e.accepted = true; app.moverResaltadoCliente(1) }
                                else if (e.key === Qt.Key_Up) { e.accepted = true; app.moverResaltadoCliente(-1) }
                                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { e.accepted = true; app.enterEnBusquedaCliente() }
                            }
                        }
                        Button {
                            visible: app.busquedaCliente !== ""
                            padding: 0
                            background: Item {}
                            contentItem: Etq { text: "✕"; tam: 13; color: t.muted }
                            onClicked: { app.limpiarBusquedaCliente(); campoBuscar.forceActiveFocus() }
                        }
                    }
                }

                Rectangle {   // .vr-cli-res
                    visible: app.resultadosClientes.length > 0 && app.clienteSeleccionado === null
                    Layout.fillWidth: true
                    Layout.preferredHeight: Math.min(260, listaCli.contentHeight + 2)
                    radius: 8
                    color: t.white
                    border.width: 1
                    border.color: t.line
                    clip: true
                    ListView {
                        id: listaCli
                        anchors.fill: parent
                        anchors.margins: 1
                        clip: true
                        model: app.resultadosClientes
                        ScrollBar.vertical: ScrollBar {}
                        delegate: FilaCliente {
                            width: ListView.view.width
                            cliente: modelData
                            resaltada: index === app.hiResultadoCliente
                            onPasoPorEncima: app.hiResultadoCliente = index
                            onElegir: app.seleccionarCliente(modelData)
                        }
                        footer: Etq {
                            visible: app.resultadosClientes.length === L.MAX_RESULTADOS_CLIENTE
                            width: listaCli.width
                            height: visible ? 52 : 0
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                            text: "Hay más resultados — seguí escribiendo para acotar la búsqueda"
                            tam: 13
                            color: t.muted
                        }
                    }
                }

                Rectangle {   // cliente elegido (.vr-cs-chip)
                    visible: app.clienteSeleccionado !== null
                    Layout.fillWidth: true
                    implicitHeight: 56
                    radius: 8
                    color: t.white
                    border.width: 1
                    border.color: t.line
                    readonly property bool esA: app.clienteSeleccionado ? L.esResponsableInscripto(app.clienteSeleccionado.condicionIva) : false
                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 10
                        Avatar { nombre: app.clienteSeleccionado ? app.clienteSeleccionado.nombre : "" }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Etq { text: app.clienteSeleccionado ? app.clienteSeleccionado.nombre : ""; tam: 13; negrita: true }
                            Etq { text: app.clienteSeleccionado ? app.clienteSeleccionado.condicionIva + " · " + app.clienteSeleccionado.documento : ""; tam: 12; color: t.muted }
                        }
                        Chip {
                            readonly property bool esA: parent.parent.esA
                            texto: "FACT. " + (esA ? "A" : "B")
                            tam: 10
                            relleno: 7
                            radioFijo: 5
                            colorTexto: esA ? t.brand2 : t.blueInk
                            colorFondo: esA ? t.brandSoft : t.blueSoft
                        }
                    }
                }
            }

            RowLayout {
                Layout.topMargin: 10
                Layout.leftMargin: 2
                spacing: 14
                Etq { text: app.cliMode === "regis" ? "↑↓ navegar resultados" : "Enter para continuar"; tam: 12; color: t.muted }
                Etq { visible: app.cliMode === "regis"; text: "Enter seleccionar / continuar"; tam: 12; color: t.muted }
            }
        }

        Item { Layout.preferredHeight: 14 }
        JsonDebug { Layout.fillWidth: true; Layout.leftMargin: 0; salida: app.salidaJson }
    }
}
