import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Reposicion de mercaderia por articulo en QML (Velneo 38, programado con el MCP de la 38).
// Reemplaza la rejilla REP_MER_POR_ART_G dentro del formulario REP_MER_ART_G (control LST).
// El formulario padre (REP_MER_G_MEN) sigue poniendo titulo, proveedor y «Mas filtros»; el formulario REP_MER_ART_G
// carga la lista con su BUS_ART nativo (cortarlista + cestaaddlistacurso) y «Gen. O.C» sigue siendo el boton nativo.
// Roles (Nombre en QML): display = SKU (#ART.REF) y nom, prv, cnd, alm, exs, com, esp, dis, glo, rec, teo, bas,
//   acom, ven, ped, art (id del articulo para abrir la ficha).
// Molde de estilo: asignacion/Asignacion.qml. Se adapta por ANCHO (columnas secundarias se ocultan).
Rectangle {
    id: root
    color: T.blanco
    implicitWidth: T.anchoMinimo
    implicitHeight: 300

    S.Escala { id: esc }

    // w > 0: ancho fijo (se escala con u); w = -1: se estira. min: ancho desde el que se muestra la columna.
    readonly property var todas: [
        { t: "SKU",          rol: "display", w: 90,  min: 0,    num: false },
        { t: "Nombre",       rol: "nom",     w: -1,  min: 0,    num: false },
        { t: "Proveedor",    rol: "prv",     w: 150, min: 1300, num: false },
        { t: "Cnd. stock",   rol: "cnd",     w: 90,  min: 1500, num: false },
        { t: "Almacén",      rol: "alm",     w: 100, min: 0,    num: false },
        { t: "Depósito",     rol: "exs",     w: 80,  min: 0,    num: true  },
        { t: "A",            rol: "com",     w: 60,  min: 1200, num: true  },
        { t: "SA",           rol: "esp",     w: 60,  min: 1400, num: true  },
        { t: "D",            rol: "dis",     w: 70,  min: 0,    num: true  },
        { t: "D GLO",        rol: "glo",     w: 70,  min: 1300, num: true  },
        { t: "PR",           rol: "rec",     w: 60,  min: 1400, num: true  },
        { t: "Teórica",      rol: "teo",     w: 80,  min: 1500, num: true  },
        { t: "Stock base",   rol: "bas",     w: 90,  min: 1300, num: true  },
        { t: "A comprar",    rol: "acom",    w: 100, min: 0,    num: true  },
        { t: "AV",           rol: "ven",     w: 60,  min: 1400, num: true  },
        { t: "PP",           rol: "ped",     w: 60,  min: 1500, num: true  }
    ]
    // ---- preferencias del usuario: columnas visibles y anchos (se guardan por usuario/puesto) ----
    property var vis: ({})    // rol -> true/false; sin entrada = por defecto (segun el ancho de pantalla)
    property var anch: ({})   // rol -> ancho en px de diseno; sin entrada = el de la tabla
    property var ajustes: null
    property real zoom: 1.0   // 0.7 .. 1.6 (botones + / -, Ctrl + rueda, Ctrl +/-/0)
    function pz(n) { return esc.px(n) * zoom }
    function setZoom(z) { zoom = Math.round(Math.max(0.4, Math.min(1.6, z)) * 10) / 10; guardar() }
    function esVisible(c) { return vis[c.rol] !== undefined ? vis[c.rol] : width >= c.min }
    // ancho minimo que necesita cada columna para NO cortar el texto (valor mas largo visto y titulo), en px de diseno.
    // Lo informan las celdas y la cabecera; solo crece. Los anchos nunca bajan de ahi, ni por defecto ni arrastrando.
    property var nec: ({})
    property var necPend: ({})
    // Las celdas informan su ancho en tanda: un solo recalculo por lote (antes cada celda reasignaba nec y todo se
    // reevaluaba cientos de veces al mostrar u ocultar una columna: eso era la lentitud).
    function reportar(rol, iw) {
        var d = Math.ceil(iw / (esc.px(1) * zoom)) + 2
        if (d > (nec[rol] || 0) && d > (necPend[rol] || 0)) { necPend[rol] = d; aplicaNec.restart() }
    }
    Timer {
        id: aplicaNec
        interval: 80
        onTriggered: {
            var o = copia(nec)
            for (var k in necPend) if (necPend[k] > (o[k] || 0)) o[k] = necPend[k]
            necPend = ({}); nec = o
        }
    }
    function wDe(c) {
        var b = anch[c.rol] !== undefined ? anch[c.rol] : c.w
        return b > 0 ? Math.max(b, nec[c.rol] || 0) : b
    }
    function copia(o) { var r = {}; for (var k in o) r[k] = o[k]; return r }

    // ---- vista del usuario: columnas visibles, anchos, ORDEN y zoom --------------------------------------------
    // Se guarda por usuario en la tabla VIS_REJ_QML (via el contenedor: ACCION GUARDAR_VISTA / CARGAR_VISTA, JSON en la
    // variable VIS_JSON de la lista). Si el contenedor no soporta esas acciones, queda el respaldo local (Qt.labs.settings).
    property string pantalla: "REPOSICION"
    property var orden: []        // roles en el orden elegido; los que falten van al final en su orden de fabrica
    property bool aplicando: false
    readonly property var ordenadas: {
        var r = [], vistos = ({})
        for (var i = 0; i < orden.length; i++)
            for (var j = 0; j < todas.length; j++)
                if (todas[j].rol === orden[i] && !vistos[orden[i]]) { r.push(todas[j]); vistos[orden[i]] = true }
        for (var k = 0; k < todas.length; k++) if (!vistos[todas[k].rol]) r.push(todas[k])
        return r
    }
    function vistaJson() { return JSON.stringify({ v: 1, vis: vis, anch: anch, orden: orden, z: zoom }) }
    function aplicarVista(txt) {
        if (!txt) return false
        try {
            var d = JSON.parse(txt)
            aplicando = true
            vis = d.vis || ({}); anch = d.anch || ({}); orden = d.orden || []
            if (d.z) zoom = Math.max(0.4, Math.min(1.6, d.z))
            aplicando = false
            return true
        } catch (e) { aplicando = false; return false }
    }
    property bool sucia: false         // hay cambios sin guardar
    property string estadoVista: ""
    function guardar() {               // cada cambio solo marca «sin guardar»; se graba con el boton «Guardar vista»
        if (aplicando) return
        sucia = true; estadoVista = ""
    }
    function guardarVista() {
        try { theRoot.setVar("VIS_JSON", vistaJson()) } catch (e) { estadoVista = "No se pudo guardar"; return }
        if (pedirAlContenedor("GUARDAR_VISTA")) { sucia = false; estadoVista = "Vista guardada" }
        else estadoVista = "No se pudo guardar"
    }
    function setVis(c, v) { var o = copia(vis); o[c.rol] = v; vis = o; guardar() }
    function setAncho(c, w) { var o = copia(anch); o[c.rol] = Math.round(Math.max(40, w)); anch = o; guardar() }
    // ---- arrastrar los titulos de la cabecera para reordenar columnas ----
    property string arrastrandoRol: ""
    property real ghostX: 0
    property int destino: -1       // indice (entre las columnas visibles) ANTES del cual se inserta; cols.length = al final
    function xDeCol(j) {
        var x = esc.px(T.anchoCabVert)
        for (var i = 0; i < j && i < cols.length; i++) x += anchoCol(cols[i], cabecera.width)
        return x
    }
    function destinoEn(x) {
        var acc = esc.px(T.anchoCabVert)
        for (var i = 0; i < cols.length; i++) {
            var w = anchoCol(cols[i], cabecera.width)
            if (x < acc + w / 2) return i
            acc += w
        }
        return cols.length
    }
    function moverA(rol, j) {
        if (j < 0) return
        var ref = j < cols.length ? cols[j].rol : null
        if (ref === rol) return
        var l = []
        for (var i = 0; i < ordenadas.length; i++) l.push(ordenadas[i].rol)
        var p = l.indexOf(rol)
        if (p < 0) return
        l.splice(p, 1)
        var q = ref === null ? l.length : l.indexOf(ref)
        if (q < 0) return
        l.splice(q, 0, rol)
        orden = l; guardar()
    }
    // Vista por defecto: vuelve columnas, anchos, orden y zoom a los de fabrica y LA GRABA (si no, al reabrir volveria la guardada).
    readonly property bool personalizada: Object.keys(vis).length > 0 || Object.keys(anch).length > 0 || orden.length > 0 || zoom !== 1.0
    function restablecer() {
        aplicando = true
        vis = ({}); anch = ({}); orden = []; zoom = 1.0
        aplicando = false
        guardarVista()
    }

    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }
    function pedirAlContenedor(accion) {
        try {
            var c = contenedor()
            if (!c || !c.startTimer) return false
            theRoot.setVar("ACCION", accion)
            c.startTimer(100)
            return true
        } catch (e) { return false }
    }
    Timer {   // al abrir: pide la vista guardada y la aplica cuando el contenedor la deja en VIS_JSON
        id: bajar
        property int intentos: 0
        interval: 300
        repeat: true
        onTriggered: {
            intentos++
            var pendiente = "?"
            try { pendiente = theRoot.varToString("ACCION") } catch (e) {}
            if (pendiente === "" || intentos > 10) {
                stop()
                if (pendiente === "") {
                    try { root.aplicarVista(theRoot.varToString("VIS_JSON")) } catch (e2) {}
                }
            }
        }
    }
    Timer {
        id: arranque
        interval: 600; running: true
        onTriggered: { if (root.pedirAlContenedor("CARGAR_VISTA")) bajar.restart() }
    }

    readonly property var cols: {
        var r = []
        for (var i = 0; i < ordenadas.length; i++) if (esVisible(ordenadas[i])) r.push(ordenadas[i])
        return r
    }
    readonly property bool hayEstira: { for (var i = 0; i < cols.length; i++) if (wDe(cols[i]) <= 0) return true; return false }
    readonly property real anchoFijo: {
        var s = 0
        for (var i = 0; i < cols.length; i++) if (wDe(cols[i]) > 0) s += pz(wDe(cols[i]))
        return s
    }
    // ancho total del contenido: si no entra, aparece scroll horizontal
    readonly property real anchoContenido: Math.max(width, esc.px(T.anchoCabVert) + anchoFijo + (hayEstira ? pz(160) : 0) + esc.px(14))
    function anchoCol(c, w) {
        if (!esVisible(c)) return 0
        return wDe(c) > 0 ? pz(wDe(c)) : Math.max(pz(160), w - esc.px(T.anchoCabVert) - anchoFijo - esc.px(14))
    }
    // medidas de la fila calculadas una vez (no por celda)
    readonly property real altoFila: pz(48)
    readonly property real tamTexto: esc.fuente * zoom
    readonly property real padCelda: esc.px(2)
    readonly property real padNum: esc.px(12)
    // rol -> ancho (0 = oculta). Las celdas existen siempre: mostrar u ocultar una columna solo cambia el ancho.
    readonly property var anchos: {
        var r = ({})
        for (var i = 0; i < ordenadas.length; i++) r[ordenadas[i].rol] = anchoCol(ordenadas[i], anchoContenido)
        return r
    }
    function cantidad(v) { return v === undefined || v === null || v === "" ? "" : P.numero(Number(v), 2) }

    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        RowLayout {   // barra: elegir columnas
            Layout.fillWidth: true
            Layout.preferredHeight: esc.px(34)
            Item { Layout.fillWidth: true }
            Button {
                id: btnMenos
                text: "−"
                enabled: root.zoom > 0.4
                implicitWidth: esc.px(30); implicitHeight: esc.px(28)
                contentItem: Label { text: btnMenos.text; font.pixelSize: esc.fuente; color: T.gris60; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { radius: esc.px(5); color: btnMenos.hovered ? T.gris50 : T.fondo }
                onClicked: root.setZoom(root.zoom - 0.1)
                ToolTip.visible: hovered; ToolTip.text: "Reducir (Ctrl -)"
            }
            Button {
                id: btnPct
                text: Math.round(root.zoom * 100) + "%"
                implicitWidth: esc.px(52); implicitHeight: esc.px(28)
                contentItem: Label { text: btnPct.text; font.pixelSize: esc.fuenteChica; color: T.gris60; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { radius: esc.px(5); color: btnPct.hovered ? T.gris50 : T.fondo }
                onClicked: root.setZoom(1.0)
                ToolTip.visible: hovered; ToolTip.text: "Volver a 100% (Ctrl 0)"
            }
            Button {
                id: btnMas
                text: "+"
                enabled: root.zoom < 1.6
                implicitWidth: esc.px(30); implicitHeight: esc.px(28)
                Layout.rightMargin: esc.px(10)
                contentItem: Label { text: btnMas.text; font.pixelSize: esc.fuente; color: T.gris60; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                background: Rectangle { radius: esc.px(5); color: btnMas.hovered ? T.gris50 : T.fondo }
                onClicked: root.setZoom(root.zoom + 0.1)
                ToolTip.visible: hovered; ToolTip.text: "Ampliar (Ctrl +)"
            }
            Label { text: root.estadoVista; visible: text !== ""; font.pixelSize: esc.fuenteChica; color: T.suave; Layout.rightMargin: esc.px(8) }
            Button {
                id: btnGuardar
                text: "Guardar vista"
                enabled: root.sucia
                implicitHeight: esc.px(28)
                Layout.rightMargin: esc.px(8)
                leftPadding: esc.px(10); rightPadding: esc.px(10)
                contentItem: Label { text: btnGuardar.text; font.pixelSize: esc.fuenteChica; color: btnGuardar.enabled ? T.texto : T.suave }
                background: Rectangle { radius: esc.px(5); color: btnGuardar.enabled && btnGuardar.hovered ? T.gris50 : T.fondo }
                onClicked: root.guardarVista()
                ToolTip.visible: hovered; ToolTip.text: "Guarda columnas, orden, anchos y zoom para tu usuario"
            }
            Button {
                id: btnDef
                text: "Vista por defecto"
                enabled: root.personalizada
                implicitHeight: esc.px(28)
                Layout.rightMargin: esc.px(8)
                leftPadding: esc.px(10); rightPadding: esc.px(10)
                contentItem: Label { text: btnDef.text; font.pixelSize: esc.fuenteChica; color: btnDef.enabled ? (btnDef.hovered ? T.texto : T.gris60) : T.suave }
                background: Rectangle { radius: esc.px(5); color: btnDef.enabled && btnDef.hovered ? T.gris50 : T.fondo }
                onClicked: root.restablecer()
                ToolTip.visible: hovered; ToolTip.text: "Vuelve a las columnas, anchos, orden y zoom originales y lo guarda"
            }
            Button {
                id: btnCol
                text: "Columnas"
                implicitHeight: esc.px(28)
                Layout.rightMargin: esc.px(12)
                leftPadding: esc.px(10); rightPadding: esc.px(10)
                contentItem: Label { text: btnCol.text; font.pixelSize: esc.fuenteChica; color: btnCol.hovered ? T.texto : T.gris60 }
                background: Rectangle { radius: esc.px(5); color: btnCol.hovered ? T.gris50 : T.fondo }
                onClicked: popCol.open()
            }
        }
        Flickable {
            id: horiz
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: root.anchoContenido
            contentHeight: height
            clip: true
            flickableDirection: Flickable.HorizontalFlick
            boundsBehavior: Flickable.StopAtBounds
            // barra siempre visible cuando las columnas no entran; Shift + rueda tambien mueve de costado
            ScrollBar.horizontal: ScrollBar {
                policy: horiz.contentWidth > horiz.width + 1 ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                height: esc.px(12)
            }
            WheelHandler {
                acceptedModifiers: Qt.ShiftModifier
                onWheel: function (e) {
                    horiz.contentX = Math.max(0, Math.min(horiz.contentWidth - horiz.width, horiz.contentX - e.angleDelta.y))
                }
            }
            ColumnLayout {
                width: root.anchoContenido
                height: horiz.height
                spacing: 0
        Row {   // cabecera: blanca, gris-40, linea gris-20
            id: cabecera
            Layout.fillWidth: true
            Layout.preferredHeight: pz(40)
            leftPadding: esc.px(T.anchoCabVert)
            Repeater {
                model: root.ordenadas
                Label {
                    width: root.anchoCol(modelData, cabecera.width)
                    visible: width > 0
                    height: pz(40)
                    text: modelData.t
                    font.pixelSize: esc.fuenteChica * zoom; color: T.suave
                    verticalAlignment: Text.AlignVCenter
                    horizontalAlignment: modelData.num ? Text.AlignRight : Text.AlignLeft
                    leftPadding: esc.px(2); rightPadding: modelData.num ? esc.px(12) : esc.px(2)
                    elide: Text.ElideRight
                    onImplicitWidthChanged: root.reportar(modelData.rol, implicitWidth + esc.px(8))
                    Component.onCompleted: root.reportar(modelData.rol, implicitWidth + esc.px(8))
                    opacity: root.arrastrandoRol === modelData.rol ? 0.35 : 1
                    MouseArea {   // el titulo: arrastrar para mover la columna a donde se quiera
                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                        anchors.right: parent.right; anchors.rightMargin: esc.px(8)
                        cursorShape: root.arrastrandoRol === modelData.rol ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        preventStealing: true
                        property real px0: 0
                        property bool mov: false
                        function fin() { if (mov) root.moverA(modelData.rol, root.destino); mov = false; root.arrastrandoRol = ""; root.destino = -1 }
                        onPressed: function (m) { px0 = m.x; mov = false }
                        onPositionChanged: function (m) {
                            if (!pressed) return
                            if (!mov && Math.abs(m.x - px0) > esc.px(6)) { mov = true; root.arrastrandoRol = modelData.rol }
                            if (mov) { var px = mapToItem(cabecera, m.x, 0).x; root.ghostX = px; root.destino = root.destinoEn(px) }
                        }
                        onReleased: fin()
                        onCanceled: fin()
                    }
                    MouseArea {   // borde derecho: arrastrar para cambiar el ancho
                        anchors.right: parent.right
                        width: esc.px(8); height: parent.height
                        cursorShape: Qt.SplitHCursor
                        preventStealing: true
                        property real x0: 0
                        property real w0: 0
                        onPressed: function (m) { x0 = mapToItem(root, m.x, 0).x; w0 = parent.width }
                        onPositionChanged: function (m) {
                            if (pressed) root.setAncho(modelData, (w0 + mapToItem(root, m.x, 0).x - x0) / (esc.px(1) * zoom))
                        }
                        Rectangle { anchors.right: parent.right; width: esc.fino; height: parent.height * 0.5; anchors.verticalCenter: parent.verticalCenter; color: T.linea }
                    }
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
            cacheBuffer: root.altoFila * 15   // prepara filas fuera de pantalla: el scroll no se corta al crear celdas
            ScrollBar.vertical: ScrollBar {
                // siempre visible si hay mas filas que las que entran (con la rueda por pasos nunca se «activa»)
                policy: lista.contentHeight > lista.height + 1 ? ScrollBar.AlwaysOn : ScrollBar.AlwaysOff
                width: esc.px(12)
            }
            // rueda por pasos (3 filas por muesca), sin inercia: responde al instante aunque se gire rapido
            WheelHandler {
                acceptedModifiers: Qt.NoModifier
                onWheel: function (e) {
                    lista.cancelFlick()
                    var d = -(e.angleDelta.y / 120) * root.altoFila * 3
                    var max = Math.max(lista.originY, lista.originY + lista.contentHeight - lista.height)
                    lista.contentY = Math.max(lista.originY, Math.min(max, lista.contentY + d))
                }
            }
            onCurrentIndexChanged: if (currentIndex >= 0) selectionChanged(currentIndex)
            Keys.onReturnPressed: if (currentIndex >= 0) itemActivated(currentIndex)
            Keys.onEnterPressed: if (currentIndex >= 0) itemActivated(currentIndex)

            delegate: Rectangle {
                id: fs
                readonly property var fila: model
                width: lista.width
                height: root.altoFila
                readonly property bool elegida: ListView.isCurrentItem
                color: elegida ? T.filaElegida : (zona.containsMouse ? T.filaHover : T.blanco)
                readonly property color tinta: elegida || zona.containsMouse ? T.negro : T.texto
                Row {
                    anchors.fill: parent
                    leftPadding: esc.px(T.anchoCabVert)
                    Repeater {
                        model: root.ordenadas
                        Text {   // Text liviano (sin estilo de Label), sin MouseArea ni tooltip por celda
                            readonly property var c: modelData
                            readonly property var v: fs.fila[c.rol]
                            width: root.anchos[c.rol] !== undefined ? root.anchos[c.rol] : 0; height: root.altoFila
                            visible: width > 0
                            text: c.num ? root.cantidad(v) : (v === undefined || v === null ? "" : "" + v)
                            font.pixelSize: root.tamTexto
                            font.bold: c.rol === "acom" && Number(v) !== 0
                            // como la rejilla nativa: A comprar rojo si > 0 y verde si < 0
                            color: c.rol === "acom" ? (Number(v) > 0 ? T.peligro : (Number(v) < 0 ? "#008000" : fs.tinta)) : fs.tinta
                            verticalAlignment: Text.AlignVCenter
                            horizontalAlignment: c.num ? Text.AlignRight : Text.AlignLeft
                            elide: Text.ElideRight
                            leftPadding: root.padCelda; rightPadding: c.num ? root.padNum : root.padCelda
                            Component.onCompleted: if (c.num && width > 0) root.reportar(c.rol, implicitWidth)
                            onVisibleChanged: if (visible && c.num) root.reportar(c.rol, implicitWidth)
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
                    onDoubleClicked: { lista.currentIndex = index; lista.itemActivated(index) }
                }
            }
        }

            }   // ColumnLayout interno
        }   // Flickable
        Rectangle { Layout.fillWidth: true; Layout.preferredHeight: esc.fino; color: T.linea }
        RowLayout {   // pie: «Cantidad: N» (sysListSize del pie nativo)
            Layout.fillWidth: true
            Layout.preferredHeight: esc.px(40)
            spacing: 0
            Item { Layout.preferredWidth: esc.px(T.anchoCabVert) }
            Label { text: "Cantidad: " + P.numero(lista.count, 0); font.pixelSize: esc.fuenteChica; color: T.suave; Layout.fillWidth: true; leftPadding: esc.px(2) }
        }
    }

    Shortcut { sequences: ["Ctrl++", "Ctrl+="]; onActivated: root.setZoom(root.zoom + 0.1) }
    Shortcut { sequence: "Ctrl+-"; onActivated: root.setZoom(root.zoom - 0.1) }
    Shortcut { sequence: "Ctrl+0"; onActivated: root.setZoom(1.0) }
    WheelHandler {
        acceptedModifiers: Qt.ControlModifier
        onWheel: function (e) { root.setZoom(root.zoom + (e.angleDelta.y > 0 ? 0.1 : -0.1)) }
    }

    Item {   // capa de arrastre sobre la cabecera: guia de destino y titulo que acompana al mouse
        parent: horiz.contentItem
        z: 100
        x: 0; y: 0
        width: root.anchoContenido; height: pz(40)
        visible: root.arrastrandoRol !== ""
        Rectangle {   // guia de destino: linea fina entre columnas
            visible: root.destino >= 0
            x: root.xDeCol(Math.max(0, root.destino)) - width / 2
            y: esc.px(6)
            width: esc.fino * 2; height: parent.height - esc.px(12)
            color: T.suave
        }
        Rectangle {   // titulo que acompana al mouse: chip blanco con borde fino
            x: root.ghostX - width / 2; y: esc.px(8)
            width: gt.implicitWidth + esc.px(16); height: parent.height - esc.px(16)
            radius: esc.px(4); color: T.blanco; border.color: T.borde; border.width: esc.fino; opacity: 0.92
            Label { id: gt; anchors.centerIn: parent; font.pixelSize: esc.fuenteChica * root.zoom; color: T.texto
                text: { for (var i = 0; i < root.todas.length; i++) if (root.todas[i].rol === root.arrastrandoRol) return root.todas[i].t; return "" } }
        }
    }

    S.Vacio {
        anchors.centerIn: parent
        visible: lista.count === 0
        texto: "No hay artículos para reponer con estos filtros."
    }

    Popup {
        id: popCol
        x: root.width - width - esc.px(12); y: esc.px(34)
        width: esc.px(240)
        padding: esc.px(14)
        modal: true; dim: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle { color: T.blanco; radius: esc.px(8); border.color: T.borde; border.width: esc.fino }
        contentItem: ColumnLayout {
            spacing: esc.px(2)
            Label { text: "Columnas visibles"; font.pixelSize: esc.fuenteChica; color: T.suave; Layout.bottomMargin: esc.px(2) }
            Label { text: "Para ordenar, arrastrá los títulos de la rejilla."; font.pixelSize: esc.fuenteChica; color: T.suave; Layout.bottomMargin: esc.px(4); wrapMode: Text.WordWrap; Layout.fillWidth: true }
            Repeater {
                model: root.ordenadas
                CheckBox {
                    text: modelData.t
                    checked: root.esVisible(modelData)
                    font.pixelSize: esc.fuente
                    onToggled: root.setVis(modelData, checked)
                }
            }
            Button {
                text: "Vista por defecto"
                enabled: root.personalizada
                Layout.topMargin: esc.px(6)
                onClicked: { root.restablecer(); popCol.close() }
            }
        }
    }
}
