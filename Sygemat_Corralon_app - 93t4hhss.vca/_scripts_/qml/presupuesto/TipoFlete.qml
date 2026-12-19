import QtQuick
import QtQml
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Velneo 38 + MCP 38. Tipo de flete en QML: copia del dialogo nativo VTA_PRE_TIP_FLE (ola 4b, ~360x380, captura tip_fle.png).
// Lectura: theRoot.calcFormulaVelneo("#CAMPO") sobre la ficha en edicion del contenedor VTA_PRE_TIP_FLE_QML_CONT:
//   #FLE_M, #FLE_M.NAME, #FLE_M.TIP_FLE, #FCH_ENT, #FLE_HOR_INI, #FLE_HOR_FIN (las horas, como la ficha: timeToString(#CAMPO,"hh:mm")).
// auxModels: fletes (id, nombre, tip, hor) y franjas (id, ini, fin). Variables: ACCION, EN_CURSO, MSG, NUE_ID, NUE_FCH, DEC_IMP.
// Escritura: setVar(NUE_*, ACCION) -> parentDataView().startTimer() -> QTIM_FLE del contenedor:
//   FLETE   -> #FLE_M = NUE_ID y la logica de fecha de BUS_HOR_FLT (despues el QML recarga franjas y relee la fecha)
//   FECHA   -> #FCH_ENT = NUE_FCH (mediodia UTC; solo si TIP_FLE <> 1)
//   ACEPTAR -> NUE_ID = id de la franja elegida (0 si ninguna); las validaciones del nativo van a MSG, si pasan cierra
//   CANCELAR -> interfazcancelar
Rectangle {
    id: root
    implicitWidth: 360; implicitHeight: 380
    color: T.blanco

    // ---------- utilidades ----------
    function f(formula) {
        try {
            var v = theRoot.calcFormulaVelneo(formula)
            return (v === undefined || v === null) ? "" : v
        } catch (e) { return "" }
    }
    function n(formula) { var v = Number(f(formula)); return isNaN(v) ? 0 : v }
    function variable(nombre) { try { return ("" + theRoot.varToString(nombre)).trim() } catch (e) { return "" } }

    // ---------- datos ----------
    property real fleteId: 0
    property string fleteNom: ""
    property int tip: 0              // #FLE_M.TIP_FLE: 1 Normal (fecha calculada), 2 Coordinado, 3 Express
    property string fecha: ""        // #FCH_ENT en dd/mm/aa
    property string horIni: ""       // #FLE_HOR_INI en hh:mm
    property string horFin: ""
    property real franja: 0          // id de la franja elegida (0 ninguna)
    property bool inicial: true      // la primera carga marca la franja que coincide con la de la ficha
    property bool ocupado: false
    property bool esError: false
    property string estadoMsg: ""
    property var cola: []

    function cargar() {
        fleteId = n("#FLE_M")
        fleteNom = "" + f("#FLE_M.NAME")
        tip = n("#FLE_M.TIP_FLE")
        fecha = P.fecha(f("#FCH_ENT"))
        horIni = P.hora(f('timeToString(#FLE_HOR_INI,"hh:mm")'))
        horFin = P.hora(f('timeToString(#FLE_HOR_FIN,"hh:mm")'))
    }
    function volcar() {
        cbFle.textoSinLista = fleteNom
        if (fleteId > 0) cbFle.elegir(fleteId)
        edFecha.text = fecha
    }
    // Marca la franja de la ficha solo al abrir (si el usuario no eligio otra); despues de cambiar de flete no hay ninguna elegida.
    // Una franja ya elegida se conserva tras recargar el auxModel (la fila se busca por id; ACEPTAR manda ese id).
    function marcarActual() {
        if (franja > 0) return
        var id = 0
        if (inicial && horIni !== "") {
            for (var i = 0; i < objFranjas.count; i++) {
                var o = objFranjas.objectAt(i)
                if (o && P.hora(o.ini) === horIni && P.hora(o.fin) === horFin) { id = o.fid; break }
            }
        }
        franja = id
    }
    function recargarModelos() {
        try { theRoot.LoadAuxModel("fletes"); theRoot.LoadAuxModel("franjas") } catch (e) {}
    }
    function refrescar() { cargar(); volcar(); recargarModelos(); Qt.callLater(marcarActual) }

    Instantiator {   // lectura de las franjas para marcar la de la ficha
        id: objFranjas
        model: (typeof franjas !== "undefined") ? franjas : null
        delegate: QtObject {
            readonly property real fid: Number(model.id)
            readonly property var ini: model.ini
            readonly property var fin: model.fin
        }
        onObjectAdded: Qt.callLater(root.marcarActual)
    }

    // ---------- protocolo con el contenedor ----------
    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }
    // acciones que cierran el dialogo: sin limite de espera
    readonly property var accionesUI: ["ACEPTAR", "CANCELAR"]
    readonly property var mensajes: ({ FLETE: "Cambiando el flete…", FECHA: "Guardando la fecha…", ACEPTAR: "Aceptando…", CANCELAR: "Cancelando…" })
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
            if (accion === "FLETE") inicial = false   // franjas nuevas: ninguna elegida
            refrescar()
            if (intentos > limite) { esError = true; estadoMsg = "El formulario no respondió. Probá de nuevo."; cola = []; return }
            var msg = variable("MSG")
            if (msg !== "") {   // validacion del contenedor (ACEPTAR)
                try { theRoot.setVar("MSG", "") } catch (e3) {}
                esError = true; estadoMsg = msg; cola = []
                return
            }
            esError = false
            estadoMsg = (accion === "ACEPTAR" || accion === "CANCELAR") ? "" : "Listo."
            if (cola.length > 0) { var s = cola[0]; cola = cola.slice(1); pedir(s.a, s.v) }
        }
    }

    // ---------- acciones de la pantalla ----------
    function cambioFlete() {
        if (cbFle.valor === "" || Number(cbFle.valor) === fleteId) return
        franja = 0; inicial = false   // franjas nuevas: ninguna elegida, ni siquiera la de la ficha
        pedir("FLETE", { NUE_ID: Number(cbFle.valor) })
    }
    function cambioFecha() {   // editingFinished: Enter, perdida de foco o eleccion en el calendario
        if (tip === 1) return
        var t = edFecha.text.trim()
        if (t === fecha) return
        var d = P.parsearFecha(t)
        if (d === null) { esError = true; estadoMsg = t === "" ? "Seleccione una fecha de entrega" : "La fecha no es válida."; edFecha.text = fecha; return }
        pedir("FECHA", { NUE_FCH: d })   // mediodia UTC (parsearFecha)
    }
    function aceptar() { root.forceActiveFocus(); pedir("ACEPTAR", { NUE_ID: franja }) }
    function cancelar() { cola = []; pedir("CANCELAR") }

    Component.onCompleted: { refrescar(); releer.start() }
    Timer { id: releer; interval: 400; onTriggered: refrescar() }   // Post-Inicializado del contenedor corre despues de onCompleted

    Shortcut { sequence: "Esc"; enabled: !ocupado; onActivated: cancelar() }

    // ---------- pantalla ----------
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        RowLayout {   // Flete
            Layout.fillWidth: true; Layout.leftMargin: 20; Layout.rightMargin: 30; Layout.topMargin: 18
            spacing: 14
            S.Etiqueta { text: "Flete"; Layout.preferredWidth: 50; Layout.alignment: Qt.AlignVCenter }
            S.Lista {
                id: cbFle
                Layout.fillWidth: true
                bloqueado: ocupado
                modelo: (typeof fletes !== "undefined") ? fletes : null
                rolCod: "id"; rolNom: "nombre"
                textoSinLista: fleteNom
                // confirmar() cambia sel antes de poner tocado: se mira despues
                onValorChanged: Qt.callLater(function () { if (cbFle.tocado) cambioFlete() })
            }
        }

        // ===== franjas (HOR_ENT_FLE): seleccion unica =====
        Rectangle {
            Layout.fillWidth: true; Layout.topMargin: 14; implicitHeight: 26; color: T.blanco
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: T.linea }
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 20; anchors.rightMargin: 20; spacing: 0
                S.CabCol { text: "Hora inicio  ▾"; Layout.preferredWidth: 140 }
                S.CabCol { text: "Hora fin"; Layout.fillWidth: true }
            }
        }
        ListView {
            id: lvFra
            Layout.fillWidth: true; Layout.fillHeight: true; Layout.minimumHeight: 60
            clip: true
            model: (typeof franjas !== "undefined") ? franjas : null
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: Rectangle {
                id: fr
                required property var model
                readonly property bool elegida: root.franja > 0 && Number(model.id) === root.franja
                width: ListView.view.width; height: 28
                color: elegida ? T.filaElegida : (maF.containsMouse ? T.filaHover : T.blanco)
                MouseArea { id: maF; anchors.fill: parent; hoverEnabled: true; enabled: !root.ocupado; onClicked: { root.franja = Number(fr.model.id); root.inicial = false } }
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 20; anchors.rightMargin: 20; spacing: 0
                    S.Celda { texto: P.hora(fr.model.ini); Layout.preferredWidth: 140; color: T.texto }
                    S.Celda { texto: P.hora(fr.model.fin); Layout.fillWidth: true; color: T.texto }
                }
            }
        }

        RowLayout {   // Fecha de entrega
            Layout.fillWidth: true; Layout.leftMargin: 20; Layout.rightMargin: 30; Layout.topMargin: 8; Layout.bottomMargin: 14
            spacing: 14
            S.Etiqueta { text: "Fecha de entrega"; Layout.preferredWidth: 120; Layout.alignment: Qt.AlignVCenter }
            S.CampoFecha {
                id: edFecha
                Layout.preferredWidth: 140; Layout.minimumWidth: 120
                bloqueado: tip === 1 || ocupado
                onEditingFinished: cambioFecha()
            }
            Item { Layout.fillWidth: true }
        }

        S.PieDialogo {
            margenIzq: 20; margenDer: 20; margenSup: 10; margenInf: 10
            S.LineaEstado {
                text: estadoMsg; error: esError
                Layout.fillWidth: true; Layout.preferredWidth: 80
                wrapMode: Text.WordWrap; maximumLineCount: 3
            }
            S.Pildora { text: "Cancelar"; leftPadding: 18; rightPadding: 18; enabled: !ocupado; onClicked: cancelar() }
            S.Pildora { text: "Aceptar"; leftPadding: 18; rightPadding: 18; principal: true; enabled: !ocupado; onClicked: aceptar() }
        }
    }
}
