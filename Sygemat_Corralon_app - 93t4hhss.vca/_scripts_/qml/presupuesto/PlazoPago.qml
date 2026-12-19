import QtQuick
import QtQml
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Velneo 38 + MCP 38. Plazo de pago del analisis en QML: copia del dialogo nativo VTA_PRE_ANA_PRV_PLZ_COB_G (ola 4a, ~640x520)
// con el detalle de cuota VTA_PRE_ANA_PLZ_DE_COB_G resuelto dentro del QML (mini dialogo de edicion / baja).
// Lee: auxModels proveedores (id, prv, nombre, porPar, diaPag) y cuotas (id, imp, dia).
// Variables del contenedor VTA_PRE_ANA_PRV_PLZ_COB_QML_CONT: FPG_PRV, CAL_PLZ_PAG, CAL_PLZ_COB, PUEDE_CUO, MSG, DEC_IMP.
// Escritura: setVar(NUE_ID / NUE_IMP / NUE_DIA, ACCION) -> parentDataView().startTimer() -> QTIM_PLZ del contenedor:
//   FPG_PRV -> forma de pago del proveedor NUE_ID        DIA_PAG -> dias de pago NUE_DIA del proveedor NUE_ID (+ CALCULAR)
//   CALCULAR -> plazos de pago y cobro                   CUO_ALTA -> NUE_IMP, NUE_DIA (+ CALCULAR)
//   CUO_MOD -> NUE_ID, NUE_IMP (el actual, sin cambios), NUE_DIA (editado: el nativo solo deja editar Dias)
//   CUO_BAJA -> NUE_ID (boton Eliminar del minidialogo: borra y suma el importe a la cuota 1)
//   CUO_ELI -> NUE_ID (papelera de la rejilla: borra cualquier cuota, incluida la 1, sin permiso y sin sumar el importe a la cuota 1)
//   ACEPTAR / VOLVER -> comandos de BTN_ACE / BTN_CNC_SYG
// Despues de cada accion: si MSG no esta vacia se muestra como error y se limpia con setVar; se recargan proveedores y cuotas.
Rectangle {
    id: root
    implicitWidth: 640; implicitHeight: 520
    color: T.blanco

    // ---------- utilidades ----------
    function variable(nombre) { try { return ("" + theRoot.varToString(nombre)).trim() } catch (e) { return "" } }
    function numVar(nombre, defecto) {
        var s = variable(nombre)
        if (s === "") return defecto
        var x = Number(s.replace(",", "."))
        return isNaN(x) ? defecto : x
    }
    // "14.736,06" / "14736,06" / "14736.06" -> 14736.06 ; "" -> NaN
    function leerNumero(txt) {
        var s = ("" + txt).trim().replace(/\s/g, "")
        if (s === "") return NaN
        if (s.indexOf(",") >= 0) s = s.split(".").join("").replace(",", ".")
        return Number(s)
    }
    function num(v, dec) { return P.numero(v, dec) }

    // ---------- datos ----------
    property int decImp: 2
    property string fpgPrv: ""
    property real plzPag: 0
    property real plzCob: 0
    property bool puedeCuo: true      // PUEDE_CUO: el usuario no tiene el bloqueo vbase.mant.mar.no
    property real prvElegido: 0
    property bool ocupado: false
    property bool esError: false
    property string estadoMsg: ""
    property var cola: []

    function leerVars() {
        decImp = Math.round(numVar("DEC_IMP", decImp))
        fpgPrv = variable("FPG_PRV")
        plzPag = numVar("CAL_PLZ_PAG", 0)
        plzCob = numVar("CAL_PLZ_COB", 0)
        puedeCuo = variable("PUEDE_CUO") !== "0"
    }
    function recargarModelos() {
        try { theRoot.LoadAuxModel("proveedores"); theRoot.LoadAuxModel("cuotas") } catch (e) {}
    }
    function refrescar() { leerVars(); recargarModelos() }
    function cuotaEditable(id) { return Number(id) !== 1 && puedeCuo }

    // ---------- protocolo con el contenedor ----------
    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }
    // acciones que cierran el dialogo: sin limite de espera
    readonly property var accionesUI: ["ACEPTAR", "VOLVER"]
    readonly property var mensajes: ({ FPG_PRV: "Leyendo la forma de pago…", DIA_PAG: "Guardando los días de pago…", CALCULAR: "Calculando los plazos…",
                                       CUO_ALTA: "Agregando la cuota…", CUO_MOD: "Modificando la cuota…", CUO_BAJA: "Eliminando la cuota…", CUO_ELI: "Eliminando la cuota…",
                                       ACEPTAR: "Aceptando…", VOLVER: "Volviendo…" })
    // valores: { NUE_X: valor, ... } se pasan antes de la accion
    function pedir(accion, valores) {
        if (ocupado) { cola = cola.concat([{ a: accion, v: valores || {} }]); return }
        try {
            var v = valores || {}
            for (var k in v) theRoot.setVar(k, v[k])
            theRoot.setVar("ACCION", accion)
        } catch (e) { esError = true; estadoMsg = "No se pudieron pasar los datos: " + e; return }
        var c = contenedor()
        if (!c || !c.startTimer) { esError = true; estadoMsg = "No encuentro el formulario contenedor."; return }
        ocupado = true
        espera.accion = accion
        espera.intentos = 0
        esError = false
        estadoMsg = mensajes[accion] || "Aplicando…"
        c.startTimer(100)
        espera.restart()
    }
    Timer {   // espera a que el contenedor procese (ACCION vuelve a "") y para su timer
        id: espera
        property int intentos: 0
        property string accion: ""
        readonly property int limite: accionesUI.indexOf(accion) >= 0 ? 2147483647 : 400   // 60 s las rapidas
        interval: 150; repeat: true
        onTriggered: {
            intentos++
            var pendiente = variable("ACCION")
            if (pendiente !== "" && intentos <= limite) return
            stop()
            try { var c = contenedor(); if (c) c.stopTimer() } catch (e2) {}
            ocupado = false
            refrescar()
            if (intentos > limite) { esError = true; estadoMsg = "El formulario no respondió. Probá de nuevo."; cola = []; return }
            var msg = variable("MSG")
            if (msg !== "") {   // error de validacion del contenedor
                try { theRoot.setVar("MSG", "") } catch (e3) {}
                esError = true; estadoMsg = msg; cola = []
                return
            }
            esError = false
            estadoMsg = (accion === "ACEPTAR" || accion === "VOLVER") ? "" : "Listo."
            if (accion === "CUO_ALTA") { edImp.text = num(0, decImp); edDia.text = "0" }   // BTN_ADD limpia los campos
            if (cola.length > 0) { var s = cola[0]; cola = cola.slice(1); pedir(s.a, s.v) }
        }
    }

    // ---------- acciones de la pantalla ----------
    function elegirProveedor(id) {
        prvElegido = Number(id)
        pedir("FPG_PRV", { NUE_ID: Number(id) })
    }
    function cambioDias(id, antes, ed) {
        var x = leerNumero(ed.text)
        if (isNaN(x) || x < 0) { esError = true; estadoMsg = "Los días de pago no son válidos."; ed.text = "" + antes; return }
        x = Math.round(x)
        if (x === antes) { ed.text = "" + antes; return }
        pedir("DIA_PAG", { NUE_ID: Number(id), NUE_DIA: x })
    }
    function altaCuota() {
        var imp = leerNumero(edImp.text), dia = leerNumero(edDia.text)
        if (isNaN(imp) || isNaN(dia)) { esError = true; estadoMsg = "El importe y los días no son válidos."; return }
        pedir("CUO_ALTA", { NUE_IMP: imp, NUE_DIA: Math.round(dia) })
    }
    function bajaCuota(id, accion) { pedir(accion, { NUE_ID: Number(id) }) }   // CUO_BAJA | CUO_ELI
    function calcular() { root.forceActiveFocus(); pedir("CALCULAR") }
    function aceptar() { root.forceActiveFocus(); pedir("ACEPTAR") }
    function volver() { cola = []; pedir("VOLVER") }

    Component.onCompleted: { refrescar(); releer.start() }
    Timer { id: releer; interval: 400; onTriggered: refrescar() }   // Post-Inicializado del contenedor corre despues de onCompleted

    Shortcut { sequence: "Esc"; enabled: !ocupado && !dlg.visible; onActivated: volver() }

    // ---------- piezas ----------
    component Pildora: S.Pildora { implicitWidth: 100; leftPadding: 20; rightPadding: 20 }   // aca de 100 px minimo y menos relleno

    // ---------- pantalla ----------
    ColumnLayout {
        anchors.fill: parent
        spacing: 0
        enabled: !dlg.visible

        RowLayout {   // Forma de pago del proveedor elegido (FPG_PRV)
            Layout.fillWidth: true; Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 16
            spacing: 10
            S.Etiqueta { text: "Forma de pago"; color: T.suave }
            S.Lectura { texto: fpgPrv; Layout.fillWidth: true; Layout.minimumWidth: 60 }
        }

        // ===== rejilla de proveedores (VTA_PRE_ANA_PRV_G) =====
        Rectangle {
            Layout.fillWidth: true; Layout.topMargin: 8; implicitHeight: 26; color: T.blanco
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: T.linea }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 16; spacing: 0
                S.CabCol { text: "Proveedor  ▾"; Layout.fillWidth: true; Layout.minimumWidth: 100 }
                S.CabCol { text: "% de participacion"; Layout.preferredWidth: 140 }
                S.CabCol { text: "Dias de pago"; Layout.preferredWidth: 120 }
            }
        }
        ListView {
            id: lvPrv
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 60; Layout.preferredHeight: 100
            clip: true
            model: (typeof proveedores !== "undefined") ? proveedores : null
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: Rectangle {
                id: fp
                required property var model
                readonly property bool elegida: root.prvElegido > 0 && Number(model.id) === root.prvElegido
                width: ListView.view.width; height: 30
                color: elegida ? T.filaElegida : (maP.containsMouse ? T.filaHover : T.blanco)
                MouseArea { id: maP; anchors.fill: parent; hoverEnabled: true; enabled: !root.ocupado; onClicked: root.elegirProveedor(fp.model.id) }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 16; spacing: 0
                    S.Celda { texto: "" + (fp.model.nombre || ""); Layout.fillWidth: true; Layout.minimumWidth: 100; color: T.texto }
                    S.Celda { texto: root.num(fp.model.porPar, 2) + " %"; Layout.preferredWidth: 140; color: T.texto }
                    TextField {   // Dias de pago: editable en la rejilla (DIA_PAG)
                        id: edDiaPag
                        readonly property int original: Math.round(Number(fp.model.diaPag) || 0)
                        Layout.preferredWidth: 120; Layout.preferredHeight: 24; Layout.alignment: Qt.AlignVCenter
                        text: "" + original
                        enabled: !root.ocupado
                        font.pixelSize: 12; font.bold: true
                        color: T.negro
                        leftPadding: 2; rightPadding: 4; topPadding: 0; bottomPadding: 0
                        selectByMouse: true
                        inputMethodHints: Qt.ImhDigitsOnly
                        onActiveFocusChanged: if (activeFocus) { selectAll(); root.prvElegido = Number(fp.model.id) }
                        onEditingFinished: root.cambioDias(fp.model.id, original, edDiaPag)
                        background: Rectangle { color: edDiaPag.activeFocus ? T.blanco : "transparent"; radius: 4
                                                border.width: edDiaPag.activeFocus ? 1 : 0; border.color: T.foco }
                    }
                }
            }
        }

        // ===== banda de alta de cuota =====
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 70
            color: T.fondo
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 24; anchors.rightMargin: 16; spacing: 12
                AbstractButton {   // BTN_ADD «+» -> CUO_ALTA
                    id: btMas
                    implicitWidth: 32; implicitHeight: 32
                    Layout.alignment: Qt.AlignVCenter; Layout.topMargin: 10
                    hoverEnabled: true
                    enabled: !ocupado
                    ToolTip.visible: hovered; ToolTip.text: "Agregar la cuota"
                    onClicked: altaCuota()
                    contentItem: S.Icono { nombre: btMas.hovered ? "ALT_NGO" : "ALT"; reserva: "+"; lado: 20; opacity: btMas.enabled ? 1 : 0.4 }
                    background: Rectangle { radius: 16; color: btMas.hovered ? T.azul40 : T.blanco }
                }
                ColumnLayout {
                    spacing: 2; Layout.alignment: Qt.AlignVCenter
                    S.Rotulo { text: "Importe" }
                    S.Campo {
                        id: edImp
                        Layout.preferredWidth: 90; Layout.minimumWidth: 70; implicitHeight: 32
                        bloqueado: ocupado
                        text: "0,00"
                        inputMethodHints: Qt.ImhFormattedNumbersOnly
                        onActiveFocusChanged: if (activeFocus) selectAll()
                        onAccepted: altaCuota()
                    }
                }
                ColumnLayout {
                    spacing: 2; Layout.alignment: Qt.AlignVCenter
                    S.Rotulo { text: "Dias" }
                    S.Campo {
                        id: edDia
                        Layout.preferredWidth: 90; Layout.minimumWidth: 60; implicitHeight: 32
                        bloqueado: ocupado
                        text: "0"
                        inputMethodHints: Qt.ImhDigitsOnly
                        onActiveFocusChanged: if (activeFocus) selectAll()
                        onAccepted: altaCuota()
                    }
                }
                Item { Layout.fillWidth: true }
            }
        }

        // ===== rejilla de cuotas (VTA_PRE_ANA_PLZ_DE_COB) =====
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 26; color: T.blanco
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: T.linea }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 16; spacing: 0
                S.CabCol { text: "Cuotas  ▾"; Layout.fillWidth: true; Layout.minimumWidth: 60 }
                S.CabCol { text: "Importe"; Layout.preferredWidth: 120 }
                S.CabCol { text: "Dias"; Layout.preferredWidth: 70 }
                Item { Layout.preferredWidth: 44 }
            }
        }
        ListView {
            id: lvCuo
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 60; Layout.preferredHeight: 130
            clip: true
            model: (typeof cuotas !== "undefined") ? cuotas : null
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            property real elegida: 0
            delegate: Rectangle {
                id: fc
                required property var model
                readonly property bool editable: root.cuotaEditable(model.id)
                width: ListView.view.width; height: 30
                color: lvCuo.elegida === Number(model.id) ? T.filaElegida : (maC.containsMouse ? T.filaHover : T.blanco)
                MouseArea {
                    id: maC; anchors.fill: parent; hoverEnabled: true; enabled: !root.ocupado
                    onClicked: lvCuo.elegida = Number(fc.model.id)
                    onDoubleClicked: {
                        lvCuo.elegida = Number(fc.model.id)
                        if (fc.editable) dlg.editar(fc.model.id, fc.model.imp, fc.model.dia)
                        else { root.esError = true; root.estadoMsg = Number(fc.model.id) === 1 ? "La cuota 1 no se puede modificar."
                                                                                              : "No tenés permiso para modificar las cuotas." }
                    }
                }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 18; anchors.rightMargin: 16; spacing: 0
                    S.Celda { texto: "" + fc.model.id; Layout.fillWidth: true; Layout.minimumWidth: 60; color: T.texto }
                    S.Celda { texto: root.num(fc.model.imp, root.decImp); Layout.preferredWidth: 120; color: T.texto }
                    S.Celda { texto: "" + Math.round(Number(fc.model.dia) || 0); Layout.preferredWidth: 70; color: T.texto }
                    S.Papelera {
                        Layout.preferredWidth: 44; Layout.alignment: Qt.AlignVCenter
                        enabled: !root.ocupado
                        ToolTip.visible: hovered; ToolTip.text: "Eliminar la cuota"
                        onClicked: {
                            lvCuo.elegida = Number(fc.model.id)
                            dlg.baja(fc.model.id, fc.model.imp, "CUO_ELI")   // como el nativo: cualquier cuota (incluida la 1) y sin chequear permiso
                        }
                    }
                }
            }
        }

        S.LineaEstado {   // errores de validacion del contenedor (MSG) y estado
            Layout.fillWidth: true; Layout.leftMargin: 16; Layout.rightMargin: 16; Layout.topMargin: 4
            text: estadoMsg; Layout.preferredHeight: 18   // alto fijo: el mensaje no mueve las rejillas
            error: esError
        }

        S.PieDialogo {   // pie: plazos y botones
            margenIzq: 16; margenDer: 16; margenSup: 12; margenInf: 12; separacion: 4
            ColumnLayout {
                spacing: 4
                S.Rotulo { text: "Plazo de pago"; font.pixelSize: T.fuente }
                S.Lectura { texto: num(plzPag, 2); Layout.preferredWidth: 110; Layout.minimumWidth: 90 }
            }
            ColumnLayout {
                spacing: 4
                S.Rotulo { text: "Plazo de cobro"; font.pixelSize: T.fuente }
                S.Lectura { texto: num(plzCob, 2); Layout.preferredWidth: 110; Layout.minimumWidth: 90 }
            }
            Item { Layout.fillWidth: true; Layout.minimumWidth: 0 }
            Pildora { text: "Volver"; enabled: !ocupado; Layout.alignment: Qt.AlignBottom; onClicked: volver() }
            Pildora { text: "Calcular"; enabled: !ocupado; Layout.alignment: Qt.AlignBottom; onClicked: calcular() }
            Pildora { text: "Aceptar"; principal: true; enabled: !ocupado; Layout.alignment: Qt.AlignBottom; onClicked: aceptar() }
        }
    }

    // ===== mini dialogo de la cuota (VTA_PRE_ANA_PLZ_DE_COB_G): editar / confirmar baja =====
    S.MiniDialogo {
        id: dlg
        objectName: "editarCuota"   // el harness lo abre con HARNESS_ABRIR=editarCuota (cargar() y open())
        titulo: modo === "baja" ? "Eliminar la cuota " + cuotaId : "Cuota " + cuotaId
        property string modo: "editar"   // "editar" | "baja"
        property string accionBaja: "CUO_BAJA"   // CUO_ELI desde la papelera, CUO_BAJA desde Eliminar del minidialogo
        property real cuotaId: 0
        property real cuotaImp: 0
        function editar(id, imp, dia) {
            cuotaId = Number(id); cuotaImp = Number(imp)
            dEdImp.text = root.num(imp, root.decImp)
            dEdDia.text = "" + Math.round(Number(dia) || 0)
            modo = "editar"; visible = true
            dEdDia.forceActiveFocus()
        }
        function baja(id, imp, accion) { cuotaId = Number(id); cuotaImp = Number(imp); accionBaja = accion || "CUO_BAJA"; modo = "baja"; visible = true }
        function cargar() {   // gancho del harness: la ultima cuota editable (o la 1)
            var m = (typeof cuotas !== "undefined") ? cuotas : null
            var id = 1, imp = 0, dia = 0
            if (m) for (var i = 0; i < m.rowCount(); i++) {
                var ix = m.index(i, 0)
                var cid = Number(m.data(ix, Qt.UserRole + 0))
                // roles ordenados alfabeticamente en el harness: dia, id, imp
                var d = Number(m.data(ix, Qt.UserRole + 0)), ii = Number(m.data(ix, Qt.UserRole + 1)), im = Number(m.data(ix, Qt.UserRole + 2))
                id = ii; imp = im; dia = d
            }
            cuotaId = id; cuotaImp = imp; dEdImp.text = root.num(imp, root.decImp); dEdDia.text = "" + dia
        }
        function open() { modo = "editar"; visible = true }
        function cerrar() { visible = false }

        Keys.onEscapePressed: dlg.cerrar()
        Label {   // confirmacion de baja
            visible: dlg.modo === "baja"
            Layout.fillWidth: true; wrapMode: Text.WordWrap
            text: "¿Confirmás la baja de la cuota " + dlg.cuotaId + " por " + root.num(dlg.cuotaImp, root.decImp)
                  + (dlg.accionBaja === "CUO_BAJA" ? "? Su importe se suma a la cuota 1."
                     : dlg.cuotaId === 1 ? "? La cuota 1 se recrea con el total del presupuesto la próxima vez que se abra Analizar."
                     : "?")
            color: T.texto; font.pixelSize: T.fuente
        }
        RowLayout {   // edicion
            visible: dlg.modo === "editar"
            Layout.fillWidth: true; spacing: 12
            ColumnLayout {
                spacing: 2; Layout.fillWidth: true
                S.Rotulo { text: "Importe" }
                S.Lectura { id: dEdImp; property string text; texto: text; Layout.fillWidth: true }   // el nativo no deja editar el importe
            }
            ColumnLayout {
                spacing: 2; Layout.preferredWidth: 110
                S.Rotulo { text: "Dias" }
                S.Campo { id: dEdDia; Layout.fillWidth: true; inputMethodHints: Qt.ImhDigitsOnly
                          onActiveFocusChanged: if (activeFocus) selectAll()
                          onAccepted: dlg.aceptarEdicion() }
            }
        }
        RowLayout {
            Layout.fillWidth: true; Layout.topMargin: 6; spacing: 8
            Pildora { text: "Eliminar"; visible: dlg.modo === "editar"; onClicked: { dlg.accionBaja = "CUO_BAJA"; dlg.modo = "baja" } }
            Item { Layout.fillWidth: true }
            Pildora { text: "Cancelar"; onClicked: dlg.cerrar() }
            Pildora {
                text: dlg.modo === "baja" ? "Eliminar" : "Aceptar"; principal: true
                onClicked: dlg.modo === "baja" ? dlg.confirmarBaja() : dlg.aceptarEdicion()
            }
        }
        function aceptarEdicion() {
            var imp = cuotaImp, dia = root.leerNumero(dEdDia.text)   // NUE_IMP = importe actual
            if (isNaN(dia) || dia < 0) { root.esError = true; root.estadoMsg = "Los días no son válidos."; return }
            cerrar()
            root.pedir("CUO_MOD", { NUE_ID: cuotaId, NUE_IMP: imp, NUE_DIA: Math.round(dia) })
        }
        function confirmarBaja() {
            cerrar()
            root.bajaCuota(cuotaId, accionBaja)
        }
    }
}
