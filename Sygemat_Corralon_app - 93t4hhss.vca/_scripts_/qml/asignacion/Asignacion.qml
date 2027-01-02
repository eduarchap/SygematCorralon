import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Asignacion de mercaderia en QML (Velneo 38, programado con el MCP de la 38).
// Reemplaza al formulario nativo SAC_G_MEN (rejilla SAC_G sobre EXS_G). Molde de estilo: presupuesto/Listado.qml.
// Objeto: Lista QML SAC_G_LST_QML (tabla EXS_G) dentro del control LST de SAC_G_MEN_QML_CONT.
// La lista la carga el contenedor con los manejadores del nativo (BUS: buscador SAC_EXS_G -> Interfaz: Procesar LST).
// Roles de cada fila (Nombre en QML): display = SKU (#ART.REF) y nom, alm, mar, cat, lin, und, pdt, dis, com,
//   art, almid, emp (los tres ultimos son los ids para abrir el detalle).
// Acciones: setVar(ACCION / TXT_BUS) en la propia lista -> parentDataView().startTimer() -> QTIM del contenedor.
//   BUSCAR, FILTRAR, BORRAR_FIL, REFRESCAR, ELEGIR_ALM y ABRIR (copia del DBL_CLK nativo: lista de lineas de pedido
//   en estado I del articulo/almacen elegido, SAC_PED_LIN_I_G).
// Escala: ver sygemat/Escala.qml. Las pantallas se adaptan por ANCHO; el escalado de Windows lo aplica Qt.
Rectangle {
    id: root
    color: T.fondo
    implicitWidth: T.anchoMinimo
    implicitHeight: T.altoMinimo

    S.Escala { id: esc }
    readonly property var escala: esc   // para FiltrosAsignacion.qml (los ids no se ven desde otro archivo)

    property bool ocupado: false
    property string estadoMsg: ""
    property bool filtrosActivos: false   // el contenedor deja FIL_ACT al terminar cada BUS
    property int dec: 2                    // DEC_CAN_ART (decimales de las cantidades), lo deja el contenedor

    function leerFiltros() {
        try { filtrosActivos = theRoot.varToString("FIL_ACT") === "1" } catch (e) {}
        try { var d = parseInt(theRoot.varToString("DEC_CAN_ART")); dec = isNaN(d) ? 2 : d } catch (e2) {}
    }

    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }
    property bool busco: false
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

    // ABRIR: pasa al contenedor el articulo, almacen y empresa de la fila (setVar de la lista) y pide el detalle.
    function abrir(i) {
        if (ocupado || i < 0) return
        var f = lista.itemAtIndex(i)
        if (!f) return
        try {
            theRoot.setVar("SEL_ART", f.fila.art)
            theRoot.setVar("SEL_ALM", f.fila.almid)
            theRoot.setVar("SEL_EMP", f.fila.emp)
        } catch (e) { estadoMsg = "No se pudo abrir el detalle: " + e; return }
        detalleAbierto = true; abiertoEn = Date.now()
        pedir("ABRIR", "Abriendo pedidos del artículo…")
    }

    Timer {   // espera a que el contenedor procese (ACCION vuelve a "") y para su timer
        id: espera
        property int intentos: 0
        property string accion: ""
        property var alTerminar: null
        // ELEGIR_ALM y ABRIR dejan abierto un formulario nativo: se espera sin limite.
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

    // Al volver del detalle (asignar / liberar cambian pendiente y disponible) se vuelve a buscar. Mismo criterio
    // que Listado.qml: ventana activa de nuevo o raton que vuelve a pasar, ignorando el primer segundo y medio.
    property bool detalleAbierto: false
    property double abiertoEn: 0
    function alVolver() {
        if (!detalleAbierto || ocupado || Date.now() - abiertoEn < 1500) return
        detalleAbierto = false
        var fila = lista.currentIndex
        Qt.callLater(function () {
            pedir("REFRESCAR", "Actualizando…", function () { if (fila >= 0 && fila < lista.count) lista.currentIndex = fila })
        })
    }
    Connections {
        target: root.Window.window; ignoreUnknownSignals: true
        function onActiveChanged() { if (root.Window.window && root.Window.window.active) root.alVolver() }
        function onVisibleChanged() { if (root.Window.window && root.Window.window.visible) root.alVolver() }
    }
    HoverHandler { onHoveredChanged: if (hovered) root.alVolver() }

    // ---------- columnas de SAC_G (rejilla nativa) ----------
    // w > 0: ancho fijo en px de diseno (se escala con u); w = -1: se estira. min: ancho de la pantalla (area logica)
    // desde el que se muestra la columna; las secundarias se ocultan en vez de usar scroll horizontal.
    readonly property var todas: [
        { t: "SKU",             rol: "display", w: 90,  min: 0,    num: false },
        { t: "Almacén",         rol: "alm",     w: 100, min: 0,    num: false },
        { t: "Nombre",          rol: "nom",     w: -1,  min: 0,    num: false },
        { t: "Marca",           rol: "mar",     w: 110, min: 1400, num: false },
        { t: "Categoría",       rol: "cat",     w: 120, min: 1300, num: false },
        { t: "Línea",           rol: "lin",     w: 110, min: 1500, num: false },
        { t: "Und. Medida",     rol: "und",     w: 80,  min: 0,    num: false },
        { t: "Pte. de asignar", rol: "pdt",     w: 120, min: 0,    num: true  },
        { t: "Disponible",      rol: "dis",     w: 120, min: 0,    num: true  },
        { t: "Compr. en espera", rol: "com",    w: 130, min: 0,    num: true  }
    ]
    readonly property var cols: {
        var r = []
        for (var i = 0; i < todas.length; i++) if (width >= todas[i].min) r.push(todas[i])
        return r
    }
    readonly property real anchoFijo: {
        var s = 0
        for (var i = 0; i < cols.length; i++) if (cols[i].w > 0) s += esc.px(cols[i].w)
        return s
    }
    // ancho de la columna c dentro de una fila de ancho total w
    function anchoCol(c, w) {
        return c.w > 0 ? esc.px(c.w) : Math.max(esc.px(160), w - esc.px(T.anchoCabVert) - anchoFijo - esc.px(14))
    }
    function cantidad(v) { return v === undefined || v === null || v === "" ? "" : P.numero(Number(v), dec) }

    ColumnLayout {
        anchors.fill: parent
        anchors.leftMargin: esc.px(24); anchors.rightMargin: esc.px(30); anchors.topMargin: esc.px(16); anchors.bottomMargin: esc.px(8)
        spacing: esc.px(10)

        // ---------- LAY_TIT: titulo, busqueda, Mas filtros (sin «Nuevo»: no hay altas) ----------
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: esc.px(56)
            spacing: esc.px(10)
            Label { text: "Asignación de mercadería"; font.pixelSize: esc.fuenteTitulo; color: T.texto; Layout.leftMargin: esc.px(6) }
            Item { Layout.fillWidth: true }
            Image {   // lupa (dibujo BUS de la app)
                source: P.dibujo("BUS", "93t4hhss.vca")
                sourceSize.height: Math.round(esc.px(20) * esc.dpr); fillMode: Image.PreserveAspectFit
                Layout.preferredWidth: esc.px(30); Layout.preferredHeight: esc.px(20)
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { tecleo.stop(); root.buscar() } }
            }
            S.Campo {
                id: busca
                bloqueado: ocupado
                Layout.preferredWidth: esc.px(220)
                placeholderText: ""
                ToolTip.visible: hovered && text === ""
                ToolTip.text: "Buscar por nombre, descripción o referencia"
                onTextEdited: tecleo.restart()
                onAccepted: { tecleo.stop(); root.buscar() }
                Keys.onDownPressed: { lista.forceActiveFocus(); if (lista.currentIndex < 0 && lista.count > 0) lista.currentIndex = 0 }
            }
            Button {   // BTN_MAS_FIL / BTN_MAS_FIL_ACT
                id: btnFil
                text: "Más filtros"
                enabled: !ocupado
                implicitHeight: esc.px(32)
                leftPadding: esc.px(8); rightPadding: esc.px(10)
                contentItem: RowLayout {
                    spacing: esc.px(6)
                    S.Icono { nombre: btnFil.hovered || filtrosActivos ? "FIL_HOV" : "FIL"; reserva: ""; lado: esc.px(16) }
                    Label { text: btnFil.text; font.pixelSize: esc.fuente; color: btnFil.hovered || filtrosActivos ? T.texto : T.gris60 }
                }
                background: Rectangle {
                    radius: esc.px(5)
                    color: btnFil.hovered || filtrosActivos ? T.gris50 : T.fondo
                    border.width: 2; border.color: color
                }
                onClicked: { filtros.cargar(); filtros.open() }
            }
        }
        Item { Layout.preferredHeight: esc.px(40) }   // ESP del nativo

        // ---------- LST: la lista ----------
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            color: T.blanco

            ColumnLayout {
                anchors.fill: parent
                spacing: 0
                Row {   // cabecera: blanca, gris-40, linea gris-20
                    id: cabecera
                    Layout.fillWidth: true
                    Layout.preferredHeight: esc.px(40)
                    leftPadding: esc.px(T.anchoCabVert)
                    Repeater {
                        model: root.cols
                        Label {
                            width: root.anchoCol(modelData, cabecera.width)
                            height: esc.px(40)
                            text: modelData.t
                            font.pixelSize: esc.fuenteChica; color: T.suave
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: modelData.num ? Text.AlignRight : Text.AlignLeft
                            leftPadding: esc.px(2); rightPadding: modelData.num ? esc.px(12) : esc.px(2)
                            elide: Text.ElideRight
                        }
                    }
                    Rectangle { parent: cabecera; anchors.bottom: parent.bottom; width: parent.width; height: esc.fino; color: T.linea }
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
                    // la carga inicial (POS_INI -> BUS) no pasa por el timer: BUS llena la lista y DESPUES deja FIL_ACT
                    onCountChanged: relee.restart()
                    Keys.onReturnPressed: if (currentIndex >= 0) root.abrir(currentIndex)
                    Keys.onEnterPressed: if (currentIndex >= 0) root.abrir(currentIndex)

                    delegate: Rectangle {
                        id: fs
                        readonly property var fila: model
                        width: lista.width
                        height: esc.px(48)
                        readonly property bool elegida: ListView.isCurrentItem
                        color: elegida ? T.filaElegida : (zona.containsMouse ? T.filaHover : T.blanco)
                        readonly property color tinta: elegida || zona.containsMouse ? T.negro : T.texto
                        Row {
                            anchors.fill: parent
                            leftPadding: esc.px(T.anchoCabVert)
                            Repeater {
                                model: root.cols
                                Label {
                                    readonly property var c: modelData
                                    readonly property var v: fs.fila[c.rol]
                                    readonly property real nv: c.num ? Number(v) : 0
                                    width: root.anchoCol(c, fs.width); height: esc.px(48)
                                    text: c.num ? root.cantidad(v) : (v === undefined || v === null ? "" : "" + v)
                                    font.pixelSize: esc.fuente
                                    font.bold: c.rol === "pdt" && nv > 0
                                    color: c.rol === "pdt" && nv > 0 ? T.naranja
                                         : (c.rol === "dis" && nv <= 0 ? T.peligro : fs.tinta)
                                    verticalAlignment: Text.AlignVCenter
                                    horizontalAlignment: c.num ? Text.AlignRight : Text.AlignLeft
                                    elide: Text.ElideRight
                                    leftPadding: esc.px(2); rightPadding: c.num ? esc.px(12) : esc.px(2)
                                    ToolTip.visible: c.rol === "nom" && truncated && cel.containsMouse
                                    ToolTip.text: text
                                    MouseArea { id: cel; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                                }
                            }
                        }
                        Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: esc.fino; color: T.linea; opacity: 0.6 }
                        MouseArea {
                            id: zona
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            onClicked: { lista.currentIndex = index; lista.forceActiveFocus() }
                            onDoubleClicked: { lista.currentIndex = index; root.abrir(index) }
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: esc.fino; color: T.linea }
                RowLayout {   // pie: «Cantidad: N» (como el pie de SAC_G)
                    Layout.fillWidth: true
                    Layout.preferredHeight: esc.px(48)
                    spacing: 0
                    Item { Layout.preferredWidth: esc.px(T.anchoCabVert) }
                    Label { text: "Cantidad: " + P.numero(lista.count, 0); font.pixelSize: esc.fuenteChica; color: T.suave; Layout.fillWidth: true; leftPadding: esc.px(2) }
                    Label { visible: estadoMsg !== ""; text: estadoMsg; font.pixelSize: esc.fuenteChica; color: T.textoRO; Layout.rightMargin: esc.px(12) }
                }
            }

            S.Vacio {
                anchors.centerIn: parent
                visible: lista.count === 0 && !ocupado
                texto: busca.text !== "" || filtrosActivos ? "No hay artículos pendientes de asignar con esta búsqueda." : "No hay artículos pendientes de asignar."
            }
            BusyIndicator { anchors.centerIn: parent; visible: running
                            running: ocupado && (espera.accion === "BUSCAR" || espera.accion === "FILTRAR" || espera.accion === "BORRAR_FIL") }
        }
    }

    FiltrosAsignacion {   // «Mas filtros» (antes el combo ALM del nativo), debajo del boton
        id: filtros
        objectName: "filtros"
        listado: root
        parent: root
        x: Math.max(esc.px(16), root.width - width - esc.px(30))
        y: esc.px(80)
    }

    Shortcut { sequence: "Ctrl+F"; onActivated: { busca.forceActiveFocus(); busca.selectAll() } }
    Shortcut { sequence: "F5"; enabled: !ocupado; onActivated: root.buscar() }
}
