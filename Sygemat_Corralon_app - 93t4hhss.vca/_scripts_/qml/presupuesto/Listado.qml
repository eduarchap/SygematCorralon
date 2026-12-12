import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Listado de presupuestos de venta en QML (Velneo 38, programado con el MCP de la 38).
// Objeto: Lista QML VTA_PRE_G_LST_QML (tabla VTA_PRE_G) dentro del control LST de VTA_PRE_G_MEN_QML_CONT.
// La lista la carga el contenedor con los manejadores del nativo (BUS: VTA_PRE_G_BUS_3P -> Interfaz: Procesar LST).
// Filas: theListModel (roles display = #NUM_PRE, decoration = imagen del vendedor y los UserRoles de abajo).
// Acciones: setVar(ACCION / TXT_BUS) en la propia lista -> parentDataView().startTimer() -> QTIM del contenedor.
//   BUSCAR (BUS), REFRESCAR (CAR_INI=0 + BUS: relee conservando el limite de la carga inicial, al volver de la ficha
//   si el usuario no busco ni filtro), NUEVO (BTN_ADD: formulario de alta de la lista) y, desde el panel FiltrosListado.qml,
//   FILTRAR / BORRAR_FIL / ELEGIR_CMR / ELEGIR_CLT. FILTROS (el dialogo nativo VTA_PRE_G_MEN_FIL) queda de reserva.
// Doble clic / Enter: senal itemActivated -> Velneo abre el «Formulario modificacion» (VTA_PRE_G_QML_CONT).
Rectangle {
    id: root
    color: T.fondo
    implicitWidth: T.anchoMinimo
    implicitHeight: T.altoMinimo

    property bool ocupado: false
    property string estadoMsg: ""
    // El contenedor (fin de BUS) deja en la lista FIL_ACT ("1" si hay filtros: BTN_MAS_FIL_ACT del nativo) y DEC_RED.
    // Asi el QML no lee globales con calcFormulaVelneo (sospechosas del aviso «Variable inexistente»).
    property bool filtrosActivos: false
    property int decTot: 0
    function leerFiltros() {
        try { filtrosActivos = theRoot.varToString("FIL_ACT") === "1" } catch (e) {}
        try { var d = parseInt(theRoot.varToString("DEC_RED")); decTot = isNaN(d) ? 0 : d } catch (e2) {}
    }

    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }
    property bool busco: false   // el usuario busco o filtro: el refresco al volver ya no limita a la carga inicial
    function pedir(accion, mensaje, alTerminar) {
        if (ocupado) return
        if (accion === "BUSCAR" || accion === "FILTRAR" || accion === "BORRAR_FIL") busco = true
        try {
            theRoot.setVar("TXT_BUS", busca.text)
            theRoot.setVar("ACCION", accion)
        } catch (e) { estadoMsg = "No se pudo avisar al contenedor: " + e; return }
        var c = contenedor()
        if (!c || !c.startTimer) { estadoMsg = "No encuentro el formulario contenedor."; return }
        ocupado = true
        estadoMsg = mensaje
        espera.accion = accion
        espera.alTerminar = alTerminar || null
        espera.intentos = 0
        c.startTimer(100)
        espera.restart()
    }
    function buscar() { pedir("BUSCAR", "Buscando…") }

    Timer {   // espera a que el contenedor procese (ACCION vuelve a "") y para su timer
        id: espera
        property int intentos: 0
        property string accion: ""
        property var alTerminar: null
        // Nuevo y los localizadores dejan abierto un formulario nativo: se espera sin limite (el usuario puede tardar
        // lo que quiera; si se cortara la espera, el nombre elegido no volveria al panel). EN_CURSO evita pisarse.
        readonly property bool conLimite: accion === "BUSCAR" || accion === "FILTRAR" || accion === "BORRAR_FIL" || accion === "REFRESCAR"
        readonly property int limite: conLimite ? 400 : 2147483647
        interval: 150; repeat: true
        onTriggered: {
            intentos++
            var pendiente = "?"
            try { pendiente = theRoot.varToString("ACCION") } catch (e) {}
            if (pendiente === "" || intentos > limite) {
                stop()
                try { var c = contenedor(); if (c) c.stopTimer() } catch (e2) {}
                ocupado = false
                estadoMsg = intentos > limite ? "El listado no respondió. Probá de nuevo." : ""
                leerFiltros()
                if ((accion === "BUSCAR" || accion === "FILTRAR" || accion === "BORRAR_FIL") && lista.count > 0) lista.currentIndex = 0
                if (alTerminar && intentos <= limite) { var f = alTerminar; alTerminar = null; f() }
            }
        }
    }
    Timer { id: relee; interval: 300; onTriggered: leerFiltros() }
    Timer { id: tecleo; interval: 500; onTriggered: buscar() }   // el nativo busca al cambiar el texto
    Component.onCompleted: leerFiltros()

    // Al volver de la ficha se vuelve a buscar (ola 3b). La lista es de Velneo y no relee el registro cuando la
    // ficha QML cambia los totales por los triggers de las lineas (el listado seguia mostrando el total viejo).
    // Disparadores: la ventana vuelve a estar visible/activa, o el raton vuelve a pasar por el listado.
    // Se ignora el primer segundo y medio tras abrir, para no buscar antes de que la pestaña de la ficha tape esta.
    property bool fichaAbierta: false
    property double abiertaEn: 0
    function alVolver() {
        if (!fichaAbierta || ocupado || Date.now() - abiertaEn < 1500) return
        fichaAbierta = false
        if (!busco && busca.text === "" && !filtrosActivos) {
            var fila = lista.currentIndex   // se conserva la fila seleccionada
            Qt.callLater(function () {
                pedir("REFRESCAR", "Actualizando…", function () { if (fila >= 0 && fila < lista.count) lista.currentIndex = fila })
            })
        } else Qt.callLater(buscar)
    }
    Connections { target: lista; function onItemActivated(i) { root.fichaAbierta = true; root.abiertaEn = Date.now() } }
    Connections {
        target: root.Window.window; ignoreUnknownSignals: true
        function onActiveChanged() { if (root.Window.window && root.Window.window.active) root.alVolver() }
        function onVisibleChanged() { if (root.Window.window && root.Window.window.visible) root.alVolver() }
    }
    HoverHandler { onHoveredChanged: if (hovered) root.alVolver() }

    // ---------- piezas ----------
    function fechaCorta(v) {   // como la rejilla nativa: 3/11/26 (el UserRole ya la manda como texto)
        if (v === undefined || v === null) return ""
        if (!P.esFecha(v)) return "" + v
        return v.getUTCDate() + "/" + (v.getUTCMonth() + 1) + "/" + P.dos(v.getUTCFullYear() % 100)
    }
    function iniciales(n) {
        var p = ("" + n).trim().split(/\s+/)
        if (p.length === 0 || p[0] === "") return ""
        return (p[0].charAt(0) + (p.length > 1 ? p[1].charAt(0) : "")).toUpperCase()
    }
    // columnas de VTA_PRE_G (rejilla nativa): ancho fijo salvo Cliente, que se estira
    // a anchos < 1260 (area de contenido de vClient 980) se achican las fijas para que Cliente conserve espacio
    readonly property bool angosto: width < 1260
    readonly property var cols: angosto ? [
        { t: "Vendedor", w: 60 }, { t: "Nº Ppto", w: 140 }, { t: "Cliente", w: -1 }, { t: "Fecha", w: 92 },
        { t: "DNI/CUIT", w: 94 }, { t: "Teléfono", w: 94 }, { t: "Email", w: 100 }, { t: "Total", w: 100 }, { t: "Estado", w: 84 }
    ] : [
        { t: "Vendedor", w: 60 }, { t: "Nº Ppto", w: 160 }, { t: "Cliente", w: -1 }, { t: "Fecha", w: 98 },
        { t: "DNI/CUIT", w: 100 }, { t: "Teléfono", w: 100 }, { t: "Email", w: 150 }, { t: "Total", w: 130 }, { t: "Estado", w: 104 }
    ]

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: 24; anchors.rightMargin: 30; anchors.topMargin: 16; anchors.bottomMargin: 8
        spacing: 10

        // ---------- LAY_TIT: titulo, busqueda, Mas filtros, Nuevo ----------
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 56
            spacing: 10
            Label { text: "Presupuestos"; font.pixelSize: 24; color: T.texto; Layout.leftMargin: 6 }
            Item { Layout.fillWidth: true }
            Image {   // BTN_BUS: lupa (dibujo BUS de la app)
                source: P.dibujo("BUS", "93t4hhss.vca")
                sourceSize.height: 20; fillMode: Image.PreserveAspectFit
                Layout.preferredWidth: 30; Layout.preferredHeight: 20
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: buscar() }
            }
            S.Campo {
                id: busca
                bloqueado: ocupado
                Layout.preferredWidth: 150
                placeholderText: ""
                ToolTip.visible: hovered && text === ""
                ToolTip.text: "Buscar por nombre, teléfono o CIF del cliente, por el nombre del comercial y por el nº documento"
                onTextEdited: tecleo.restart()
                onAccepted: { tecleo.stop(); buscar() }
                Keys.onDownPressed: { lista.forceActiveFocus(); if (lista.currentIndex < 0 && lista.count > 0) lista.currentIndex = 0 }
            }
            Button {   // BTN_MAS_FIL / BTN_MAS_FIL_ACT
                id: btnFil
                text: "Más filtros"
                enabled: !ocupado
                implicitHeight: 32
                leftPadding: 8; rightPadding: 10
                contentItem: RowLayout {
                    spacing: 6
                    S.Icono { nombre: btnFil.hovered || filtrosActivos ? "FIL_HOV" : "FIL"; reserva: ""; lado: 16 }
                    Label { text: btnFil.text; font.pixelSize: 14; color: btnFil.hovered || filtrosActivos ? T.texto : T.gris60 }
                }
                background: Rectangle {
                    radius: 5
                    color: btnFil.hovered || filtrosActivos ? T.gris50 : T.fondo
                    border.width: 2; border.color: color
                }
                onClicked: { filtros.cargar(); filtros.open() }
            }
            Button {   // BTN_ADD_SYG: pildora azul de 52, icono MAS de 32
                id: btnNuevo
                text: "Nuevo"
                enabled: !ocupado
                implicitHeight: 52; implicitWidth: 123
                contentItem: RowLayout {
                    spacing: 6
                    Item { Layout.fillWidth: true }
                    Image { source: P.dibujo("MAS", "93t4hhss.vca"); sourceSize.height: 32; fillMode: Image.PreserveAspectFit
                            Layout.preferredHeight: 32; Layout.preferredWidth: 32 }
                    Label { text: btnNuevo.text; font.pixelSize: 14; color: T.blanco }
                    Item { Layout.fillWidth: true }
                }
                background: Rectangle {
                    radius: 26
                    color: btnNuevo.hovered ? T.azul100 : T.azulBoton
                    border.width: 2; border.color: color
                }
                onClicked: pedir("NUEVO", "Completá el nuevo presupuesto…")
            }
        }
        Item { Layout.preferredHeight: 40 }   // ESP del nativo

        // ---------- LST: la lista ----------
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: T.blanco

            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                Row {   // QHeaderView::section: blanco, 12 px, gris-40, linea gris-20
                    id: cabecera
                    Layout.fillWidth: true
                    Layout.preferredHeight: 40
                    leftPadding: T.anchoCabVert
                    Repeater {
                        model: root.cols
                        Label {
                            width: modelData.w > 0 ? modelData.w : Math.max(120, cabecera.width - T.anchoCabVert - root.anchoFijo - 14)
                            height: 40
                            text: modelData.t
                            font.pixelSize: 12; color: T.suave
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: index === 0 || index === 3 ? Text.AlignHCenter : Text.AlignLeft
                            leftPadding: 2; rightPadding: 2
                        }
                    }
                    Rectangle { parent: cabecera; anchors.bottom: parent.bottom; width: parent.width; height: 1; color: T.linea }
                }

                ListView {
                    id: lista
                    objectName: "theListView"   // obligatorio: Velneo alimenta theListModel por este nombre
                    model: typeof theListModel !== "undefined" ? theListModel : null
                    signal selectionChanged(int index)
                    signal itemActivated(int index)
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    focus: true
                    currentIndex: -1
                    boundsBehavior: Flickable.StopAtBounds
                    keyNavigationEnabled: true
                    highlightMoveDuration: 0
                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    onCurrentIndexChanged: if (currentIndex >= 0) selectionChanged(currentIndex)
                    // la carga inicial (POS_INI -> BUS) no pasa por el timer: BUS llena la lista y DESPUES deja FIL_ACT/DEC_RED
                    onCountChanged: relee.restart()
                    Keys.onReturnPressed: if (currentIndex >= 0) itemActivated(currentIndex)
                    Keys.onEnterPressed: if (currentIndex >= 0) itemActivated(currentIndex)

                    delegate: Rectangle {
                        id: fila
                        width: lista.width
                        height: 48
                        readonly property bool elegida: ListView.isCurrentItem
                        color: elegida ? T.filaElegida : T.blanco
                        readonly property color tinta: elegida || zona.containsMouse ? T.negro : T.texto
                        Row {
                            anchors.fill: parent
                            leftPadding: T.anchoCabVert
                            Item {   // VND: imagen del vendedor (#CMR.IMG) o sus iniciales
                                width: root.cols[0].w; height: 48
                                Item {
                                    anchors.centerIn: parent; width: 32; height: 32; clip: true
                                    Image { id: imgCmr; anchors.fill: parent; source: decoration || ""
                                            fillMode: Image.PreserveAspectCrop; visible: status === Image.Ready }
                                }
                                Rectangle {
                                    visible: imgCmr.status !== Image.Ready
                                    anchors.centerIn: parent; width: 32; height: 32; radius: 16
                                    color: "#fee6ce"; border.width: 1; border.color: "#fdbb84"
                                    Label { anchors.centerIn: parent; text: root.iniciales(cmr); font.pixelSize: 14; color: "#c58d47" }
                                }
                            }
                            Label { width: root.cols[1].w; height: 48; text: display; color: fila.tinta; font.pixelSize: 14
                                    verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; leftPadding: 2 }
                            Label { width: Math.max(120, fila.width - T.anchoCabVert - root.anchoFijo - 14); height: 48; text: clt
                                    color: fila.tinta; font.pixelSize: 14; verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; leftPadding: 2 }
                            Row {   // FCH: icono de calendario (#EMP.TAB_AUX_ICO_COL_CAL.ICON) + fecha
                                width: root.cols[3].w; height: 48; spacing: 6
                                Image { anchors.verticalCenter: parent.verticalCenter; source: P.estatica("TAB_AUX_ICO", ico)
                                        sourceSize.height: 16; width: 16; height: 16; fillMode: Image.PreserveAspectFit }
                                Label { anchors.verticalCenter: parent.verticalCenter; text: root.fechaCorta(fch); color: fila.tinta; font.pixelSize: 14 }
                            }
                            Label { width: root.cols[4].w; height: 48; text: cif; color: fila.tinta; font.pixelSize: 14
                                    verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; leftPadding: 2 }
                            Label { width: root.cols[5].w; height: 48; text: tlf; color: fila.tinta; font.pixelSize: 14
                                    verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; leftPadding: 2 }
                            Label { width: root.cols[6].w; height: 48; text: eml; color: fila.tinta; font.pixelSize: 14
                                    verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; leftPadding: 2 }
                            Label { width: root.cols[7].w; height: 48; text: "$ " + P.numero(tot, root.decTot); color: fila.tinta; font.pixelSize: 14
                                    verticalAlignment: Text.AlignVCenter; leftPadding: 2 }
                            Item {   // EST: chip de la tabla estatica VTA_PRE_EST_G
                                width: root.cols[8].w; height: 48
                                Image { anchors.verticalCenter: parent.verticalCenter; source: P.estatica("VTA_PRE_EST_G", est)
                                        fillMode: Image.PreserveAspectFit; height: 24; sourceSize.height: 24 }
                            }
                        }
                        MouseArea {
                            id: zona
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            onClicked: { lista.currentIndex = index; lista.forceActiveFocus() }
                            onDoubleClicked: { lista.currentIndex = index; lista.itemActivated(index) }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 1; color: T.linea }
                RowLayout {   // pie: «Cantidad» bajo el vendedor y el total de filas bajo el Nº
                    Layout.fillWidth: true
                    Layout.preferredHeight: 48
                    spacing: 0
                    Item { Layout.preferredWidth: T.anchoCabVert }
                    Label { text: "Cantidad"; font.pixelSize: 12; color: T.suave; Layout.preferredWidth: root.cols[0].w
                            horizontalAlignment: Text.AlignRight; rightPadding: 6 }
                    Label { text: P.numero(lista.count, 0); font.pixelSize: 12; color: T.suave; Layout.fillWidth: true }
                    Label { visible: estadoMsg !== ""; text: estadoMsg; font.pixelSize: 12; color: T.textoRO; Layout.rightMargin: 12 }
                }
            }

            S.Vacio {
                anchors.centerIn: parent
                visible: lista.count === 0 && !ocupado
                texto: "No hay presupuestos con esta búsqueda."
            }
            BusyIndicator { anchors.centerIn: parent; visible: running
                            running: ocupado && (espera.accion === "BUSCAR" || espera.accion === "FILTRAR" || espera.accion === "BORRAR_FIL") }
        }
    }
    readonly property int anchoFijo: {
        var s = 0
        for (var i = 0; i < cols.length; i++) if (cols[i].w > 0) s += cols[i].w
        return s
    }

    FiltrosListado {   // «Mas filtros» (antes VTA_PRE_G_MEN_FIL nativo), debajo del boton
        id: filtros
        objectName: "filtros"
        listado: root
        parent: root
        x: Math.max(16, root.width - width - 30)
        y: 80
    }

    Shortcut { sequence: "Ctrl+F"; onActivated: { busca.forceActiveFocus(); busca.selectAll() } }
    Shortcut { sequence: "F5"; enabled: !ocupado; onActivated: buscar() }
    Shortcut { sequence: "Ctrl+N"; enabled: !ocupado; onActivated: pedir("NUEVO", "Completá el nuevo presupuesto…") }
}
