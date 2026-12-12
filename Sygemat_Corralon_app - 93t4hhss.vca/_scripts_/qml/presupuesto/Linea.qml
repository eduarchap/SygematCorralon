import QtQuick
import QtQml
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Velneo 38 + MCP 38. Linea de presupuesto en QML: copia del modal nativo VTA_PRE_LIN_G
// (solapas Articulo / Foto / Stock / Costo / Bonificaciones del separador SEP_DTL).
// Lectura: theRoot.calcFormulaVelneo("#CAMPO") sobre la ficha en edicion del contenedor.
// Variables que deja el contenedor VTA_PRE_LIN_G_QML_CONT (PAS_QML): PRE_NET_FIN_MOD, REN, PRE_NET_FIN_MOD_TST,
// SOLO_LECTURA, BLQ_PRE, DEC_CAN, DEC_PRE. No se leen globales desde el QML.
// Escritura: setVar(NUE_*, ACCION) -> parentDataView().startTimer() -> QTIM_LIN del contenedor:
//   CAN / UND  -> modificarcampo + copia de PF_CAN          PRE_NET -> copia de CBO_PRE_NET_FIN
//   REN        -> copia de CBO_REN                          DTO     -> modificarcampo + copia de DTO
//   COSTO      -> % dto volumen / caja y O.C. automatica   MOD_ART -> copia de BTN_PRE_TST (dialogo nativo)
//   VER_EXS / TITULO -> dialogos nativos                    ACEPTAR -> copia de ACE_NO + interfazaceptar
//   CANCELAR   -> interfazcancelar
Rectangle {
    id: root
    width: 1028; height: 610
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
    property var p: ({})
    property int decCan: 2
    property int decPre: 2
    property real preNetMod: 0       // variable PRE_NET_FIN_MOD del contenedor (campo «Precio neto final (sin rgo.)»)
    property real ren: 0             // variable REN del contenedor (campo «Rentabilidad»)
    property real preIvaTst: 0       // PRE_NET_FIN_MOD_TST (IVA especial al 100 %)
    property bool soloLectura: false // POS_INI: presupuesto aceptado -> todo deshabilitado y sin Aceptar
    property bool bloqPre: false     // POS_INI de DET_NEW: #CAN_PED > 0 -> rentabilidad y precio neto bloqueados
    property bool ocupado: false
    property string estadoMsg: ""
    property var cola: []            // acciones pedidas mientras el contenedor trabajaba (p.ej. Aceptar al salir de un campo)

    // Rotulo de las fotos: el auxModel trae el codigo #CAT (el validador no acepta #CAT.NAME de la tabla estatica
    // CAT_FOT, ola 3) y aca se traduce. Valores de 93t4hhsr.vcd@CAT_FOT al 3/12/2026; "0" es sin categoria.
    readonly property var categoriasFoto: ({ "1": "Principal", "2": "Exhibición", "3": "Plano", "4": "Genérica 1", "5": "Genérica 2",
                                             "6": "Genérica 3", "7": "Genérica 4", "8": "Genérica 5", "9": "Genérica 6", "A": "Genérica 7" })
    function catNom(c) { var k = ("" + (c === undefined || c === null ? "" : c)).trim(); return categoriasFoto[k] || "" }

    function cargar() {
        p = {
            id:       n("#ID"),
            art:      n("#ART"),
            artNom:   "" + f("#ART.NAME"),
            ref:      "" + f("#ART.REF"),
            img:      "" + f("#ART.IMG"),
            exs:      n("#ART.EXS"),
            exsDis:   n("#ART.EXS_DIS"),
            conStk:   "" + f("#ART.CON_STK.NAME"),
            demDia:   "" + f("#ART.DEM_DIA"),
            canUnd:   n("#CAN_UND"),
            can:      n("#CAN"),
            undCod:   "" + f("#UND_MED"),
            undNom:   "" + f("#UND_MED.NAME"),
            undInv:   "" + f("#ART.UND_MED_INV.CLV"),
            preUnd:   n("#PRE_UND"),
            porDto:   n("#POR_DTO"),
            cos:      n("#COS_ART_DTO_CJA_UND"),
            preNet:   n("#PRE_NET_FIN_UND"),
            imp:      n("#IMP_UND"),
            preIva:   n("#PRE_CON_IVA_UND"),
            dtoPrm:   n("#POR_DTO_PRM"),
            tipEntCod: "" + f("#EST_LIN_ENV_DAT_ENT"),
            tipEnt:   "" + f("#EST_LIN_ENV_DAT_ENT.NAME"),
            alm:      "" + f("#ALM.NAME"),
            tipIngCod: n("#TIP_ING_VTA"),
            tipIng:   "" + f("#TIP_ING_VTA.NAME"),
            ivaEsp:   n("#VTA_PRE.POR_IVA_ESP"),
            // solapa Costo
            porVol:   n("#POR_DTO_ADI_VOL"),
            impVol:   n("#IMP_DTO_VOL"),
            cosNet:   n("#COS_ART_DTO_CJA"),
            cosVol:   n("#COS_ART_DTO_VOL"),
            porCja:   n("#POR_DTO_ADI_CJA"),
            impCja:   n("#IMP_DTO_CJA"),
            genOc:    n("#GEN_OC_AUT") === 1,
            undCos:   "" + f("#ART.UND_MED_CBO_COS.CLV"),
            // clasificadores (DET_NEW: TXT_BCO_GRI_40_H6_CLA_n + TXT_BCO_CON_STK_DATn, solo lectura).
            // Los botones BTN_LOC_CLA_n del nativo apuntan a acciones que ya no existen: no hacen nada, no se portan.
            clas: [
                { ver: n("#ART.UTI_CLA_1") === 1 && n("#ART.EXS_CLA_1") === 1, tit: "" + f("#EMP.CLA_1"), nom: "" + f("#CLA_1.NAME") },
                { ver: n("#ART.UTI_CLA_2") === 1, tit: "Clasificador 2", nom: "" + f("#CLA_2.NAME") },
                { ver: n("#ART.UTI_CLA_3") === 1, tit: "Clasificador 3", nom: "" + f("#CLA_3.NAME") },
                { ver: n("#ART.UTI_CLA_4") === 1, tit: "Clasificador 4", nom: "" + f("#CLA_4.NAME") }
            ]
        }
    }
    function leerVars() {
        decCan = Math.round(numVar("DEC_CAN", decCan))
        decPre = Math.round(numVar("DEC_PRE", decPre))
        preNetMod = numVar("PRE_NET_FIN_MOD", p.preNet || 0)
        ren = numVar("REN", ren)
        preIvaTst = numVar("PRE_NET_FIN_MOD_TST", 0)
        soloLectura = variable("SOLO_LECTURA") === "1"
        bloqPre = variable("BLQ_PRE") === "1"
    }
    function volcar() {   // valores de la ficha en los editores
        edCan.text = num(p.canUnd, decCan)
        edPreNet.text = num(preNetMod, decPre)
        edRen.text = num(ren, 2)
        edDto.text = num(p.porDto, 2)
        edVol.text = num(p.porVol, 2)
        edCja.text = num(p.porCja, 2)
        cbUnd.elegir(p.undCod)
    }
    function refrescar() { cargar(); leerVars(); volcar() }

    // ---------- protocolo con el contenedor ----------
    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }
    // acciones que abren algo nativo (dialogo o mensaje): sin limite de espera
    readonly property var accionesUI: ["MOD_ART", "VER_EXS", "TITULO", "ACEPTAR", "CANCELAR"]
    readonly property var mensajes: ({ CAN: "Recalculando la cantidad…", UND: "Cambiando la unidad…", PRE_NET: "Recalculando el descuento…",
                                       REN: "Aplicando la rentabilidad…", DTO: "Aplicando el descuento…", COSTO: "Aplicando los costos…",
                                       MOD_ART: "Modificá el detalle del artículo…", VER_EXS: "Disponible por almacén…",
                                       TITULO: "Editá el título secundario…", ACEPTAR: "Guardando la línea…", CANCELAR: "Cancelando…" })
    // valores: { NUE_X: valor, ... } se pasan antes de la accion
    function pedir(accion, valores) {
        if (ocupado) { cola = cola.concat([{ a: accion, v: valores || {} }]); return }
        try {
            var v = valores || {}
            for (var k in v) theRoot.setVar(k, v[k])
            theRoot.setVar("ACCION", accion)
        } catch (e) { estadoMsg = "No se pudieron pasar los datos: " + e; return }
        var c = contenedor()
        if (!c || !c.startTimer) { estadoMsg = "No encuentro el formulario contenedor."; return }
        ocupado = true
        espera.accion = accion
        espera.intentos = 0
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
            if (intentos > limite) { estadoMsg = "El formulario no respondió. Probá de nuevo."; cola = []; return }
            estadoMsg = accion === "ACEPTAR" ? "La línea sigue abierta: revisá el mensaje de Velneo."
                      : accion === "MOD_ART" ? "Detalle actualizado."
                      : (accion === "VER_EXS" || accion === "TITULO") ? "" : "Listo."
            if (cola.length > 0) { var s = cola[0]; cola = cola.slice(1); pedir(s.a, s.v) }
        }
    }

    // ---------- cambios de los campos (Pierde foco del nativo) ----------
    function cambioCantidad() {
        var x = leerNumero(edCan.text)
        if (isNaN(x)) { estadoMsg = "La cantidad no es válida."; edCan.text = num(p.canUnd, decCan); return }
        if (Math.abs(x - p.canUnd) < 1e-9) return
        pedir("CAN", { NUE_CAN_UND: x })
    }
    function cambioUnidad() {
        if (cbUnd.valor === "" || cbUnd.valor === ("" + p.undCod)) return
        pedir("UND", { NUE_UND_MED: Number(cbUnd.valor) })
    }
    function cambioPrecioNeto() {
        var x = leerNumero(edPreNet.text)
        if (isNaN(x)) { estadoMsg = "El precio neto no es válido."; edPreNet.text = num(preNetMod, decPre); return }
        if (Math.abs(x - preNetMod) < 0.005) return
        pedir("PRE_NET", { NUE_PRE_NET: x })
    }
    function cambioRentabilidad() {
        var x = leerNumero(edRen.text)
        if (isNaN(x)) { estadoMsg = "La rentabilidad no es válida."; edRen.text = num(ren, 2); return }
        if (Math.abs(x - ren) < 0.005) return
        pedir("REN", { NUE_REN: x })
    }
    function cambioDescuento() {
        var x = leerNumero(edDto.text)
        if (isNaN(x)) { estadoMsg = "El % de descuento no es válido."; edDto.text = num(p.porDto, 2); return }
        if (Math.abs(x - p.porDto) < 0.005) return
        pedir("DTO", { NUE_POR_DTO: x })   // > 100: el contenedor avisa y lo pone en 0 (copia de DTO)
    }
    function cambioCosto(cual) {
        var vol = leerNumero(edVol.text), cja = leerNumero(edCja.text)
        if (isNaN(vol) || isNaN(cja)) { estadoMsg = "El % de descuento no es válido."; volcar(); return }
        var cv = Math.abs(vol - p.porVol) >= 0.005, cc = Math.abs(cja - p.porCja) >= 0.005, co = cual === "OC"
        if (!cv && !cc && !co) return
        pedir("COSTO", { NUE_POR_VOL: vol, NUE_POR_CJA: cja, NUE_GEN_OC: co ? (p.genOc ? 0 : 1) : (p.genOc ? 1 : 0),
                         CHG_VOL: cv, CHG_CJA: cc, CHG_GEN_OC: co })
    }
    function aceptar() { root.forceActiveFocus(); pedir("ACEPTAR") }
    function cancelar() { cola = []; pedir("CANCELAR") }

    Component.onCompleted: { refrescar(); releer.start() }
    Timer { id: releer; interval: 400; onTriggered: refrescar() }   // Post-Inicializado del contenedor corre despues de onCompleted

    Shortcut { sequence: "Esc"; enabled: !ocupado; onActivated: cancelar() }
    Shortcut { sequence: "Ctrl+Return"; enabled: !ocupado && !soloLectura; onActivated: aceptar() }

    // ---------- piezas ----------
    component Numero: S.Campo {
        bloqueado: soloLectura || ocupado
        Layout.fillWidth: true; Layout.preferredWidth: 160
        inputMethodHints: Qt.ImhFormattedNumbersOnly
        onActiveFocusChanged: if (activeFocus) selectAll()
    }
    // ---------- pantalla ----------
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        TabBar {
            id: solapas
            Layout.preferredWidth: 5 * 156 + 4 * 10
            Layout.leftMargin: 14; Layout.topMargin: 20; Layout.rightMargin: 14
            spacing: 10
            background: Item {}
            enabled: !soloLectura   // POS_INI: con el presupuesto aceptado se deshabilitan las solapas
            S.SolapaDtl { text: "Artículo" }
            S.SolapaDtl { text: "Foto" }
            S.SolapaDtl { text: "Stock" }
            S.SolapaDtl { text: "Costo" }
            S.SolapaDtl { text: "Bonificaciones" }
        }

        StackLayout {
            Layout.fillWidth: true; Layout.fillHeight: true
            Layout.leftMargin: 30; Layout.rightMargin: 30; Layout.topMargin: 12
            currentIndex: solapas.currentIndex

            // ===== Articulo (VTA_PRE_LIN_G_DET_NEW) =====
            RowLayout {
                spacing: 18
                ColumnLayout {   // foto, nombre, titulo secundario y disponible
                    Layout.preferredWidth: 232; Layout.maximumWidth: 232; Layout.fillHeight: true
                    Layout.topMargin: 26
                    spacing: 8
                    Image {
                        Layout.preferredWidth: 100; Layout.preferredHeight: 100
                        fillMode: Image.PreserveAspectFit
                        source: p.img && p.img !== "" && p.img !== "0" ? "image://velneo/C/93t4hhsr.vcd/ART_M/" + p.img : ""
                    }
                    Label { text: p.artNom || ""; color: T.negro; font.pixelSize: 16; wrapMode: Text.WordWrap; Layout.fillWidth: true; Layout.topMargin: 6 }
                    Label { text: "SKU: " + (p.ref || ""); color: T.negro; font.pixelSize: 16; Layout.fillWidth: true }
                    Button {   // BTN «Titulo Secundario» -> MOD_OBS (dialogo VTA_PRE_LIN_G_DSC)
                        id: btTit
                        Layout.fillWidth: true; Layout.topMargin: 4
                        implicitHeight: 42
                        enabled: !soloLectura && !ocupado
                        hoverEnabled: true
                        onClicked: pedir("TITULO")
                        contentItem: RowLayout {
                            spacing: 6
                            Item { Layout.fillWidth: true }
                            S.Icono { nombre: btTit.hovered ? "ALT_NGO" : "ALT"; reserva: "+"; lado: 10 }
                            Label { text: "Titulo Secundario"; font.pixelSize: T.fuente; color: btTit.enabled ? T.negro : T.suave }
                            Item { Layout.fillWidth: true }
                        }
                        background: Rectangle { radius: 21; color: btTit.hovered ? T.azul40 : T.blanco; border.color: T.borde; border.width: 1 }
                    }
                    RowLayout {
                        Layout.topMargin: 10; spacing: 10
                        Label { text: "Disponible general"; color: T.suave; font.pixelSize: T.fuente }
                        Label { text: num(p.exs, 2); color: "#0a8a44"; font.pixelSize: T.fuente; font.bold: true }
                        AbstractButton {   // BTN_VER_EXS -> VER_EXS (VTA_PRE_LIN_EXS)
                            id: btOjo
                            implicitWidth: 24; implicitHeight: 24
                            hoverEnabled: true
                            enabled: !ocupado
                            ToolTip.visible: hovered; ToolTip.text: "Disponible por almacén"
                            onClicked: pedir("VER_EXS")
                            contentItem: Image { source: P.dibujo("VER", "93t4hhss.vca"); sourceSize.height: 18; fillMode: Image.PreserveAspectFit
                                                 opacity: btOjo.hovered ? 1 : 0.75 }
                            background: Item {}
                        }
                    }
                    ColumnLayout {   // TXT_CON_STK / TXT_BCO_DIA_DEM: visibles si #CAN > #ART.EXS_DIS
                        visible: p.can > p.exsDis
                        spacing: 2
                        RowLayout { spacing: 8; S.Rotulo { text: "Condicion stock" } Label { text: p.conStk || ""; color: T.negro; font.pixelSize: 13 } }
                        RowLayout { spacing: 8; S.Rotulo { text: "Dias de demora" } Label { text: p.demDia || ""; color: T.negro; font.pixelSize: 13 } }
                    }
                    Repeater {   // clasificadores 1..4, visibles segun #ART.UTI_CLA_n (como el nativo)
                        model: p.clas || []
                        delegate: S.Dato {
                            required property var modelData
                            Layout.topMargin: 6
                            visible: modelData.ver
                            rotulo: modelData.tit || "Clasificador"
                            valor: modelData.nom || "—"
                        }
                    }
                    Item { Layout.fillHeight: true }
                }

                ColumnLayout {   // datos editables y detalle
                    Layout.fillWidth: true; Layout.fillHeight: true
                    spacing: 0
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 4; columnSpacing: 20; rowSpacing: 4
                        S.Rotulo { text: "Cantidad" }
                        S.Rotulo { text: "Unidad de medida"; font.pixelSize: 13 }
                        Item { Layout.columnSpan: 2; implicitHeight: 1 }
                        Numero { id: edCan; onEditingFinished: cambioCantidad() }
                        S.Lista {
                            id: cbUnd
                            Layout.fillWidth: true; Layout.preferredWidth: 160
                            bloqueado: soloLectura || ocupado
                            modelo: (typeof unidades !== "undefined") ? unidades : null
                            textoSinLista: p.undNom || ""
                            // confirmar() cambia sel antes de poner tocado: se mira despues
                            onValorChanged: Qt.callLater(function () { if (cbUnd.tocado) cambioUnidad() })
                        }
                        Label {   // TXT_EQI_A
                            Layout.columnSpan: 2; Layout.fillWidth: true
                            text: "Equivalente a: " + num(p.can, decCan) + " " + (p.undInv || "")
                            color: T.suave; font.pixelSize: T.fuente; elide: Text.ElideRight
                        }
                        S.Rotulo { text: "Precio neto final (sin rgo.)"; Layout.topMargin: 14 }
                        S.Rotulo { text: "Rentabilidad"; Layout.topMargin: 14 }
                        S.Rotulo { text: "% Dto adic."; Layout.topMargin: 14 }
                        S.Rotulo { text: "Precio"; Layout.topMargin: 14 }
                        Numero { id: edPreNet; bloqueado: soloLectura || ocupado || bloqPre; onEditingFinished: cambioPrecioNeto() }
                        Numero { id: edRen; bloqueado: soloLectura || ocupado || bloqPre; onEditingFinished: cambioRentabilidad() }
                        Numero { id: edDto; onEditingFinished: cambioDescuento() }
                        S.Lectura { texto: num(p.preUnd, decPre); Layout.fillWidth: true; Layout.preferredWidth: 160 }
                    }
                    RowLayout {
                        Layout.fillWidth: true; Layout.topMargin: 34
                        Label { text: "Detalle del articulo"; color: T.suave; font.pixelSize: T.fuente; Layout.fillWidth: true }
                        AbstractButton {   // BTN_EDT -> BTN_PRE_TST (VTA_PRE_LIN_G_MOD_ART)
                            id: btEdt
                            implicitWidth: 32; implicitHeight: 32
                            hoverEnabled: true
                            enabled: !soloLectura && !ocupado
                            ToolTip.visible: hovered; ToolTip.text: "Modificar detalle del artículo"
                            onClicked: pedir("MOD_ART")
                            contentItem: S.Icono { nombre: btEdt.hovered ? "EDT_FCH_HOV" : "EDT_FCH"; reserva: "✎"; lado: 20; opacity: btEdt.enabled ? 1 : 0.35 }
                            background: Rectangle { radius: 16; color: btEdt.hovered ? T.azul40 : "transparent" }
                        }
                    }
                    GridLayout {
                        Layout.fillWidth: true; Layout.topMargin: 14
                        columns: 4; columnSpacing: 20; rowSpacing: 6
                        S.Dato { rotulo: "Costo neto"; valor: num(p.cos, 0) }
                        S.Dato { rotulo: "Precio neto"; valor: num(p.preNet, 0) }
                        S.Dato { rotulo: "Total"; valor: num(p.imp, 0) }
                        S.Dato { rotulo: "Precio con IVA"; valor: num(p.preIva, 0) }
                        S.Dato { rotulo: "% Dto promo"; valor: num(p.dtoPrm, 0) }
                        S.Dato { rotulo: "Tipo de entrega"; valor: p.tipEnt || "" }
                        S.Dato {   // TXT_BCO_NEG_ALM: visible si el tipo de entrega no es «V»
                            rotulo: p.tipEntCod === "E" ? "Envio desde" : (p.tipEntCod === "R" ? "Retira en" : "Almacén")
                            valor: p.alm || ""
                            opacity: p.tipEntCod !== "V" && p.tipEntCod !== "" ? 1 : 0
                        }
                        S.Dato { rotulo: "Tipo de ingreso"; valor: p.tipIng || ""; opacity: p.tipIngCod !== 0 ? 1 : 0 }
                    }
                    Item { Layout.fillHeight: true }
                }
            }

            // ===== Foto (VTA_PRE_LIN_G_FOT) =====
            Rectangle {
                color: "#f4f4f4"
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 20
                    spacing: 14
                    Label { text: "Galería de Fotos"; font.pixelSize: 30; color: T.negro; Layout.alignment: Qt.AlignHCenter }
                    Rectangle { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: Math.min(760, parent.width * 0.8); height: 4; color: "#0078b2" }
                    GridView {
                        id: galeria
                        Layout.fillWidth: true; Layout.fillHeight: true; Layout.topMargin: 14
                        clip: true
                        cellWidth: Math.max(220, Math.floor(width / 3)); cellHeight: 130
                        model: (typeof fotos !== "undefined") ? fotos : null
                        delegate: Item {
                            width: galeria.cellWidth; height: galeria.cellHeight
                            Rectangle {
                                anchors.fill: parent; anchors.margins: 10
                                radius: 4; color: T.blanco; border.color: T.borde; clip: true
                                Image { anchors.fill: parent; anchors.margins: 1; source: model.url || ""; fillMode: Image.PreserveAspectCrop; asynchronous: true }
                                Rectangle {
                                    anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                                    height: 24; color: "#99000000"; visible: catNom(model.cat) !== ""
                                    Label { anchors.centerIn: parent; text: catNom(model.cat); color: T.blanco; font.pixelSize: 12 }
                                }
                            }
                        }
                    }
                    Label { visible: galeria.count === 0; text: "El artículo no tiene fotos."; color: T.suave; Layout.alignment: Qt.AlignHCenter }
                }
            }

            // ===== Stock (VTA_PRE_LIN_G_ART_M_EXS_EXS -> rejilla EXS_G_ART_DTL) =====
            ColumnLayout {
                spacing: 0
                Item { implicitHeight: 34 }
                S.RejillaSimple {
                    id: rjStk
                    Layout.fillWidth: true; Layout.fillHeight: true
                    modelo: (typeof stock !== "undefined") ? stock : null
                    vacio: "Sin existencias"
                    columnas: [{ t: "Almacén", rol: "alm", w: 200, fill: true }, { t: "Und. Medida", rol: "und", w: 90 },
                               { t: "En deposito", rol: "exs", w: 85, fmt: "num" }, { t: "Bloqueado", rol: "blq", w: 85, fmt: "num" },
                               { t: "Asignado", rol: "asg", w: 110, fmt: "num" }, { t: "Reserva", rol: "res", w: 65, fmt: "num" },
                               { t: "Pte. asignar", rol: "pdt", w: 85, fmt: "num" }, { t: "Disponible", rol: "dis", w: 85, fmt: "num" },
                               { t: "Teórica", rol: "teo", w: 85, fmt: "num" }]
                }
                Rectangle { Layout.fillWidth: true; height: 1; color: T.linea }
                RowLayout {   // pie: sumas de la rejilla nativa
                    id: pieStk
                    Layout.fillWidth: true; Layout.leftMargin: T.anchoCabVert; implicitHeight: 28
                    spacing: 0
                    property var tot: ({})
                    function sumar() {   // como sumarEntrega() de la ficha: se suma lo que tienen las filas
                        var t = { exs: 0, blq: 0, asg: 0, res: 0, pdt: 0, dis: 0, teo: 0 }
                        for (var i = 0; i < filasStk.count; i++) {
                            var it = filasStk.itemAt(i)
                            if (it) for (var k in t) t[k] += it.v[k]
                        }
                        tot = t
                    }
                    Repeater {
                        id: filasStk
                        model: rjStk.modelo
                        delegate: Item {
                            readonly property var v: ({ exs: Number(model.exs) || 0, blq: Number(model.blq) || 0, asg: Number(model.asg) || 0,
                                                        res: Number(model.res) || 0, pdt: Number(model.pdt) || 0, dis: Number(model.dis) || 0,
                                                        teo: Number(model.teo) || 0 })
                        }
                        onCountChanged: Qt.callLater(pieStk.sumar)
                    }
                    Item { Layout.preferredWidth: 290; Layout.fillWidth: true }
                    Repeater {
                        model: [{ k: "exs", w: 85 }, { k: "blq", w: 85 }, { k: "asg", w: 110 }, { k: "res", w: 65 }, { k: "pdt", w: 85 }, { k: "dis", w: 85 }, { k: "teo", w: 85 }]
                        Label { Layout.preferredWidth: modelData.w; horizontalAlignment: Text.AlignRight; rightPadding: 6
                                text: num(pieStk.tot[modelData.k] || 0, 2); color: T.texto; font.pixelSize: 12 }
                    }
                    Component.onCompleted: Qt.callLater(sumar)
                }
            }

            // ===== Costo (VTA_PRE_LIN_G_COS) =====
            ColumnLayout {
                spacing: 8
                Item { implicitHeight: 50 }
                RowLayout {
                    Layout.fillWidth: true; spacing: 10
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.preferredWidth: 480; spacing: 6
                        S.Rotulo { text: "Descuento por volumen" }
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: gVol.implicitHeight + 40
                            radius: 5; color: T.blanco; border.color: T.linea
                            GridLayout {
                                id: gVol
                                anchors.fill: parent; anchors.margins: 20; anchors.leftMargin: 30; anchors.rightMargin: 30
                                columns: 2; columnSpacing: 20; rowSpacing: 4
                                S.Rotulo { text: "% descuento" }
                                S.Rotulo { text: "Importe Dto." }
                                Numero { id: edVol; onEditingFinished: cambioCosto("VOL") }
                                S.Lectura { texto: num(p.impVol, 2); Layout.fillWidth: true }
                                S.Rotulo { text: "Costo Neto"; Layout.topMargin: 10 }
                                S.Rotulo { text: "Costo Neto Dto."; Layout.topMargin: 10 }
                                S.Lectura { texto: num(p.cosNet, 2); Layout.fillWidth: true }
                                S.Lectura { texto: num(p.cosVol, 2); Layout.fillWidth: true }
                            }
                        }
                    }
                    ColumnLayout {
                        Layout.fillWidth: true; Layout.preferredWidth: 480; Layout.alignment: Qt.AlignTop; spacing: 6
                        S.Rotulo { text: "Descuento por caja" }
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: gCja.implicitHeight + 40
                            radius: 5; color: T.blanco; border.color: T.linea
                            GridLayout {
                                id: gCja
                                anchors.fill: parent; anchors.margins: 20; anchors.leftMargin: 30; anchors.rightMargin: 30
                                columns: 2; columnSpacing: 20; rowSpacing: 4
                                S.Rotulo { text: "% descuento" }
                                S.Rotulo { text: "Importe Dto." }
                                Numero { id: edCja; onEditingFinished: cambioCosto("CJA") }
                                S.Lectura { texto: num(p.impCja, 2); Layout.fillWidth: true }
                                S.Rotulo { text: "Costo final"; Layout.topMargin: 10 }
                                Item { implicitHeight: 1 }
                                S.Lectura { texto: num(p.cosNet, 2); Layout.fillWidth: true }
                                Item { implicitHeight: 1 }
                            }
                        }
                    }
                }
                Label { visible: p.art > 0; text: "Los costos se expresan en " + (p.undCos || ""); color: "#3b8dc3"; font.pixelSize: T.fuente; font.bold: true }
                RowLayout {
                    Layout.topMargin: 40; Layout.leftMargin: 20; spacing: 12
                    S.Casilla { marcada: !!p.genOc; enabled: !soloLectura && !ocupado; onAlternada: cambioCosto("OC") }
                    Label { text: "Generar O.C automaticamente si corresponde"; color: T.texto; font.pixelSize: T.fuente
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; enabled: !soloLectura && !ocupado; onClicked: cambioCosto("OC") } }
                }
                Item { Layout.fillHeight: true }
            }

            // ===== Bonificaciones (VTA_PRE_LIN_G_BON -> rejilla ART_BON) =====
            ColumnLayout {
                spacing: 0
                Item { implicitHeight: 34 }
                S.RejillaSimple {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    modelo: (typeof bonif !== "undefined") ? bonif : null
                    vacio: "El artículo no tiene bonificaciones."
                    columnas: [{ t: "Nombre", rol: "nom", w: 240, fill: true }, { t: "% Bonif.", rol: "bonTxt", w: 80 },
                               { t: "Activado", rol: "act", w: 68, fmt: "sino" }, { t: "", rol: "vacio", w: 40 }]
                }
            }
        }

        S.PieDialogo {
            margenDer: 9; margenSup: 15; margenInf: 15; separacion: 8
            S.LineaEstado { text: estadoMsg; Layout.fillWidth: true }
            S.Pildora { text: "Cancelar"; enabled: !ocupado; onClicked: cancelar() }
            S.Pildora { text: "Aceptar"; principal: true; visible: !soloLectura; enabled: !soloLectura; onClicked: aceptar() }
        }
    }
}
