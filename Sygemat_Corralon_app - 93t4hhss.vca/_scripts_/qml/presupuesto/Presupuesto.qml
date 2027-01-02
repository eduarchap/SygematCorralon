import QtQuick
import QtQml
import QtQml.Models
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "../sygemat" as S
import "../sygemat/Tema.js" as T
import "../sygemat/Puente.js" as P

// Velneo 38 + MCP 38. Componentes, tema y puente en la libreria qml/sygemat/ (S., T., P.).
// Presupuesto de venta - misma distribucion, medidas, colores e iconos que la ficha nativa VTA_PRE_G
// (tema y CSS de la app: css.txt / tema.txt; iconos PNG de sysCacheClientPath). Cabecera editable:
//   2a: validez, entrega, observaciones, condiciones
//   2b: forma de pago, vendedor, tipo de orden (desplegables) y % descuento
//   2c: cambiar cliente (ACCION "CLIENTE": localizador nativo + copia de VAL_CHG_CLT / CHG_CLT)
// Lineas: + Agregar (F6), Editar (doble clic), Quitar (F8) -> ACCION LIN_* (contenedor: ACC2_QML).
// Ficha completa: Eliminar, Opciones (Duplicar / Imprimir / WhatsApp), Analizar, Confirmar, Actualizar precios,
// Autorizar, ojo del total, Definir rentabilidad, flete, pestanas Pedidos / Trazabilidad / Documentos
// -> ACCION (contenedor: QTIM3 -> ACC3_QML -> copias _QML de los manejadores nativos).
// Lectura: theRoot.calcFormulaVelneo("#CAMPO"). Listas: auxModels "lineas", "fpgs", "cmrs", "cfg".
// Escritura: setVar(NUE_*, CHG_*, ACCION) -> parentDataView().startTimer() -> el contenedor
// VTA_PRE_G_QML_CONT (manejador QTIM3) aplica con modificarcampo, corre las copias de
// CHG_POR_DTO / PIE_FOC_CMR / PIE_FOC_TIP_ORD y, al GRABAR, la copia de Aceptar.
// Fechas: Velneo = medianoche UTC -> leer con getUTC*, escribir a mediodia UTC.
Rectangle {
    id: root
    implicitWidth: T.anchoMinimo; implicitHeight: T.altoMinimo
    color: tema.fondo

    QtObject {   // tokens del tema Velneo de la app (tema.txt) y del CSS (css.txt)
        id: tema
        property color fondo: T.fondo          // $color-BGN3: fondo del formulario
        property color blanco: T.blanco         // $bgnivel1: campos, pestana elegida, rejilla
        property color bgn2: T.bgn2           // $bgnivel2: campos deshabilitados / totales
        property color barra: T.barra          // $grisppal30: barra de botones
        property color borde: T.borde          // $grisppal30: borde de QLineEdit / QComboBox / botones
        property color linea: T.linea          // $grisppal20: linea de la cabecera de rejilla
        property color resalto: T.resalto        // $color-gris-resalto: barra de scroll
        property color texto: T.texto          // $color-gris-100: QLabel, rejilla
        property color textoEdit: T.textoEdit      // texto de QLineEdit / QComboBox
        property color textoRO: T.textoRO        // $grisppal80: campo deshabilitado
        property color suave: T.suave          // $grisppal40: cabecera de rejilla, pestanas
        property color negro: T.negro
        property color foco: T.foco           // $color-naranja-principal: borde con foco
        property color naranja: T.naranja        // $naranjappal100
        property color naranja80: T.naranja80      // hover de Eliminar / Salir
        property color azul40: T.azul40         // hover de Grabar, item de QMenu
        property color amarillo: T.amarillo       // hover de Analizar
        property color verdeBoton: T.verdeBoton     // hover de Confirmar
        property color filaElegida: T.filaElegida    // QTableView::item:selected
        property color filaHover: T.filaHover      // fila bajo el raton (mas suave que la elegida)
        property color peligro: T.peligro
        property color alerta: T.alerta
    }

    // ---------- utilidades ----------
    function f(formula) {
        try {
            var v = theRoot.calcFormulaVelneo(formula)
            return (v === undefined || v === null) ? "" : v
        } catch (e) { return "" }
    }
    function primero(lista) {
        for (var i = 0; i < lista.length; i++) {
            var v = f(lista[i])
            if (v !== "" && v !== 0) return v
        }
        return ""
    }
    function dos(n) { return P.dos(n) }
    function esFecha(v) { return P.esFecha(v) }
    function fecha(v) { return P.fecha(v) }
    // "dd/mm/aa" o "dd/mm/aaaa" -> Date a mediodia UTC, o null si no es valida
    function parsearFecha(txt) { return P.parsearFecha(txt) }
    // "10,5" / "10.5" -> 10.5 ; "" -> 0 ; invalido -> NaN
    function parsearPorc(txt) { return P.parsearPorc(txt) }
    function dinero(v) { return P.dinero(v) }
    function numero(v, dec) { return P.numero(v, dec) }
    function porcTxt(v) { return P.porcTxt(v) }
    function colorEstado(cod) { return P.colorEstado(cod) }
    function fondoEstado(cod) { return P.fondoEstado(cod) }
    function mismo(a, b) { return P.mismo(a, b) }

    // ---------- datos ----------
    property var p: ({})
    property var orig: ({})            // valores editables al abrir
    property bool soloLectura: ("" + p.estCod) === "A"
    property bool ocupado: false
    property int decRed: 2             // $DEC_RED: decimales de bases e IVA
    property real saldoAco: 0          // SAL (VTA_PRE_G_IMP_TOT.BTN_CAL_SAL)
    property int cncAco: 1             // CNC_MNT_ACO: 1 = monto de acopio ya facturado o no aplica (campo bloqueado)
    property real totVolEnt: 0         // pie de la rejilla de entrega: suma de volumen y peso
    property real totPesEnt: 0
    function sumarEntrega() {
        var v = 0, pe = 0
        for (var i = 0; i < repEnt.count; i++) { var it = repEnt.itemAt(i); if (it) { v += it.vol; pe += it.pes } }
        totVolEnt = v; totPesEnt = pe
    }
    function leerVarsExtra() {
        try { saldoAco = Number(theRoot.varToString("SAL")) || 0 } catch (e) {}
        try { var c = "" + theRoot.varToString("CNC_MNT_ACO"); if (c !== "") cncAco = Number(c) } catch (e2) {}
        leerDecimales()
    }
    // Decimales: los deja el contenedor (INI_DEC_QML, en Post-Inicializado y en INICIO) en DEC_CAN/DEC_PRE/DEC_RED.
    // No se leen globales con calcFormulaVelneo: da «Error: Variable inexistente» en la barra de estado de vClient.
    function leerDecimales() {
        function dec(n, actual) {
            var s = ""
            try { s = ("" + theRoot.varToString(n)).trim() } catch (e) { return actual }
            return s === "" ? actual : entero(s, actual)
        }
        decCan = dec("DEC_CAN", decCan); decPre = dec("DEC_PRE", decPre); decRed = dec("DEC_RED", decRed)
    }
    Timer { id: releeDec; interval: 400; onTriggered: leerDecimales() }   // Post-Inicializado corre despues de onCompleted
    property bool actPreVis: false     // BTN_ACT_PRE visible (POS_INI / BTN_CNF del nativo, lo calcula el contenedor)
    property int trzVis: 1             // VTA_PRE_G_TRZ.TRZ_VIS: 1 pedidos, 2 remitos, 3 facturas
    property real docSel: 0
    property string estadoMsg: ""
    property real selLid: 0            // ID de la linea elegida en la grilla (la del foco)
    // Seleccion multiple de la rejilla nativa (VTA_PRE_LIN_G): checks, Ctrl+clic, Mayus+clic y Ctrl+A
    property var marcadas: ({})        // { lid: true }
    property int nMarcadas: 0
    property int ancla: -1             // fila desde la que se extiende con Mayus
    function estaMarcada(lid) { return marcadas[String(lid)] === true }
    function fijarMarcas(m) { marcadas = m; nMarcadas = Object.keys(m).length }
    function lidDeFila(i) { var o = filasLid.objectAt(i); return o ? o.lid : 0 }
    function marcarSolo(i) { var m = {}; var l = lidDeFila(i); if (l > 0) m[String(l)] = true; fijarMarcas(m); ancla = i; selLid = l }
    function alternar(i) {
        var m = Object.assign({}, marcadas), l = lidDeFila(i)
        if (!(l > 0)) return
        if (m[String(l)]) delete m[String(l)]; else m[String(l)] = true
        fijarMarcas(m); ancla = i; selLid = l
    }
    function extenderHasta(i) {
        var a = ancla >= 0 ? ancla : i
        var m = {}
        for (var k = Math.min(a, i); k <= Math.max(a, i); k++) { var l = lidDeFila(k); if (l > 0) m[String(l)] = true }
        fijarMarcas(m); selLid = lidDeFila(i)
    }
    function marcarTodas() {
        var m = {}
        for (var k = 0; k < filasLid.count; k++) { var l = lidDeFila(k); if (l > 0) m[String(l)] = true }
        fijarMarcas(m)
    }
    function desmarcarTodas() { fijarMarcas({}); ancla = -1 }
    function clicFila(i, mods) {
        if (mods & Qt.ShiftModifier) extenderHasta(i)
        else if (mods & Qt.ControlModifier) alternar(i)
        else marcarSolo(i)
    }
    Instantiator {   // lid de cada fila del modelo (para rangos y "todas")
        id: filasLid
        model: (typeof lineas !== "undefined") ? lineas : null
        delegate: QtObject {
            readonly property real lid: Number(model.lid) || 0
            // datos editables de la linea, para saber si el modal los cambio
            readonly property string firma: [model.ref, model.dscEdt, model.dsc, model.canUnd, model.und, model.preNet,
                                             model.preIva, model.ren, model.totNet, model.totIva].join("|")
        }
    }
    // firma de la linea con ese lid ("" si no esta en el modelo)
    function firmaDeLinea(lid) {
        for (var k = 0; k < filasLid.count; k++) { var o = filasLid.objectAt(k); if (o && o.lid === Number(lid)) return o.firma }
        return ""
    }
    property string firmaAntes: ""     // firma de la linea antes de abrir LIN_EDITAR
    Timer {   // la recarga del auxModel no es inmediata: se compara cuando ya llego
        id: cmpLinea
        interval: 300; repeat: false
        onTriggered: {
            var fl = firmaDeLinea(selLid), ahora = fl + "#" + p.tot   // linea + total de cabecera (ya releido por cargar())
            estadoMsg = (fl !== "" && firmaAntes.indexOf("#") > 0 && firmaAntes.charAt(0) !== "#" && ahora === firmaAntes) ? "La línea no cambió." : "Línea actualizada."
        }
    }
    property bool mosIva: false        // EXT_EMP_M.VTA_PRE_MOS_PRE: precios con IVA (1) o netos (0)
    property string cache: ""          // sysCacheClientPath: iconos PNG del CSS de la app
    function ico(n) { return P.icoEn(cache, n) }

    // tablas estaticas -> dibujo (rejilla VTA_PRE_LIN_G)
    function icoSemDis(v) { v = "" + v; return (v === "1" || v === "2" || v === "3") ? P.estatica("SEM_REP_SUS_DIS", v) : "" }   // SEM_REP_SUS_DIS
    function icoEstPed(v) { v = "" + v; return (v === "C" || v === "I") ? P.estatica("EST_PED_LIN", v) : "" }                          // EST_PED_LIN
    function icoRefErr(v) { return ("" + v) === "1" ? P.estatica("REF_ERR", "1") : "" }                                                          // REF_ERR
    function icoEstEnt(v) { v = "" + v; return (v === "R" || v === "E" || v === "P") ? P.estatica("EST_LIN_DAT_ENT", v) : "" }   // EST_LIN_DAT_ENT
    function icoSemCom(v) { return ("" + v) === "2" ? P.estatica("SEM_ART_COM", "2") : "" }                                                          // SEM_ART_COM
    // decimales de la rejilla nativa: $DEC_CAN_ART (Cant.), $DEC_PRE (precios), 2 (%Ren), 0 (Total)
    property int decCan: 2
    property int decPre: 2
    function entero(v, defecto) { return P.entero(v, defecto) }

    ListModel {   // tabla estatica 93t4hhsr.vcd@TIP_ORD
        id: tiposOrden
        ListElement { cod: "1"; nom: "Normal" }
        ListElement { cod: "2"; nom: "Acopio" }
        ListElement { cod: "3"; nom: "Acopio por dinero" }
        ListElement { cod: "4"; nom: "Pago en obra" }
    }

    function cargar() {
        p = {
            num:      f("#NUM_PRE"),
            id:       f("#ID"),
            div:      primero(["#EMP_DIV.NAME", "#EMP_DIV"]),
            canal:    primero(["#CAN_VTA.NAME", "#CAN_VTA"]),
            mos:      Number(f("#MOS")) || 0,
            pedImp:   Number(f("#PED_IMP")) || 0,
            dirEnv:   primero(["#DIR_ENV.NAME", "#DIR_ENV"]),
            fch:      f("#FCH"),
            val:      f("#FCH_VAL"),
            ent:      f("#FCH_ENT"),
            clt:      f("#CLT"),
            cltNom:   f("#CLT.NOM_FIS"),
            cltCif:   f("#CLT.CIF"),
            cltTlf:   f("#CLT.TLF"),
            fpgCod:   f("#FPG"),
            fpg:      primero(["#FPG.NAME", "#FPG"]),
            cmrCod:   f("#CMR"),
            cmr:      primero(["#CMR.NAME", "#CMR"]),
            tar:      primero(["#VTA_TAR.NAME", "#VTA_TAR"]),
            alm:      primero(["#ALM.NAME", "#ALM"]),
            estCod:   f("#EST"),
            est:      primero(["#EST.NAME", "#EST"]),
            tipOrdCod: "" + f("#TIP_ORD"),
            tipOrd:   primero(["#TIP_ORD.NAME", "#TIP_ORD"]),
            numLin:   Number(f("#NUM_LIN_TOT")) || 0,
            totAco:   Number(f("#TOT_ACO_POR_DIN")) || 0,
            acoFac:   Number(f("#ACO_FAC")) || 0,
            aut:      primero(["#EST_AUT_VTA_PRE.NAME", "#EST_AUT_VTA_PRE"]),
            autCod:   "" + f("#EST_AUT_VTA_PRE"),
            canLinEnv: Number(f("#CAN_LIN_ENV")) || 0,
            fleMan:   Number(f("#FLE_MAN")) || 0,
            shipOrd:  "" + f("#SHIPPING_ORDER"),
            dirDsc:   "" + f("#DIR_ENV.DSC"),
            horEnt:   "" + f('timeToString(#FLE_HOR_INI,"hh:mm") + "-" + timeToString(#FLE_HOR_FIN,"hh:mm")'),
            bGen: f("#BAS_GEN_DTO"), bRed: f("#BAS_RED_DTO"), bSup: f("#BAS_SUP_DTO"), bEsp: f("#BAS_ESP_DTO"), bExe: f("#BAS_EXE_DTO"),
            pGen: f("#POR_IVA_GEN"), pRed: f("#POR_IVA_RED"), pSup: f("#POR_IVA_SUP"), pEsp: Number(f("#POR_IVA_ESP")) || 0,
            iGen: f("#IVA_GEN"), iRed: f("#IVA_RED"), iSup: f("#IVA_SUP"), iEsp: f("#IVA_ESP"),
            totBas:   f("(#BAS_TOT + #MNT_FLE)"),
            totDto:   f("(#BAS_TOT + #MNT_FLE) -(#BAS_TOT_DTO/(1+(#POR_RGO/100)))"),
            totRgoC:  f("(#BAS_TOT_DTO/(1+(#POR_RGO/100)))*(#POR_RGO/100)"),
            pctDto:   f("100-(100*(1-(#POR_DTO/100))*(1-(#POR_DTO_FPG/100)))"),
            noCalPer: Number(f("#NO_CAL_PER")) || 0,
            obs:      "" + f("#OBS"),
            cnd:      "" + f("#CND"),
            basTot:   f("#BAS_TOT"),
            porDto:   Number(f("#POR_DTO")) || 0,
            porDtoFpg: Number(f("#POR_DTO_FPG")) || 0,
            porRgo:   Number(f("#POR_RGO")) || 0,
            impDto:   f("#IMP_DTO"),
            basDto:   f("#BAS_TOT_DTO"),
            basSub:   primero(["#BAS_TOT_DTO_FLE_FPG", "#BAS_TOT_DTO"]),
            iva:      f("#IVA_TOT"),
            per:      f("#MNT_PER"),
            fle:      primero(["#MNT_FLE_FIN", "#MNT_FLE"]),
            rgo:      f("#TOT_RGO"),
            tot:      f("#TOT_PRE")
        }
    }
    function volcarEnEditores() {
        edVal.text = fecha(p.val)
        edEnt.text = fecha(p.ent)
        edObs.text = p.obs
        edCnd.text = p.cnd
        edDto.text = porcTxt(p.porDto)
        cbFpg.elegir(p.fpgCod)
        cbCmr.elegir(p.cmrCod)
        cbTip.elegir(p.tipOrdCod)
    }

    Component.onCompleted: {
        cache = "" + f("sysCacheClientPath")
        leerDecimales()
        releeDec.start()
        cargar()
        orig = { val: fecha(p.val), ent: fecha(p.ent), obs: p.obs, cnd: p.cnd,
                 fpg: "" + p.fpgCod, cmr: "" + p.cmrCod, tip: p.tipOrdCod, dto: p.porDto }
        volcarEnEditores()
    }

    // ---------- cambios ----------
    readonly property bool chgVal: edVal.text.trim() !== orig.val
    readonly property bool chgEnt: edEnt.text.trim() !== orig.ent
    readonly property bool chgObs: edObs.text !== orig.obs
    readonly property bool chgCnd: edCnd.text !== orig.cnd
    readonly property bool chgFpg: cbFpg.valor !== "" && cbFpg.valor !== orig.fpg
    readonly property bool chgCmr: cbCmr.valor !== "" && cbCmr.valor !== orig.cmr
    readonly property bool chgTip: cbTip.valor !== "" && cbTip.valor !== orig.tip
    readonly property real dtoNuevo: parsearPorc(edDto.text)
    readonly property bool chgDto: !isNaN(dtoNuevo) && Math.abs(dtoNuevo - orig.dto) > 0.00005
    readonly property bool hayCambios: chgVal || chgEnt || chgObs || chgCnd || chgFpg || chgCmr || chgTip || chgDto
    readonly property bool valOk: edVal.text.trim() === "" ? orig.val === "" : parsearFecha(edVal.text) !== null
    readonly property bool entOk: edEnt.text.trim() === "" ? orig.ent === "" : parsearFecha(edEnt.text) !== null
    readonly property bool dtoOk: !isNaN(dtoNuevo) && dtoNuevo >= -100 && dtoNuevo <= 100
    readonly property bool tipOk: !(chgTip && cbTip.valor === "3" && p.numLin > 0)
    readonly property bool todoOk: valOk && entOk && dtoOk && tipOk
    // aviso del tope de descuento del vendedor elegido (la regla real la aplica el contenedor)
    readonly property real maxDtoCmr: Number(cbCmr.extra) || 0
    readonly property bool superaMax: dtoOk && maxDtoCmr > 0 && dtoNuevo > maxDtoCmr

    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }

    function enviar(accion) {
        if (ocupado) return
        if (accion !== "CANCELAR" && !todoOk) {
            estadoMsg = !tipOk ? "No se puede elegir Acopio por dinero: el presupuesto ya tiene líneas."
                      : !dtoOk ? "El % de descuento no es válido."
                      : "Revisá las fechas marcadas en rojo (formato dd/mm/aa)."
            return
        }
        try {
            if (accion !== "CANCELAR") pasarCambios()
            theRoot.setVar("ACCION", accion)
        } catch (e) { estadoMsg = "No se pudieron pasar los datos: " + e; return }
        var c = contenedor()
        if (!c || !c.startTimer) { estadoMsg = "No encuentro el formulario contenedor."; return }
        ocupado = true
        espera.accion = accion
        estadoMsg = accion === "GRABAR" ? "Grabando…" : (accion === "CANCELAR" ? "Cancelando…" : "Aplicando…")
        espera.intentos = 0
        c.startTimer(100)
        espera.restart()
    }
    // CHG_* / NUE_* de la cabecera: el contenedor los aplica (QTIM3, bloque A00) antes de la accion
    function pasarCambios() {
                var dv = parsearFecha(edVal.text), de = parsearFecha(edEnt.text)
                theRoot.setVar("CHG_FCH_VAL", chgVal && dv !== null)
                theRoot.setVar("CHG_FCH_ENT", chgEnt && de !== null)
                theRoot.setVar("CHG_OBS", chgObs)
                theRoot.setVar("CHG_CND", chgCnd)
                if (dv !== null) theRoot.setVar("NUE_FCH_VAL", dv)
                if (de !== null) theRoot.setVar("NUE_FCH_ENT", de)
                theRoot.setVar("NUE_OBS", edObs.text)
                theRoot.setVar("NUE_CND", edCnd.text)
                theRoot.setVar("CHG_FPG", chgFpg)
                theRoot.setVar("CHG_CMR", chgCmr)
                theRoot.setVar("CHG_TIP_ORD", chgTip)
                theRoot.setVar("CHG_POR_DTO", chgDto)
                if (chgFpg) theRoot.setVar("NUE_FPG", Number(cbFpg.valor))
                if (chgCmr) theRoot.setVar("NUE_CMR", Number(cbCmr.valor))
                if (chgTip) theRoot.setVar("NUE_TIP_ORD", cbTip.valor)
                if (chgDto) theRoot.setVar("NUE_POR_DTO", dtoNuevo)
    }

    // Cambio de cliente: el contenedor abre el localizador nativo y replica LOC_CLT + VAL_CHG_CLT + CHG_CLT.
    // Se aplica en el momento (no espera a Grabar); si hay otra tarifa, Velneo pregunta y guarda la ficha.
    // Botones de cliente y vendedor (como el menu de botones de la ficha nativa): el contenedor abre
    // el localizador o el formulario nativo (ACC_QML) y el QML espera a que termine.
    readonly property var accionesUI: ["CLIENTE", "CLT_NUEVO", "CLT_EDITAR", "CMR_LOCALIZAR", "CMR_NUEVO", "CMR_EDITAR",
                                       "LIN_AGREGAR", "LIN_EDITAR", "LIN_ELIMINAR",
                                       "ELIMINAR", "CONFIRMAR", "ANALIZAR", "IMPRIMIR", "OJO", "ENV_WP", "DUPLICAR",
                                       "ACT_PRE", "AUTORIZAR", "FAC_ACO", "DEF_REN", "GEN_PED", "CAN_PED", "ABRIR",
                                       "DOC_ALTA", "DOC_BAJA", "INICIO", "FLE_MAN", "CAL_FLETE",
                                       "RET_ALL", "ENV_ALL", "TIP_FLE", "DIR_ALTA", "DIR_EDITAR", "DIR_LOCALIZAR", "IVA_ESP", "CAL_SAL", "NO_CAL_PER", "ACO_MNT", "IVA_ESP_POR", "IVA_TEST"]
    // acciones de ficha que primero aplican lo editado en la cabecera (bloque A00 del contenedor)
    readonly property var accionesConCambios: ["CONFIRMAR", "ANALIZAR", "IMPRIMIR", "OJO", "ENV_WP", "ACT_PRE",
                                               "GEN_PED", "DEF_REN", "AUTORIZAR",
                                               "RET_ALL", "ENV_ALL", "TIP_FLE", "DIR_ALTA", "DIR_EDITAR", "DIR_LOCALIZAR", "IVA_ESP", "CAL_SAL", "NO_CAL_PER", "ACO_MNT", "IVA_ESP_POR", "IVA_TEST"]
    function pedirAccionUI(accion, mensaje) {
        if (ocupado) return
        try { theRoot.setVar("ACCION", accion) } catch (e) { estadoMsg = "No se pudo avisar al contenedor: " + e; return }
        var c = contenedor()
        if (!c || !c.startTimer) { estadoMsg = "No encuentro el formulario contenedor."; return }
        espera.cltAntes = "" + p.clt
        espera.cmrAntes = "" + p.cmrCod
        espera.sinTocar = { fpg: !chgFpg, cmr: !chgCmr, tip: !chgTip, dto: !chgDto }
        ocupado = true
        espera.accion = accion
        estadoMsg = mensaje
        espera.intentos = 0
        c.startTimer(100)
        espera.restart()
    }
    function cambiarCliente() { pedirAccionUI("CLIENTE", "Elegí el cliente en el localizador…") }
    function nuevoCliente()   { pedirAccionUI("CLT_NUEVO", "Completá el alta del cliente…") }
    function editarCliente()  { pedirAccionUI("CLT_EDITAR", "Editando la ficha del cliente…") }
    function buscarVendedor() { pedirAccionUI("CMR_LOCALIZAR", "Elegí el vendedor en el localizador…") }
    function nuevoVendedor()  { pedirAccionUI("CMR_NUEVO", "Completá el alta del vendedor…") }
    function editarVendedor() { pedirAccionUI("CMR_EDITAR", "Editando la ficha del vendedor…") }

    // Lineas: el contenedor replica AGR_MULT_LIN (F6), BTN_ELI (F8) y el doble clic de la rejilla nativa.
    // Agregar graba antes la cabecera (como la ficha nativa).
    function agregarLineas() { pedirAccionUI("LIN_AGREGAR", "Elegí los artículos en la ventana de búsqueda…") }
    function lineaConId(accion, mensaje) {
        if (!(selLid > 0)) { estadoMsg = "Elegí primero una línea de la grilla."; return }
        try { theRoot.setVar("LIN_ID", selLid) } catch (e) { estadoMsg = "No se pudo pasar la línea: " + e; return }
        pedirAccionUI(accion, mensaje)
    }
    function editarLinea() { firmaAntes = firmaDeLinea(selLid) + "#" + p.tot; lineaConId("LIN_EDITAR", "Editando la línea…") }
    function quitarLinea() {
        var ids = Object.keys(marcadas)
        if (ids.length === 0 && selLid > 0) ids = [String(selLid)]
        if (ids.length === 0) { estadoMsg = "Marcá primero una o más líneas de la grilla."; return }
        try { theRoot.setVar("LIN_IDS", "," + ids.join(",") + ",") } catch (e) { estadoMsg = "No se pudieron pasar las líneas: " + e; return }
        pedirAccionUI("LIN_ELIMINAR", ids.length === 1 ? "Confirmá la baja de la línea…" : "Confirmá la baja de las " + ids.length + " líneas…")
    }
    function despuesDeLineas(accion) {
        cargar()
        try { theRoot.LoadAuxModel("lineas") } catch (e) {}
        recargarModelo("percep")
        if (accion === "LIN_ELIMINAR") { selLid = 0; desmarcarTodas() }
        estadoMsg = accion === "LIN_AGREGAR" ? "Líneas actualizadas: " + lista.count + (lista.count === 1 ? " artículo." : " artículos.")
                  : accion === "LIN_EDITAR"  ? "Revisando la línea…"
                  : "Listo. Revisá las líneas y los totales."
        if (accion === "LIN_EDITAR") cmpLinea.restart()
    }

    // Botones de la ficha: el contenedor corre la copia del manejador nativo (ACC3_QML)
    function accionFicha(accion, mensaje) {
        if (ocupado) return
        if (accionesConCambios.indexOf(accion) >= 0) {
            if (!todoOk) { estadoMsg = "Revisá los datos marcados en rojo antes de seguir."; return }
            try { pasarCambios() } catch (e) { estadoMsg = "No se pudieron pasar los datos: " + e; return }
        }
        pedirAccionUI(accion, mensaje)
    }
    function idsMarcadas() {
        var ids = Object.keys(marcadas)
        if (ids.length === 0 && selLid > 0) ids = [String(selLid)]
        return ids
    }
    function definirRentabilidad() {   // VTA_PRE_G_DET.DEF_REN: sobre las lineas marcadas
        var ids = idsMarcadas()
        if (ids.length === 0) { estadoMsg = "Marcá primero una o más líneas de la grilla."; return }
        try { theRoot.setVar("LIN_IDS", "," + ids.join(",") + ",") } catch (e) { estadoMsg = "" + e; return }
        accionFicha("DEF_REN", "Indicá la rentabilidad…")
    }
    function cantidadAPedir(lid, valor) {   // VTA_PRE_LIN_G_PED: columna editable CAN_PED_NUE
        try { theRoot.setVar("LIN_ID", lid); theRoot.setVar("CAN_PED", valor) } catch (e) { estadoMsg = "" + e; return }
        pedirAccionUI("CAN_PED", "Guardando la cantidad a pedir…")
    }
    function abrirDoc(tab, id) {   // formulario de modificacion de las rejillas de Trazabilidad / Documentos
        if (!(Number(id) > 0)) return
        try { theRoot.setVar("ABR_TAB", tab); theRoot.setVar("ABR_ID", Number(id)) } catch (e) { estadoMsg = "" + e; return }
        pedirAccionUI("ABRIR", "Abriendo la ficha…")
    }
    function bajaDoc() {
        if (!(docSel > 0)) { estadoMsg = "Elegí primero un documento."; return }
        try { theRoot.setVar("ABR_ID", docSel) } catch (e) { estadoMsg = "" + e; return }
        pedirAccionUI("DOC_BAJA", "Confirmá la baja del documento…")
    }
    function entregaMarcadas(accion, mensaje) {   // VTA_PRE_G_DAT_ENT.RET / ENV: sobre las lineas marcadas
        var ids = idsMarcadas()
        if (ids.length === 0) { estadoMsg = "Marcá primero una o más líneas de la grilla."; return }
        try { theRoot.setVar("LIN_IDS", "," + ids.join(",") + ",") } catch (e) { estadoMsg = "" + e; return }
        accionFicha(accion, mensaje)
    }
    function marcarIvaEspecial() {   // VTA_PRE_G_IMP_TOT.BTN_CHK
        try { theRoot.setVar("BTN_CHK", p.pEsp === 100 ? 0 : 1) } catch (e) { estadoMsg = "" + e; return }
        accionFicha("IVA_ESP", "Aplicando IVA especial…")
    }
    function noCalcularPercepciones() {   // VTA_PRE_G_IMP_TOT.NO_CAL_REC
        try { theRoot.setVar("NUE_NO_CAL", p.noCalPer ? 0 : 1) } catch (e) { estadoMsg = "" + e; return }
        accionFicha("NO_CAL_PER", p.noCalPer ? "Volviendo a calcular percepciones…" : "Quitando percepciones…")
    }
    function montoAcopio(valor) {   // TOT_ACO_POR_DIN editable
        try { theRoot.setVar("NUE_TOT_ACO", valor) } catch (e) { estadoMsg = "" + e; return }
        accionFicha("ACO_MNT", "Guardando el monto de acopio…")
    }
    function porcIvaEspecial(valor) {   // POR_IVA_ESP editable
        try { theRoot.setVar("NUE_POR_IVA_ESP", valor) } catch (e) { estadoMsg = "" + e; return }
        accionFicha("IVA_ESP_POR", "Guardando el % de IVA especial…")
    }
    function recargarModelo(n) { try { theRoot.LoadAuxModel(n) } catch (e) {} }
    function leerActPre() {
        var v = ""
        try { v = "" + theRoot.varToString("ACT_PRE_VIS") } catch (e) {}
        actPreVis = (v === "1" || v === "true")
    }
    function reiniciarEdicion() {   // la cabecera ya quedo aplicada en la ficha: nuevo punto de partida
        orig = { val: fecha(p.val), ent: fecha(p.ent), obs: p.obs, cnd: p.cnd,
                 fpg: "" + p.fpgCod, cmr: "" + p.cmrCod, tip: p.tipOrdCod, dto: p.porDto }
        volcarEnEditores()
    }
    function despuesDeAccion(accion) {
        cargar()
        leerActPre()
        leerVarsExtra()
        recargarModelo("percep")
        if (["RET_ALL", "ENV_ALL", "TIP_FLE", "IVA_ESP", "NO_CAL_PER", "IVA_TEST"].indexOf(accion) >= 0) recargarModelo("lineas")
        if (accionesConCambios.indexOf(accion) >= 0) reiniciarEdicion()
        if (["ACT_PRE", "DEF_REN", "GEN_PED", "CAN_PED", "INICIO", "CONFIRMAR", "CAL_FLETE"].indexOf(accion) >= 0) recargarModelo("lineas")
        if (["CONFIRMAR", "GEN_PED", "FAC_ACO", "ABRIR"].indexOf(accion) >= 0) { recargarModelo("trzPed"); recargarModelo("trzAlb"); recargarModelo("trzFac") }
        if (accion === "DOC_ALTA" || accion === "DOC_BAJA" || accion === "ABRIR") { recargarModelo("docs"); docSel = 0 }
        estadoMsg = accion === "INICIO" ? ""
                  : accion === "ACT_PRE" ? "Precios revisados."
                  : accion === "DEF_REN" ? "Rentabilidad aplicada a las líneas marcadas."
                  : accion === "CAN_PED" ? ""
                  : accion === "FLE_MAN" ? (p.fleMan ? "Flete manual." : "Flete automático.")
                  : accion === "CAL_FLETE" ? "Costo de flete actualizado."
                  : accion === "CAL_SAL" ? "Saldo de acopio calculado."
                  : "Listo."
    }
    Timer {   // POS_INI del nativo: precios desactualizados (BTN_ACT_PRE), MOS y estado de lineas
        id: inicio
        interval: 300; running: true; repeat: false
        onTriggered: if (Number(p.id) > 0 && !ocupado) pedirAccionUI("INICIO", "Revisando precios…")
    }

    function despuesDeVendedor() {
        cargar()
        try { theRoot.LoadAuxModel("cmrs") } catch (e) {}
        if (("" + p.cmrCod) !== espera.cmrAntes) {
            orig = { val: orig.val, ent: orig.ent, obs: orig.obs, cnd: orig.cnd, fpg: orig.fpg,
                     cmr: "" + p.cmrCod, tip: orig.tip, dto: orig.dto }
            cbCmr.elegir(p.cmrCod)
            estadoMsg = "Vendedor cambiado a " + (p.cmr || p.cmrCod) + "."
        } else {
            estadoMsg = espera.accion === "CMR_EDITAR" ? "Ficha del vendedor cerrada." : "El vendedor no cambió."
        }
    }

    function despuesDeCliente() {
        cargar()
        // los campos que el usuario no habia tocado toman lo que puso Velneo con el cliente nuevo
        var o = orig, s = espera.sinTocar
        orig = { val: o.val, ent: o.ent, obs: o.obs, cnd: o.cnd,
                 fpg: s.fpg ? "" + p.fpgCod : o.fpg,
                 cmr: s.cmr ? "" + p.cmrCod : o.cmr,
                 tip: s.tip ? p.tipOrdCod : o.tip,
                 dto: s.dto ? p.porDto : o.dto }
        if (s.fpg) cbFpg.elegir(p.fpgCod)
        if (s.cmr) cbCmr.elegir(p.cmrCod)
        if (s.tip) cbTip.elegir(p.tipOrdCod)
        if (s.dto) edDto.text = porcTxt(p.porDto)
        try { theRoot.LoadAuxModel("lineas") } catch (e) {}
        estadoMsg = ("" + p.clt) !== espera.cltAntes
                    ? "Cliente cambiado a " + (p.cltNom || p.clt) + ". Revisá precios y totales."
                    : "El cliente no cambió."
    }

    Timer {   // espera a que el contenedor procese (ACCION vuelve a "") y para su timer
        id: espera
        property int intentos: 0
        property string accion: ""
        property string cltAntes: ""
        property string cmrAntes: ""
        property var sinTocar: ({})
        // las acciones de UI dejan abierto un localizador, una ficha o la linea: se espera sin limite
        // (como el listado: un corte a los 6 min perdia lo elegido); las demas, 9 s
        readonly property int limite: accionesUI.indexOf(accion) >= 0 ? 2147483647 : 60
        interval: 150; repeat: true
        onTriggered: {
            intentos++
            var pendiente = "?"
            try { pendiente = theRoot.varToString("ACCION") } catch (e) {}
            if (pendiente === "" || intentos > limite) {
                stop()
                try { var c = contenedor(); if (c) c.stopTimer() } catch (e2) {}
                ocupado = false
                if (intentos <= limite) {
                    if (accion === "CLIENTE" || accion === "CLT_NUEVO") { despuesDeCliente(); return }
                    if (accion === "CLT_EDITAR") { cargar(); estadoMsg = "Ficha del cliente cerrada."; return }
                    if (accion.indexOf("CMR_") === 0) { despuesDeVendedor(); return }
                    if (accion.indexOf("LIN_") === 0) { despuesDeLineas(accion); return }
                    despuesDeAccion(accion); return
                }
                cargar()   // si la ficha sigue abierta (p.ej. fallo una validacion), refrescar
                estadoMsg = intentos > limite ? "El formulario no respondió. Probá de nuevo."
                                              : "La ficha sigue abierta: revisá el mensaje de Velneo."
            }
        }
    }

    Shortcut { sequence: "Ctrl+S"; enabled: !soloLectura && !ocupado; onActivated: enviar("GRABAR") }
    Shortcut { sequence: "Esc"; enabled: !ocupado; onActivated: enviar("CANCELAR") }
    Shortcut { sequence: "F6"; enabled: !soloLectura && !ocupado; onActivated: agregarLineas() }   // como BTN_MAS nativo
    Shortcut { sequence: "F8"; enabled: !soloLectura && !ocupado && (selLid > 0 || nMarcadas > 0); onActivated: quitarLinea() }   // como BTN_BAJ
    Shortcut { sequence: "Ctrl+A"; enabled: lista.activeFocus; onActivated: marcarTodas() }

    component Campo: S.Campo { bloqueado: soloLectura || ocupado }
    component Lectura: S.Lectura {}
    component Etiqueta: S.Etiqueta {}
    component Lista: S.Lista { bloqueado: soloLectura || ocupado }
    component CampoFecha: S.CampoFecha { bloqueado: soloLectura || ocupado }
    component Tarjeta: S.Tarjeta {}
    component Flecha: S.Flecha {}
    component Icono: S.Icono {}
    component BotonNativo: S.BotonNativo {}
    component BotonImagen: S.BotonImagen {}
    component BotonMenu: S.BotonMenu {}
    component MenuNativo: S.MenuNativo {}
    component Pestana: S.Pestana {}
    component Total: S.Total {}
    readonly property int anchoCabVert: T.anchoCabVert   // cabecera vertical de la rejilla (texto blanco en el SEP)
    component Cabecera: S.Cabecera {}
    component Celda: S.Celda {}
    component Chequeo: S.Chequeo {}
    component Casilla: S.Casilla {}
    component AreaNota: S.AreaNota { bloqueado: soloLectura || ocupado }
    component RejillaSimple: S.RejillaSimple {}
    component Vacio: S.Vacio {}
    component Radio: S.Radio {}

    MenuNativo {   // menu VTA_PRE_G_BTN_CLT
        id: menuCliente
        MenuItem { text: "Localizar cliente"; enabled: !soloLectura && !ocupado && p.acoFac === 0; onTriggered: cambiarCliente() }
        MenuItem { text: "Nuevo cliente"; enabled: !soloLectura && !ocupado && p.acoFac === 0; onTriggered: nuevoCliente() }
        MenuItem { text: "Editar cliente"; enabled: !ocupado && Number(p.clt) > 0; onTriggered: editarCliente() }
    }

    MenuNativo {   // menu VTA_PRE_G_BTN_DIR_ENV
        id: menuDirEnv
        MenuItem { text: "Alta de dirección de envío"; enabled: !soloLectura && !ocupado; onTriggered: accionFicha("DIR_ALTA", "Completá el alta de la dirección…") }
        MenuItem { text: "Localizar dirección de envío"; enabled: !soloLectura && !ocupado; onTriggered: accionFicha("DIR_LOCALIZAR", "Elegí la dirección de envío…") }
        MenuItem { text: "Editar dirección de envío"; enabled: !ocupado && p.dirDsc !== ""; onTriggered: accionFicha("DIR_EDITAR", "Editando la dirección de envío…") }
    }
    Repeater {   // suma de volumen y peso para el pie de la rejilla de entrega
        id: repEnt
        model: (typeof lineas !== "undefined") ? lineas : null
        onItemAdded: sumarEntrega()
        onItemRemoved: sumarEntrega()
        delegate: Item { width: 0; height: 0; visible: false
                         readonly property real vol: Number(model.volTot) || 0
                         readonly property real pes: Number(model.pesTot) || 0 }
    }

    MenuNativo {   // menu VTA_PRE_G_BTN_OPC (los puntos de insercion OPC_INS / OPC_INS_TAB no tienen acciones)
        id: menuOpciones
        MenuItem { text: "Duplicar"; enabled: !ocupado && Number(p.id) > 0; onTriggered: accionFicha("DUPLICAR", "Duplicando el presupuesto…") }
        MenuItem { text: "Imprimir"; enabled: !ocupado; onTriggered: accionFicha("IMPRIMIR", "Elegí el informe…") }
        MenuItem { text: "Enviar por Whatsapp"; enabled: !ocupado; onTriggered: accionFicha("ENV_WP", "Enviando por WhatsApp…") }
        MenuItem { text: "Generar factura acopio por dinero"; enabled: !ocupado && !soloLectura; height: visible ? implicitHeight : 0
                   visible: p.tipOrdCod === "3"; onTriggered: accionFicha("FAC_ACO", "Generando la factura…") }
    }

    // ---------- pantalla: misma distribucion y medidas que la ficha nativa VTA_PRE_G ----------
    Pane {
        anchors.fill: parent
        padding: 0
        font.family: "Arial"
        font.pixelSize: 14
        background: Rectangle { color: tema.fondo }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true
                Layout.leftMargin: 11; Layout.rightMargin: 14; Layout.topMargin: 18
                spacing: 10

                // LAY_TIT + LAY_ID: titulo subrayado (TXT_TIT_TST) / division y codigo / estado
                RowLayout {
                    Layout.fillWidth: true; spacing: 0
                    Label { text: "Presupuesto de venta"; color: tema.texto; font.pixelSize: 24; font.underline: true }
                    Item { Layout.fillWidth: true }
                    Label { text: ("" + p.div) + "/ Código: " + numero(p.id, 0); color: tema.texto; Layout.rightMargin: 40 }
                    Label { text: "Estado"; color: tema.texto; Layout.rightMargin: 8 }
                    Rectangle {   // OBJ_DIB (#EST_FRM.ICON): punto + estado sobre fondo del color del estado
                        radius: 4; height: 20
                        Layout.preferredWidth: 90
                        color: fondoEstado(p.estCod)
                        Rectangle { width: 7; height: 7; radius: 4; color: colorEstado(p.estCod); anchors.verticalCenter: parent.verticalCenter; x: 9 }
                        Label { x: 28; anchors.verticalCenter: parent.verticalCenter; text: "" + (p.est || ""); color: colorEstado(p.estCod); font.bold: true; font.pixelSize: 12 }
                    }
                }

                // LAY_CAB: 3 filas
                GridLayout {
                    Layout.fillWidth: true; Layout.topMargin: 12
                    columns: 6; rowSpacing: 10; columnSpacing: 8

                    // fila 1
                    Etiqueta { text: "Nº Presupuesto"; Layout.preferredWidth: 98 }
                    Lectura { texto: "" + p.num; Layout.preferredWidth: 170 }
                    RowLayout {
                        Layout.preferredWidth: 99; spacing: 7
                        BotonMenu { menu: menuCliente; ayuda: "Localizar, nuevo o editar cliente" }
                        Etiqueta { text: "Cliente" }
                    }
                    Rectangle {   // CLT (#CLT.NAME): se elige con el menu, como el localizador nativo
                        Layout.fillWidth: true; Layout.minimumWidth: 60; implicitHeight: 32
                        radius: 5; color: tema.blanco; border.color: tema.borde; border.width: 1
                        Label {
                            anchors.fill: parent; anchors.leftMargin: 7; anchors.rightMargin: 7
                            verticalAlignment: Text.AlignVCenter
                            text: "" + (p.cltNom || "")
                            color: tema.textoEdit; elide: Text.ElideRight
                        }
                        MouseArea { anchors.fill: parent; enabled: !ocupado; onDoubleClicked: cambiarCliente() }
                    }
                    RowLayout {
                        Layout.columnSpan: 2; spacing: 26; Layout.leftMargin: 12
                        Radio { text: "Mostrador"; checked: p.mos !== 0; enabled: false }
                        Radio { text: "Cta. cte."; checked: p.mos === 0; enabled: false }
                    }

                    // fila 2
                    Etiqueta { text: "Fecha" }
                    Lectura { texto: fecha(p.fch); Layout.preferredWidth: 170 }
                    Etiqueta { text: "Vendedor"; Layout.preferredWidth: 99 }
                    Lista {
                        id: cbCmr; Layout.fillWidth: true; Layout.minimumWidth: 60
                        modelo: (typeof cmrs !== "undefined") ? cmrs : null
                        cambiado: chgCmr; rolExtra: "max"; textoSinLista: "" + p.cmr
                    }
                    Etiqueta { text: "Tipo"; Layout.leftMargin: 1; Layout.preferredWidth: 50 }
                    Lista {
                        id: cbTip; Layout.preferredWidth: 170
                        modelo: tiposOrden; cambiado: chgTip; valido: tipOk
                        enabled: p.totAco === 0
                        deshabilitar: function(cod) { return cod === "3" && p.numLin > 0 }
                    }

                    // fila 3
                    Etiqueta { text: "Fecha validez" }
                    CampoFecha { id: edVal; Layout.preferredWidth: 170; placeholderText: "dd/mm/aa"; valido: valOk; cambiado: chgVal }
                    Etiqueta { text: "Forma de pago"; Layout.preferredWidth: 99 }
                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Lista {
                            id: cbFpg; Layout.fillWidth: true; Layout.minimumWidth: 60
                            modelo: (typeof fpgs !== "undefined") ? fpgs : null
                            cambiado: chgFpg; textoSinLista: "" + p.fpg
                        }
                        Etiqueta { text: "Canal de venta" }
                        Lista { Layout.fillWidth: true; enabled: false; modelo: null; textoSinLista: "" + (p.canal || "") }
                    }
                    Item { Layout.columnSpan: 2; implicitHeight: 32 }
                }

                // LAY_DET: separador SEP
                ColumnLayout {
                    Layout.fillWidth: true; Layout.fillHeight: true
                    Layout.topMargin: 10
                    spacing: 0
                    TabBar {
                        id: pestanas; objectName: "pestanas"
                        Layout.fillWidth: true
                        spacing: 0
                        background: Item {}
                        Pestana { text: "Artículos" }
                        Pestana { text: "Datos de entrega" }
                        Pestana { text: "Pedidos"; visible: p.tipOrdCod === "3" }
                        Pestana { text: "Impuestos" }
                        Pestana { text: "Observaciones" }
                        Pestana { text: "Trazabilidad" }
                        Pestana { text: "Documentos" }
                    }
                    Rectangle {   // QTabWidget::pane blanco, sin borde
                        Layout.fillWidth: true; Layout.fillHeight: true
                        color: tema.blanco

                        StackLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 14; anchors.rightMargin: 8; anchors.topMargin: 10; anchors.bottomMargin: 8
                            currentIndex: pestanas.currentIndex

                            // VTA_PRE_G_DET: BTN_MAS, BTN_BAJ, BTN_DEF_REN, tarifa y rejilla VTA_PRE_LIN_G
                            ColumnLayout {
                                spacing: 6
                                RowLayout {
                                    spacing: 0
                                    BotonImagen { icono: "ALT"; reserva: "+"; ayuda: "Agregar artículos (F6)"; Layout.leftMargin: 4
                                                  enabled: !soloLectura && !ocupado; onClicked: agregarLineas() }
                                    BotonImagen { icono: "BAJ"; reserva: "🗑"; ayuda: "Quitar las líneas marcadas (F8)"; Layout.leftMargin: 18
                                                  enabled: !soloLectura && !ocupado; onClicked: quitarLinea() }
                                    BotonImagen { icono: "REN"; reserva: "$"; ayuda: "Definir rentabilidad"; Layout.leftMargin: 18
                                                  enabled: !soloLectura && !ocupado; onClicked: definirRentabilidad() }
                                    Etiqueta { text: "Tarifa de venta"; Layout.leftMargin: 18 }
                                    Lista { anchoPorTexto: true; Layout.leftMargin: 16; enabled: false; modelo: null; textoSinLista: "" + (p.tar || "") }
                                    Repeater {   // auxModel "cfg": una fila con mosIva
                                        model: (typeof cfg !== "undefined") ? cfg : null
                                        delegate: Item {
                                            visible: false; width: 0; height: 0
                                            readonly property bool v: Number(model.mosIva) === 1
                                            onVChanged: root.mosIva = v
                                            Component.onCompleted: root.mosIva = v
                                        }
                                    }
                                    Item { Layout.fillWidth: true }
                                }
                                // Rejilla VTA_PRE_LIN_G: cabecera vertical on (en el SEP se pinta blanca: margen de 21 px),
                                // alto de cuerpo 32, sin lineas, sin pie, fondo par = blanco (CSS). Columnas y anchos de la nativa:
                                // SKU 85 | Articulo 200 estirable | Cant. 100 | Precio 120 | %Ren 80 | Total 120.
                                // QHeaderView::section: 12 px gris-40, padding 2, linea inferior gris-20
                                Rectangle {
                                    Layout.fillWidth: true; height: 26; color: tema.blanco
                                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: tema.linea }
                                    Casilla {
                                        x: 0; anchors.verticalCenter: parent.verticalCenter
                                        visible: lista.count > 0
                                        marcada: lista.count > 0 && nMarcadas === lista.count
                                        onAlternada: marcada ? desmarcarTodas() : marcarTodas()
                                    }
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: root.anchoCabVert; anchors.rightMargin: 0; spacing: 0
                                        Cabecera { text: "SKU"; Layout.preferredWidth: 85 }
                                        Cabecera { text: "▾  Artículo"; Layout.fillWidth: true; Layout.minimumWidth: 200 }
                                        Cabecera { text: "Cant."; Layout.preferredWidth: 100 }
                                        Cabecera { text: mosIva ? "Precio con IVA" : "Precio neto"; Layout.preferredWidth: 120 }
                                        Cabecera { text: "%Ren"; Layout.preferredWidth: 80 }
                                        Cabecera { text: mosIva ? "Total con IVA" : "Total neto"; Layout.preferredWidth: 120 }
                                    }
                                }
                                ListView {
                                    id: lista
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    clip: true
                                    activeFocusOnTab: true
                                    keyNavigationEnabled: false
                                    model: (typeof lineas !== "undefined") ? lineas : null
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                    // QTableView::item: blanco, texto gris-100; :hover texto negro; :selected #DDEEFF y texto negro
                                    delegate: Rectangle {
                                        id: fila
                                        width: ListView.view.width; height: 32   // Alto de cuerpo
                                        readonly property bool elegida: estaMarcada(model.lid)
                                        readonly property bool encima: raton.containsMouse
                                        color: elegida ? tema.filaElegida : (encima ? tema.filaHover : tema.blanco)
                                        // color de texto de cada columna en la nativa: rol Text (gris-100) o negro fijo
                                        function tinta(negroFijo) { return (elegida || encima || negroFijo) ? tema.negro : tema.texto }
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: root.anchoCabVert; spacing: 0
                                            Celda { Layout.preferredWidth: 85; icono: icoSemDis(model.semDis)          // #ART.SEM_REP_SUS_DIS.ICON
                                                    texto: "" + (model.ref || ""); color: fila.tinta(false) }          // #ART.REF
                                            Celda { Layout.fillWidth: true; Layout.minimumWidth: 200
                                                    texto: "" + (model.dscEdt || model.dsc || ""); color: fila.tinta(true) }   // #DSC_EDT
                                            Celda { Layout.preferredWidth: 100; icono: icoEstPed(model.estPed)         // #EST_PED_LIN.ICON
                                                    texto: numero(model.canUnd, decCan) + (model.und ? " " + model.und : ""); color: fila.tinta(true) }
                                            Celda { Layout.preferredWidth: 120; icono: icoRefErr(model.refErr)         // #REF_ERR.ICON
                                                    texto: "$ " + numero(mosIva ? model.preIva : model.preNet, decPre); color: fila.tinta(false) }
                                            Celda { Layout.preferredWidth: 80
                                                    texto: numero(model.ren, 2) + " %"; color: fila.tinta(true) }
                                            Celda { Layout.preferredWidth: 120; icono: icoSemCom(model.semCom)         // #ART.SEM_ART_COM.ICON
                                                    texto: "$ " + numero(mosIva ? model.totIva : model.totNet, 0); color: fila.tinta(false) }
                                        }
                                        MouseArea {
                                            id: raton
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            onClicked: function(m) { lista.forceActiveFocus(); lista.currentIndex = index; clicFila(index, m.modifiers) }
                                            onDoubleClicked: {   // Formulario de modificacion de la rejilla: VTA_PRE_LIN_G
                                                marcarSolo(index)
                                                // Con el presupuesto confirmado («A») la linea tambien se abre, como en el nativo:
                                                // su POS_INI la deja de solo lectura (sin solapas de edicion ni Aceptar).
                                                if (!ocupado) editarLinea()
                                            }
                                        }
                                        Casilla {   // seleccion multiple: check en la cabecera vertical
                                            x: 0; anchors.verticalCenter: parent.verticalCenter
                                            marcada: fila.elegida
                                            onAlternada: { lista.forceActiveFocus(); lista.currentIndex = index; alternar(index) }
                                        }
                                    }
                                    Label {
                                        anchors.centerIn: parent
                                        visible: lista.count === 0 && typeof lineas === "undefined"
                                        text: "No llegó el modelo 'lineas'"
                                        color: tema.suave
                                    }
                                }
                            }

                            // VTA_PRE_G_DAT_ENT: Retira / Envia todo, direccion de envio, tipo de envio y rejilla VTA_PRE_LIN_G_DET_ENT
                            ColumnLayout {
                                spacing: 6
                                RowLayout {   // FCH_ENT de la cabecera
                                    Layout.leftMargin: 8; spacing: 10
                                    Etiqueta { text: "Fecha de entrega" }
                                    CampoFecha { id: edEnt; Layout.preferredWidth: 170; placeholderText: "dd/mm/aa"; valido: entOk; cambiado: chgEnt }
                                }
                                RowLayout {   // LAY_HOR: espaciado 16, margen izquierdo 8
                                    Layout.fillWidth: true; Layout.leftMargin: 8; spacing: 16
                                    AbstractButton {   // BTN_RET
                                        id: btnRet
                                        implicitWidth: 117; implicitHeight: 32; hoverEnabled: true
                                        enabled: !soloLectura && !ocupado
                                        ToolTip.visible: hovered; ToolTip.text: "Retira todo"
                                        onClicked: entregaMarcadas("RET_ALL", "Marcando las líneas como retira…")
                                        contentItem: Image { source: P.estatica("EST_LIN_DAT_ENT", "R"); fillMode: Image.Pad; horizontalAlignment: Image.AlignHCenter; verticalAlignment: Image.AlignVCenter
                                                             opacity: btnRet.enabled ? 1 : 0.35 }
                                        background: Rectangle { radius: 5; color: btnRet.hovered && btnRet.enabled ? tema.azul40 : "transparent" }
                                    }
                                    AbstractButton {   // BTN_ENV
                                        id: btnEnv
                                        implicitWidth: 117; implicitHeight: 32; hoverEnabled: true
                                        enabled: !soloLectura && !ocupado
                                        ToolTip.visible: hovered; ToolTip.text: "Envía todo"
                                        onClicked: entregaMarcadas("ENV_ALL", "Marcando las líneas como envío…")
                                        contentItem: Image { source: P.estatica("EST_LIN_DAT_ENT", "E"); fillMode: Image.Pad; horizontalAlignment: Image.AlignHCenter; verticalAlignment: Image.AlignVCenter
                                                             opacity: btnEnv.enabled ? 1 : 0.35 }
                                        background: Rectangle { radius: 5; color: btnEnv.hovered && btnEnv.enabled ? tema.azul40 : "transparent" }
                                    }
                                    BotonMenu { menu: menuDirEnv; ayuda: "Alta, localizar o editar la dirección de envío"; enabled: p.shipOrd === "" && !ocupado }
                                    Etiqueta { text: "Obra/Dirección envío" }
                                    Lectura { texto: p.dirDsc; Layout.fillWidth: true; Layout.minimumWidth: 80; Layout.preferredWidth: 240 }   // DIR_ENV
                                    Button {   // BTN_PED_SEL: Tipo de envio
                                        id: btnTipFle
                                        text: "Tipo de envío"; implicitWidth: 120; implicitHeight: 30
                                        enabled: !soloLectura && !ocupado
                                        onClicked: accionFicha("TIP_FLE", "Elegí el tipo de envío…")
                                        contentItem: Label { text: btnTipFle.text; color: btnTipFle.enabled ? tema.negro : tema.suave
                                                             horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                        background: Rectangle { radius: 15; color: btnTipFle.hovered ? tema.azul40 : tema.blanco; border.color: tema.borde }
                                    }
                                    Image { source: P.dibujo("REL_VER"); Layout.preferredWidth: 20; Layout.preferredHeight: 20; fillMode: Image.PreserveAspectFit }   // DIB
                                    Label { text: p.horEnt; color: tema.texto; Layout.preferredWidth: 100 }   // TXT_BCO_TIM_ENT
                                }
                                // Rejilla VTA_PRE_LIN_G_DET_ENT: cuerpo 32, pie 25 con suma de volumen y peso, cabecera vertical con check
                                Rectangle {
                                    Layout.fillWidth: true; height: 26; color: tema.blanco
                                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: tema.linea }
                                    Casilla {
                                        x: 0; anchors.verticalCenter: parent.verticalCenter
                                        visible: listaEnt.count > 0
                                        marcada: listaEnt.count > 0 && nMarcadas === listaEnt.count
                                        onAlternada: marcada ? desmarcarTodas() : marcarTodas()
                                    }
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: root.anchoCabVert; spacing: 0
                                        Cabecera { text: "SKU"; Layout.preferredWidth: 60 }
                                        Cabecera { text: "Artículo"; Layout.fillWidth: true; Layout.minimumWidth: 200 }
                                        Cabecera { text: "Cantidad"; Layout.preferredWidth: 100 }
                                        Cabecera { text: "Tipo de entrega"; Layout.preferredWidth: 140; horizontalAlignment: Text.AlignHCenter }
                                        Cabecera { text: "Almacén"; Layout.preferredWidth: 90 }
                                        Cabecera { text: "Fch. prob. ent"; Layout.preferredWidth: 95 }
                                        Cabecera { text: "Volumen"; Layout.preferredWidth: 90 }
                                        Cabecera { text: "Peso"; Layout.preferredWidth: 100 }
                                        Cabecera { text: "Est."; Layout.preferredWidth: 40; horizontalAlignment: Text.AlignHCenter }
                                    }
                                }
                                ListView {
                                    id: listaEnt
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    clip: true
                                    model: (typeof lineas !== "undefined") ? lineas : null
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                    delegate: Rectangle {
                                        id: fe
                                        width: ListView.view.width; height: 32
                                        readonly property bool elegida: estaMarcada(model.lid)
                                        readonly property bool encima: raEnt.containsMouse
                                        color: elegida ? tema.filaElegida : (encima ? tema.filaHover : tema.blanco)
                                        function tinta() { return (elegida || encima) ? tema.negro : tema.texto }
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: root.anchoCabVert; spacing: 0
                                            Celda { Layout.preferredWidth: 60; icono: icoSemDis(model.semDis); texto: "" + (model.ref || ""); color: fe.tinta() }
                                            Celda { Layout.fillWidth: true; Layout.minimumWidth: 200; texto: "" + (model.dscEdt || model.dsc || ""); color: fe.tinta() }
                                            Celda { Layout.preferredWidth: 100; texto: numero(model.canUnd, decCan) + (model.und ? " " + model.und : ""); color: fe.tinta() }
                                            Item {   // tipo de entrega: solo el icono de la tabla estatica EST_LIN_DAT_ENT
                                                Layout.preferredWidth: 140; Layout.fillHeight: true
                                                Image { anchors.centerIn: parent; source: icoEstEnt(model.estEnt); visible: source != ""
                                                        fillMode: Image.Pad }
                                            }
                                            Celda { Layout.preferredWidth: 90; texto: "" + (model.almNom || ""); color: fe.tinta() }
                                            Celda { Layout.preferredWidth: 95; texto: fecha(model.fchEnt); color: fe.tinta() }
                                            Celda { Layout.preferredWidth: 90; texto: numero(model.volTot, 2) + " m3"; color: fe.tinta() }
                                            Celda { Layout.preferredWidth: 100; texto: numero(model.pesTot, 2) + " kg"; color: fe.tinta() }
                                            Item {
                                                Layout.preferredWidth: 40; Layout.fillHeight: true
                                                Image { anchors.centerIn: parent; source: icoEstPed(model.estPed); visible: source != ""
                                                        width: Math.min(implicitWidth, 16); height: Math.min(implicitHeight, 16); fillMode: Image.PreserveAspectFit }
                                            }
                                        }
                                        MouseArea {
                                            id: raEnt
                                            anchors.fill: parent; hoverEnabled: true
                                            onClicked: function(m) { listaEnt.forceActiveFocus(); listaEnt.currentIndex = index; clicFila(index, m.modifiers) }
                                        }
                                        Casilla {
                                            x: 0; anchors.verticalCenter: parent.verticalCenter
                                            marcada: fe.elegida
                                            onAlternada: { listaEnt.forceActiveFocus(); listaEnt.currentIndex = index; alternar(index) }
                                        }
                                    }
                                    Label {
                                        anchors.centerIn: parent
                                        visible: listaEnt.count === 0 && typeof lineas === "undefined"
                                        text: "No llegó el modelo 'lineas'"; color: tema.suave
                                    }
                                }
                                Rectangle {   // pie (alto 25, suma acumulada de volumen y peso con 2 decimales)
                                    Layout.fillWidth: true; height: 25; color: tema.blanco
                                    Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: tema.linea }
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: root.anchoCabVert; spacing: 0
                                        Item { Layout.preferredWidth: 60 }
                                        Item { Layout.fillWidth: true; Layout.minimumWidth: 200 }
                                        Item { Layout.preferredWidth: 100 }
                                        Item { Layout.preferredWidth: 140 }
                                        Item { Layout.preferredWidth: 90 }
                                        Item { Layout.preferredWidth: 95 }
                                        Celda { Layout.preferredWidth: 90; derecha: true; texto: numero(totVolEnt, 2); color: tema.texto }
                                        Celda { Layout.preferredWidth: 100; derecha: true; texto: numero(totPesEnt, 2); color: tema.texto }
                                        Item { Layout.preferredWidth: 40 }
                                    }
                                }
                            }

                            // VTA_PRE_G_PED: rejilla VTA_PRE_LIN_G_PED (Can. a pedir editable) y "Generar pedido"
                            ColumnLayout {
                                spacing: 6
                                RowLayout {
                                    Layout.fillWidth: true
                                    Item { Layout.fillWidth: true }
                                    Button {
                                        id: btnGenPed
                                        text: "Generar pedido"; implicitWidth: 130; implicitHeight: 30
                                        enabled: !soloLectura && !ocupado
                                        ToolTip.visible: hovered; ToolTip.text: "Generar pedido con la selección"
                                        onClicked: accionFicha("GEN_PED", "Generando el pedido…")
                                        contentItem: Label { text: btnGenPed.text; color: btnGenPed.enabled ? tema.negro : tema.suave
                                                             horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                        background: Rectangle { radius: 15; color: btnGenPed.hovered ? tema.azul40 : tema.blanco; border.color: tema.borde }
                                    }
                                }
                                Rectangle {
                                    Layout.fillWidth: true; height: 26; color: tema.blanco
                                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: tema.linea }
                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: root.anchoCabVert; spacing: 0
                                        Cabecera { text: "Can. a pedir"; Layout.preferredWidth: 140 }
                                        Cabecera { text: "Descripción"; Layout.fillWidth: true; Layout.minimumWidth: 200 }
                                        Cabecera { text: "Cantidad"; Layout.preferredWidth: 100 }
                                        Cabecera { text: "Can. Pedida"; Layout.preferredWidth: 100 }
                                        Cabecera { text: mosIva ? "Precio con IVA" : "Precio neto"; Layout.preferredWidth: 120 }
                                        Cabecera { text: mosIva ? "Total con IVA" : "Total neto"; Layout.preferredWidth: 120 }
                                    }
                                }
                                ListView {
                                    id: listaPed
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    clip: true
                                    model: (typeof lineas !== "undefined") ? lineas : null
                                    ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                                    delegate: Rectangle {
                                        id: fp
                                        width: ListView.view.width; height: 32
                                        color: maP.containsMouse ? tema.filaHover : tema.blanco
                                        MouseArea { id: maP; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: root.anchoCabVert; spacing: 0
                                            TextField {   // CAN_PED_NUE: editable, violeta y en negrita como la nativa
                                                id: edCanPed
                                                Layout.preferredWidth: 132; Layout.rightMargin: 8; implicitHeight: 26
                                                text: numero(model.canPedNue, decCan)
                                                enabled: !soloLectura && !ocupado
                                                horizontalAlignment: Text.AlignRight
                                                color: "#6d27cc"; font.bold: true; font.pixelSize: 14
                                                selectByMouse: true
                                                inputMethodHints: Qt.ImhFormattedNumbersOnly
                                                background: Rectangle { radius: 4; color: tema.blanco
                                                                        border.color: edCanPed.activeFocus ? tema.foco : tema.borde }
                                                onEditingFinished: {
                                                    var v = parsearPorc(text.split(".").join(""))
                                                    if (isNaN(v)) { text = numero(model.canPedNue, decCan); return }
                                                    if (Math.abs(v - (Number(model.canPedNue) || 0)) > 0.0000005) cantidadAPedir(Number(model.lid), v)
                                                }
                                            }
                                            Celda { Layout.fillWidth: true; Layout.minimumWidth: 200; texto: "" + (model.dscEdt || model.dsc || ""); color: tema.texto }
                                            Celda { Layout.preferredWidth: 100; texto: numero(model.canUnd, decCan) + (model.und ? " " + model.und : ""); color: tema.texto }
                                            Celda { Layout.preferredWidth: 100; texto: numero(model.canPedUnd, decCan) + (model.und ? " " + model.und : ""); color: tema.texto }
                                            Celda { Layout.preferredWidth: 120; icono: icoRefErr(model.refErr)
                                                    texto: "$ " + numero(mosIva ? model.preIva : model.preNet, decPre); color: tema.texto }
                                            Celda { Layout.preferredWidth: 120; icono: icoSemCom(model.semCom)
                                                    texto: "$ " + numero(mosIva ? model.totIva : model.totNet, 0); color: tema.texto }
                                        }
                                    }
                                }
                            }

                            // VTA_PRE_G_IMP_TOT: acopio por dinero, bases / IVA / recargos, totales, saldo y percepciones
                            ScrollView {
                                id: scrollImp
                                clip: true
                                contentWidth: availableWidth
                                ColumnLayout {
                                    id: tabImp
                                    width: scrollImp.availableWidth
                                    spacing: 12
                                    readonly property bool acoEdit: cncAco === 0 || (Number(p.id) === 0 && p.tipOrdCod === "3")

                                    Tarjeta {   // TOT_ACO_POR_DIN, BTN_FAC_PRE, SAL, BTN_CAL_SAL
                                        Layout.fillWidth: true
                                        titulo: "Acopio por dinero"
                                        RowLayout {
                                            Layout.fillWidth: true; spacing: 12
                                            Etiqueta { text: "Total" }
                                            Campo {
                                                id: edAco
                                                Layout.preferredWidth: 150; implicitHeight: 30
                                                horizontalAlignment: Text.AlignRight
                                                enabled: !soloLectura && !ocupado && tabImp.acoEdit
                                                Binding on text { when: !edAco.activeFocus; value: numero(p.totAco, decCan) }
                                                onEditingFinished: {
                                                    var v = parsearPorc(text.split(".").join(""))
                                                    if (isNaN(v)) { text = numero(p.totAco, decCan); return }
                                                    if (Math.abs(v - p.totAco) > 0.0000005) montoAcopio(v)
                                                }
                                            }
                                            Button {
                                                id: btnFacAco
                                                text: "Generar factura"; implicitWidth: 130; implicitHeight: 30
                                                enabled: !soloLectura && !ocupado
                                                onClicked: accionFicha("FAC_ACO", "Generando la factura…")
                                                contentItem: Label { text: btnFacAco.text; color: btnFacAco.enabled ? tema.negro : tema.suave
                                                                     horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                                background: Rectangle { radius: 15; color: btnFacAco.hovered ? tema.azul40 : tema.blanco; border.color: tema.borde }
                                            }
                                            Item { Layout.fillWidth: true }
                                            Etiqueta { text: "Saldo" }
                                            Lectura { texto: numero(saldoAco, decCan); alinear: Text.AlignRight; Layout.preferredWidth: 150; implicitHeight: 30 }
                                            Button {
                                                id: btnCalSal
                                                text: "Calcular saldo"; implicitWidth: 130; implicitHeight: 30
                                                enabled: !ocupado
                                                onClicked: accionFicha("CAL_SAL", "Calculando el saldo de acopio…")
                                                contentItem: Label { text: btnCalSal.text; color: btnCalSal.enabled ? tema.negro : tema.suave
                                                                     horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
                                                background: Rectangle { radius: 15; color: btnCalSal.hovered ? tema.azul40 : tema.blanco; border.color: tema.borde }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 12
                                        Tarjeta {   // CAJ_GRP_MNT: bases, % e IVA por tipo
                                            Layout.fillWidth: true; Layout.preferredWidth: 620; Layout.alignment: Qt.AlignTop
                                            titulo: "Bases, IVA y recargos"
                                            GridLayout {
                                                Layout.fillWidth: true
                                                columns: 4; columnSpacing: 12; rowSpacing: 6
                                                Cabecera { text: "Concepto"; Layout.fillWidth: true; Layout.minimumWidth: 110 }
                                                Cabecera { text: "Base"; Layout.fillWidth: true; Layout.minimumWidth: 100; horizontalAlignment: Text.AlignRight }
                                                Cabecera { text: "%"; Layout.preferredWidth: 80; Layout.minimumWidth: 70; horizontalAlignment: Text.AlignHCenter }
                                                Cabecera { text: "IVA"; Layout.fillWidth: true; Layout.minimumWidth: 90; horizontalAlignment: Text.AlignRight }
                                                Rectangle { Layout.columnSpan: 4; Layout.fillWidth: true; height: 1; color: tema.linea }
                                                // General
                                                Etiqueta { text: "General"; Layout.fillWidth: true }
                                                Lectura { texto: numero(p.bGen, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                Lectura { texto: numero(p.pGen, 2); alinear: Text.AlignHCenter; Layout.preferredWidth: 80; implicitHeight: 30 }
                                                Lectura { texto: numero(p.iGen, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                // Gravado 10,5 %
                                                Etiqueta { text: "Gravado 10,5%"; Layout.fillWidth: true }
                                                Lectura { texto: numero(p.bRed, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                Lectura { texto: numero(p.pRed, 2); alinear: Text.AlignHCenter; Layout.preferredWidth: 80; implicitHeight: 30 }
                                                Lectura { texto: numero(p.iRed, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                // Gravado 0 %
                                                Etiqueta { text: "Gravado 0%"; Layout.fillWidth: true }
                                                Lectura { texto: numero(p.bSup, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                Lectura { texto: numero(p.pSup, 2); alinear: Text.AlignHCenter; Layout.preferredWidth: 80; implicitHeight: 30 }
                                                Lectura { texto: numero(p.iSup, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                // Especial: el % se edita; doble clic abre el calculo de VTA_PRE_TEST
                                                Etiqueta { text: "Especial"; Layout.fillWidth: true
                                                           MouseArea { anchors.fill: parent; enabled: !ocupado; onDoubleClicked: accionFicha("IVA_TEST", "Abriendo el cálculo de IVA especial…") } }
                                                Lectura { texto: numero(p.bEsp, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                Campo {   // POR_IVA_ESP editable
                                                    id: edIvaEsp
                                                    Layout.preferredWidth: 80; implicitHeight: 30
                                                    horizontalAlignment: Text.AlignHCenter
                                                    enabled: !soloLectura && !ocupado
                                                    Binding on text { when: !edIvaEsp.activeFocus; value: numero(p.pEsp, 2) }
                                                    onEditingFinished: {
                                                        var v = parsearPorc(text.split(".").join(""))
                                                        if (isNaN(v)) { text = numero(p.pEsp, 2); return }
                                                        if (Math.abs(v - p.pEsp) > 0.0000005) porcIvaEspecial(v)
                                                    }
                                                }
                                                Lectura { texto: numero(p.iEsp, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                // Exento
                                                Etiqueta { text: "Exento"; Layout.fillWidth: true }
                                                Lectura { texto: numero(p.bExe, decRed); alinear: Text.AlignRight; Layout.fillWidth: true; implicitHeight: 30 }
                                                Item { Layout.preferredWidth: 80 }
                                                Item { Layout.fillWidth: true }
                                            }
                                            Chequeo {   // BTN_CHK
                                                text: "Aplicar IVA especial del 100 %"
                                                estado: p.pEsp === 100
                                                enabled: !soloLectura && !ocupado
                                                onClicked: marcarIvaEspecial()
                                            }
                                        }
                                        Tarjeta {   // CAJ_GRP_TOT
                                            Layout.fillWidth: true; Layout.preferredWidth: 400; Layout.alignment: Qt.AlignTop
                                            titulo: "Totales"
                                            Repeater {
                                                model: [{ t: "Total bases", v: p.totBas, d: decRed, pc: -1 },
                                                        { t: "Total descuento", v: p.totDto, d: decRed, pc: p.pctDto },
                                                        { t: "Total recargo", v: p.totRgoC, d: decRed, pc: p.porRgo },
                                                        { t: "Subtotal", v: p.basDto, d: decRed, pc: -1 },
                                                        { t: "Total IVA", v: p.iva, d: decRed, pc: -1 }]
                                                delegate: RowLayout {
                                                    Layout.fillWidth: true; spacing: 10
                                                    Etiqueta { text: modelData.t + (modelData.pc >= 0 ? "  (" + numero(modelData.pc, 2) + " %)" : ""); Layout.fillWidth: true }
                                                    Lectura { texto: numero(modelData.v, modelData.d); alinear: Text.AlignRight; Layout.preferredWidth: 160; implicitHeight: 30 }
                                                }
                                            }
                                            Rectangle { Layout.fillWidth: true; height: 1; color: tema.linea }
                                            RowLayout {
                                                Layout.fillWidth: true; spacing: 10
                                                Label { text: "Total presupuesto"; font.bold: true; font.pixelSize: 15; color: tema.negro; Layout.fillWidth: true }
                                                Lectura { texto: numero(p.tot, 2); fuerte: true; alinear: Text.AlignRight; Layout.preferredWidth: 160; implicitHeight: 36 }
                                            }
                                        }
                                    }

                                    Tarjeta {   // NO_CAL_REC + percepciones
                                        Layout.fillWidth: true
                                        titulo: "Percepciones"
                                        Chequeo {
                                            text: "No calcular percepciones"
                                            estado: p.noCalPer !== 0
                                            enabled: !soloLectura && !ocupado
                                            onClicked: noCalcularPercepciones()
                                        }
                                        RejillaSimple {
                                            Layout.fillWidth: true; Layout.preferredHeight: 130
                                            visible: Number(p.per) > 0
                                            modelo: (typeof percep !== "undefined") ? percep : null
                                            vacio: ""
                                            columnas: [{ t: "Provincia", rol: "prov", w: 240, fill: true },
                                                       { t: "Base", rol: "bas", w: 120, fmt: "num", der: true },
                                                       { t: "Porcentaje", rol: "por", w: 120, fmt: "num", der: true },
                                                       { t: "¿Exento?", rol: "exe", w: 90, fmt: "sino", cen: true },
                                                       { t: "Monto percibido", rol: "mnt", w: 120, fmt: "num", der: true }]
                                        }
                                    }
                                }
                            }

                            // Observaciones (CAJ_OBS / CAJ_CND)
                            RowLayout {
                                spacing: 12
                                AreaNota { id: edCnd; etiqueta: "Notas al pie del presupuesto"; cambiado: chgCnd; Layout.fillWidth: true; Layout.fillHeight: true
                                           enabled: p.estCod === "P" || p.estCod === "D" }
                                AreaNota { id: edObs; etiqueta: "Observaciones internas"; cambiado: chgObs; Layout.fillWidth: true; Layout.fillHeight: true
                                           enabled: p.estCod === "P" || p.estCod === "D" }
                            }

                            // VTA_PRE_G_TRZ: botones Pedidos / Remitos / Facturas (TRZ_VIS) y la lista de cada uno
                            RowLayout {
                                spacing: 20
                                ColumnLayout {
                                    Layout.alignment: Qt.AlignTop; Layout.topMargin: 30; spacing: 10
                                    Repeater {
                                        model: [{ t: "Pedidos", v: 1 }, { t: "Remitos", v: 2 }, { t: "Facturas", v: 3 }]
                                        delegate: Button {
                                            id: bt
                                            text: modelData.t; implicitWidth: 130; implicitHeight: 30
                                            onClicked: trzVis = modelData.v
                                            contentItem: Label { text: bt.text; color: tema.negro; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                                                                 font.bold: trzVis === modelData.v }
                                            background: Rectangle { radius: 15; border.color: trzVis === modelData.v ? tema.foco : tema.borde
                                                                    border.width: trzVis === modelData.v ? 2 : 1
                                                                    color: bt.hovered ? tema.azul40 : tema.blanco }
                                        }
                                    }
                                }
                                StackLayout {
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    currentIndex: trzVis - 1
                                    RejillaSimple {   // VTA_PED_G_TRZ
                                        modelo: (typeof trzPed !== "undefined") ? trzPed : null
                                        vacio: "Sin pedidos generados."
                                        columnas: [{ t: "Fecha", rol: "fch", w: 120, fmt: "fecha" }, { t: "Nº Pedido", rol: "num", w: 140, fill: true },
                                                   { t: "Total", rol: "tot", w: 85, fmt: "dinero0" }, { t: "Estado", rol: "est", w: 110 }]
                                        onAbrir: function(id) { abrirDoc("PED", id) }
                                    }
                                    RejillaSimple {   // VTA_ALB_G_TRZ
                                        modelo: (typeof trzAlb !== "undefined") ? trzAlb : null
                                        vacio: "Sin remitos."
                                        columnas: [{ t: "", rol: "estRut", w: 30 }, { t: "Fecha", rol: "fch", w: 120, fmt: "fecha" },
                                                   { t: "Nº Remito", rol: "num", w: 140, fill: true }, { t: "F. Vto.", rol: "vto", w: 90, fmt: "fecha" },
                                                   { t: "Impreso", rol: "prt", w: 90 }, { t: "Total", rol: "tot", w: 85, fmt: "dinero0" }]
                                        onAbrir: function(id) { abrirDoc("ALB", id) }
                                    }
                                    RejillaSimple {   // VTA_FAC_G_TRZ
                                        modelo: (typeof trzFac !== "undefined") ? trzFac : null
                                        vacio: "Sin facturas."
                                        columnas: [{ t: "Fecha", rol: "fch", w: 120, fmt: "fecha" }, { t: "Nº Factura", rol: "num", w: 140, fill: true },
                                                   { t: "Total", rol: "tot", w: 85, fmt: "dinero0" }]
                                        onAbrir: function(id) { abrirDoc("FAC", id) }
                                    }
                                }
                            }

                            // VTA_PRE_G_DOC: alta (F6) y baja (F8) de documentos, rejilla DOC_W
                            ColumnLayout {
                                spacing: 6
                                RowLayout {
                                    spacing: 0
                                    BotonImagen { icono: "ALT"; reserva: "+"; ayuda: "Agregar documento"; Layout.leftMargin: 4
                                                  enabled: !ocupado && Number(p.id) > 0; onClicked: pedirAccionUI("DOC_ALTA", "Completá el documento…") }
                                    BotonImagen { icono: "BAJ"; reserva: "🗑"; ayuda: "Eliminar documento"; Layout.leftMargin: 18
                                                  enabled: !ocupado && docSel > 0; onClicked: bajaDoc() }
                                    Item { Layout.fillWidth: true }
                                }
                                RejillaSimple {
                                    id: rejDocs
                                    Layout.fillWidth: true; Layout.fillHeight: true
                                    altoFila: 48
                                    modelo: (typeof docs !== "undefined") ? docs : null
                                    vacio: "Sin documentos."
                                    onElegidoChanged: docSel = elegido
                                    columnas: root.width < 1260   // angosto (area de contenido vClient 980): anchos menores para no cortar la derecha
                                        ? [{ t: "Documento de", rol: "tab", w: 150, fill: true }, { t: "Nombre del documento", rol: "nom", w: 160, fill: true },
                                           { t: "Tipo documento", rol: "tip", w: 140 }, { t: "Nombre del fichero", rol: "fic", w: 160, fill: true },
                                           { t: "Fecha", rol: "fch", w: 100, fmt: "fecha" }, { t: "Tamaño", rol: "tam", w: 90 }]
                                        : [{ t: "Documento de", rol: "tab", w: 240, fill: true }, { t: "Nombre del documento", rol: "nom", w: 240, fill: true },
                                           { t: "Tipo documento", rol: "tip", w: 200 }, { t: "Nombre del fichero", rol: "fic", w: 240, fill: true },
                                           { t: "Fecha", rol: "fch", w: 140, fmt: "fecha" }, { t: "Tamaño", rol: "tam", w: 120 }]
                                    onAbrir: function(id) { abrirDoc("DOC", id) }
                                }
                            }
                        }
                    }
                }

                // Pie: Pedido importado a la izquierda; totales y ojo (BTN_IMP_OJO) a la derecha
                RowLayout {
                    Layout.fillWidth: true; spacing: 9
                    Layout.topMargin: 0; Layout.bottomMargin: 8
                    CheckBox {
                        id: chkPed
                        text: "Pedido importado"; checked: p.pedImp !== 0; enabled: false
                        Layout.alignment: Qt.AlignVCenter; Layout.leftMargin: 10
                        // CHK_ON/OFF.png: 40x40 con el cuadro de 18 px centrado; a tamano natural como el QSS (ola 3b)
                        indicator: Icono { nombre: chkPed.checked ? "CHK_ON" : "CHK_OFF"; reserva: chkPed.checked ? "☑" : "☐"; lado: 40
                                           x: chkPed.leftPadding - 11; anchors.verticalCenter: parent.verticalCenter }
                        contentItem: Label { text: chkPed.text; leftPadding: 30; color: tema.textoRO; verticalAlignment: Text.AlignVCenter }
                    }
                    Label {
                        visible: superaMax
                        Layout.fillWidth: true; Layout.minimumWidth: 0; elide: Text.ElideRight
                        text: "Máximo del vendedor: " + porcTxt(maxDtoCmr) + "%"
                        color: tema.alerta; font.pixelSize: 12
                    }
                    Item { Layout.fillWidth: true }
                    Total { visible: Number(p.fle) !== 0; etiqueta: "Flete"; valor: numero(p.fle, 2) }
                    ColumnLayout {
                        spacing: 4; Layout.preferredWidth: 155; Layout.minimumWidth: 90; Layout.fillWidth: false
                        Label { text: "% Bonif."; color: tema.texto; Layout.alignment: Qt.AlignRight; Layout.rightMargin: 4 }
                        Campo {
                            id: edDto; Layout.fillWidth: true
                            horizontalAlignment: Text.AlignRight
                            inputMethodHints: Qt.ImhFormattedNumbersOnly
                            valido: dtoOk; cambiado: chgDto
                        }
                    }
                    Total { etiqueta: p.porDto !== 0 ? "Subtotal con dto." : "Subtotal"; valor: numero(p.basSub, 2) }
                    Total { etiqueta: "I.V.A"; valor: numero(p.iva, 2) }
                    Total { visible: Number(p.per) !== 0; etiqueta: "Percepciones"; valor: numero(p.per, 2) }
                    Total { etiqueta: "Total presupuesto"; valor: numero(p.tot, 2) }
                    AbstractButton {   // BTN_IMP_OJO: detalle completo del total
                        id: ojo
                        implicitWidth: 52; implicitHeight: 52
                        Layout.leftMargin: 30; Layout.alignment: Qt.AlignBottom
                        hoverEnabled: true
                        ToolTip.visible: hovered
                        ToolTip.text: "Detalle completo del total"
                        enabled: !ocupado
                        onClicked: accionFicha("OJO", "Abriendo el informe…")
                        contentItem: Icono { nombre: ojo.hovered ? "VER_IMP_HOV" : "VER_IMP"; reserva: "👁"; lado: 52 }
                        background: Item {}
                    }
                }
            }

            // Barra de botones (fondo gris-30): Eliminar | ... | Opciones Analizar Confirmar Grabar Salir
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 54
                color: tema.barra
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 11; anchors.rightMargin: 14; spacing: 8
                    BotonNativo { compacto: root.width < 1260; text: "Eliminar"; icono: "SUP"; iconoHover: "SUP_BCO"; reserva: "🗑"
                                  hoverFondo: tema.naranja80; hoverTexto: tema.blanco; hoverBorde: tema.naranja80; hoverBordeAncho: 2
                                  visible: Number(p.id) > 0   // registerExist()
                                  enabled: !ocupado; onClicked: pedirAccionUI("ELIMINAR", "Confirmá la eliminación del presupuesto…") }
                    BusyIndicator { running: ocupado; visible: ocupado; implicitWidth: 26; implicitHeight: 26; Layout.leftMargin: 12 }
                    Label {
                        Layout.fillWidth: true; Layout.leftMargin: 12
                        elide: Text.ElideRight
                        color: tema.texto
                        font.pixelSize: 12
                        text: estadoMsg !== "" ? estadoMsg
                              : soloLectura ? "Presupuesto confirmado: no se puede modificar."
                              : nMarcadas > 1 ? nMarcadas + " líneas marcadas" + (hayCambios ? " · Cambios sin guardar" : "")
                              : hayCambios ? "Cambios sin guardar" : ""
                    }
                    BotonNativo { compacto: root.width < 1260; text: "Actualizar"; icono: "ACT_PRE"; iconoHover: "ACT_PRE_HOV"; reserva: "⟳"; aviso: "Actualizar precios, costos y estados de las líneas"
                                  visible: actPreVis   // BTN_ACT_PRE
                                  hoverFondo: tema.azul40; hoverBorde: tema.azul40
                                  enabled: !ocupado; onClicked: accionFicha("ACT_PRE", "Actualizando precios…") }
                    BotonNativo { compacto: root.width < 1260; text: "Autorizar"; icono: "AUT_PRE"; iconoHover: "AUT_PRE_HOV"; reserva: "✔"
                                  visible: p.autCod === "P"   // BTN_AUT_PRE: #EST_AUT_VTA_PRE="P"
                                  hoverFondo: tema.verdeBoton; hoverBorde: tema.verdeBoton; hoverBordeAncho: 2
                                  enabled: !ocupado; onClicked: accionFicha("AUTORIZAR", "Autorizando…") }
                    BotonNativo { compacto: root.width < 1260; id: btnOpc; text: "Opciones"; flechaDerecha: true; hoverTexto: tema.naranja; hoverBorde: tema.naranja; hoverBordeAncho: 2
                                  enabled: !ocupado; onClicked: menuOpciones.popup(btnOpc, 0, -menuOpciones.implicitHeight) }
                    BotonNativo { compacto: root.width < 1260; text: "Analizar"; icono: "ANA_PRE"; iconoHover: "ANA_PRE_NGO"; reserva: "🔍"
                                  hoverFondo: tema.amarillo; hoverBorde: tema.amarillo; hoverBordeAncho: 2
                                  enabled: !ocupado; onClicked: accionFicha("ANALIZAR", "Analizando el presupuesto…") }
                    BotonNativo { compacto: root.width < 1260; text: "Confirmar"; icono: "CNF"; iconoHover: "CNF_NGO"; reserva: "✓"
                                  hoverFondo: tema.verdeBoton; hoverBorde: tema.verdeBoton; hoverBordeAncho: 2
                                  enabled: !ocupado; onClicked: accionFicha("CONFIRMAR", "Confirmando el presupuesto…") }
                    BotonNativo { compacto: root.width < 1260; text: "Grabar"; icono: "GRD"; iconoHover: "GRD_NGO"; reserva: "💾"
                                  hoverFondo: tema.azul40; hoverBorde: tema.azul40
                                  enabled: !soloLectura && !ocupado && todoOk; onClicked: enviar("GRABAR") }
                    BotonNativo { compacto: root.width < 1260; text: "Salir"; icono: "SAL"; iconoHover: "SAL_BCO"; reserva: "⇥"
                                  hoverFondo: tema.naranja80; hoverTexto: tema.blanco; hoverBorde: tema.naranja80; hoverBordeAncho: 2
                                  enabled: !ocupado; onClicked: enviar("CANCELAR") }
                }
            }
        }
    }
}
