import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "componentes"
import "logica.js" as L

// =====================================================================
// Venta Rápida - Formulario QML de Velneo (port de venta-rapida.html).
// Este es el archivo que apunta la propiedad "Fichero script qml".
//
// Versión nativa: no baja nada a la caché. Los datos fijos (JSON_CFG, JSON_FPG,
// JSON_VTA_TAR, JSON_UND_MED) los deja el contenedor Velneo y se leen cuando
// avisa LISTO = "1". Artículos, clientes, precios y la venta se piden en vivo
// con Puente.pedir (variables ACCION / PET / RES_* + timer del contenedor).
// Ver LEEME.md y NATIVO-contrato-qml-contenedor.md.
// =====================================================================
Rectangle {
    id: raiz
    implicitWidth: 1280
    implicitHeight: 800
    color: tema.page

    Tema { id: tema }
    Puente { id: puente }

    // ---------------- estado de la venta (state del HTML) ----------------
    property var datos: L.datosVacios()          // DATA
    property string paso: "cliente"              // cliente | articulos | carrito | confirmacion
    property string cliMode: "cf"                // cf | factA | regis
    property var clienteSeleccionado: null
    property string nombreLibre: ""
    property string faCuit: ""
    property string faRazon: ""
    property var faCoincidencias: []
    property bool faEncontrado: false
    property bool guardarCliente: false
    property string busquedaCliente: ""
    property int hiResultadoCliente: 0
    property string busquedaArticulo: ""
    property string cantidadBuscador: "1"
    property int hiResultados: 0
    property var items: []                       // { codigo, ref, descripcion, unidadMedida, precioUnitario, alicuotaIva, coeficiente, stock, cantidad, ... }
    property var formaPagoSeleccionada: null
    property var listaPrecioSeleccionada: null   // id de la lista
    property real descuentoManual: 0             // % de descuento adicional (0-100)
    property string descuentoManualTexto: ""
    property bool ventaTest: false
    property string avisoTest: ""
    property var salidaJson: null
    // ---- estado de la conexión con el contenedor ----
    property bool cargando: true                 // hasta que el contenedor avisa LISTO
    property string ocupadoTexto: ""             // si no está vacío, overlay que bloquea la pantalla
    property bool procesandoVenta: false
    property string avisoConexion: ""            // ej. "Sygemat no respondió"
    property bool buscandoArticulos: false
    property int pedidosArticulos: 0
    property bool ventaOk: true
    property string mensajeVenta: ""             // RES_MSG de la venta
    readonly property bool consultando: puente.ocupado && ocupadoTexto === ""   // búsqueda en curso (para el encabezado)
    property int rev: 0                          // se suma cuando se muta algo "por dentro" (precios de la lista)

    // ---------------- derivados ----------------
    readonly property bool bloqueada: !cargando && (!datos.configuracionLeida || datos.configFaltante.length > 0)
    readonly property var ctx: ({ ventaTest: ventaTest, descuentoManual: descuentoManual, formaPago: formaPagoSeleccionada, porcentajeTest: datos.porcentajeTest, ivaTestMantieneArticulo: datos.ivaTestMantieneArticulo })
    readonly property var calc: L.itemsCalculados(items, ctx)
    readonly property var iva: L.ivaPorAlicuota(calc)
    readonly property var tot: L.totales(calc)
    readonly property real montoDto: L.montoDescuentoManual(calc)
    readonly property real cantTotal: L.cantItems(items)
    readonly property var venta: ({ cliMode: cliMode, clienteSeleccionado: clienteSeleccionado, nombreLibre: nombreLibre, faCuit: faCuit, faRazon: faRazon, guardarCliente: guardarCliente, ventaTest: ventaTest, formaPago: formaPagoSeleccionada, listaPrecio: listaPrecioSeleccionada, descuentoManual: descuentoManual, items: items })
    readonly property bool puedeContinuarCliente: L.puedeContinuarCliente(venta)
    readonly property bool formaPagoNoAdmiteTest: L.formaPagoNoAdmiteTest(ventaTest, formaPagoSeleccionada)
    readonly property bool puedeFinalizar: L.puedeFinalizarVenta(items, formaPagoSeleccionada, ventaTest)
    // Lo que respondió el contenedor (ya viene cortado a 50 / 25). slice() para
    // que la lista se refresque también cuando solo cambiaron los precios.
    readonly property var resultadosArticulos: { rev; return datos.articulos.slice() }
    readonly property var resultadosClientes: busquedaCliente.trim() === "" ? [] : datos.clientes

    // ---------------- carga de datos fijos ----------------
    // Lee las variables que deja el contenedor. Clientes, artículos y tarifas
    // arrancan vacíos: se piden en vivo.
    function leerDatosFijos() {
        return L.construirDatos({
            clientes: null,
            articulos: null,
            tarifas: null,
            listas: L.parsearJSON(puente.leerVar("JSON_VTA_TAR")),
            formasPago: L.parsearJSON(puente.leerVar("JSON_FPG")),
            config: L.parsearJSON(puente.leerVar("JSON_CFG")),
            unidades: L.parsearJSON(puente.leerVar("JSON_UND_MED"))
        })
    }

    // Espera LISTO = "1" (cada 200 ms, tope 15 s) y después llama a alTener().
    // Si vence igual se lee lo que haya: sin configuración queda la pantalla de bloqueo.
    property var alTenerListo: null
    readonly property int esperaListoMs: 200
    readonly property int esperaListoMaxMs: 15000
    property double inicioListo: 0
    function esperarListo(alTener) {
        alTenerListo = alTener
        inicioListo = Date.now()
        if (puente.leerVar("LISTO") === "1") { terminoEsperaListo(); return }
        esperaListo.restart()
    }
    function terminoEsperaListo() {
        esperaListo.stop()
        var f = alTenerListo
        alTenerListo = null
        if (f) f()
    }
    Timer {
        id: esperaListo
        repeat: true
        interval: raiz.esperaListoMs
        onTriggered: {
            if (puente.leerVar("LISTO") === "1") { raiz.terminoEsperaListo(); return }
            if (Date.now() - raiz.inicioListo >= raiz.esperaListoMaxMs) {
                console.log("El contenedor no avisó LISTO en " + (raiz.esperaListoMaxMs / 1000) + " s; se leen los datos igual")
                raiz.terminoEsperaListo()
            }
        }
    }

    Component.onCompleted: esperarListo(function () {
        datos = leerDatosFijos()
        reiniciarListaPrecio()
        formaPagoSeleccionada = datos.formaPagoPorDefecto
        ventaTest = datos.ventaTestPorDefecto
        cargando = false
    })

    // Después de Configurar: se releen los datos fijos sin perder cliente ni
    // carrito, y se vuelven a pedir artículos y precios con la config nueva.
    function recargarDatosFijos() {
        var viejos = datos
        var nuevos = leerDatosFijos()
        nuevos.clientes = viejos.clientes
        nuevos.articulos = viejos.articulos
        L.conservarPrecios(nuevos, viejos)    // el carrito sigue teniendo precio en todas las listas
        datos = nuevos
        // Se mantiene la lista elegida si sigue existiendo; si no, vuelve a la por defecto.
        var listaActual = nuevos.listasPrecio.filter(function (l) { return l.id === listaPrecioSeleccionada })[0]
        listaPrecioSeleccionada = listaActual ? listaActual.id : nuevos.listaPrecioDefault
        L.aplicarPreciosDeLista(datos, listaPrecioSeleccionada)
        var fpActual = formaPagoSeleccionada
        formaPagoSeleccionada = fpActual
            ? (nuevos.formasPago.filter(function (fp) { return L.mismoId(fp.id, fpActual.id) })[0] || nuevos.formaPagoPorDefecto)
            : nuevos.formaPagoPorDefecto
        rev++
        pedirArticulos()
        actualizarPreciosCarrito()
    }

    // ---------------- pedidos a Velneo (Puente.pedir) ----------------
    // Devuelve true si la respuesta se puede usar; si no, deja el aviso que corresponda.
    function respuestaUtil(res) {
        if (res.ok) { avisoConexion = ""; return true }
        if (res.timeout) avisoConexion = "⚠ Sygemat no respondió a tiempo"
        else if (res.error) avisoConexion = "⚠ No se pudo consultar a Sygemat"
        return false
    }

    // Debounce de lo que se escribe en los buscadores: un pedido por pausa.
    Timer { id: debounceArticulos; interval: 250; onTriggered: raiz.pedirArticulos() }
    Timer { id: debounceClientes; interval: 250; onTriggered: raiz.pedirClientes() }
    onBusquedaArticuloChanged: { if (!cargando && paso === "articulos") debounceArticulos.restart() }

    // BUSCAR_ART: la respuesta reemplaza los artículos del buscador y suma sus
    // precios (todas las listas) al mapa acumulado.
    function pedirArticulos() {
        var txt = busquedaArticulo.trim()
        pedidosArticulos++
        buscandoArticulos = true
        puente.pedir("BUSCAR_ART", { texto: txt }, function (res) {
            pedidosArticulos--
            buscandoArticulos = pedidosArticulos > 0
            if (!respuestaUtil(res)) return
            if (busquedaArticulo.trim() !== txt) return     // ya escribió otra cosa: llega otra respuesta
            var r = L.conRespuestaArticulos(datos, res.art, res.tar, listaPrecioSeleccionada, true)
            datos = r.datos
            hiResultados = 0
            rev++
        })
    }

    // BUSCAR_CLT: con texto vacío no se pide nada (la lista queda vacía).
    function pedirClientes() {
        var txt = busquedaCliente.trim().toLowerCase()
        if (txt === "") return
        // Arreglo de objetos {p: palabra}: Velneo no lee bien strings sueltos de un arreglo JSON.
        var palabras = txt.split(" ").filter(function (w) { return w !== "" }).map(function (w) { return { p: w } })
        puente.pedir("BUSCAR_CLT", { texto: txt, palabras: palabras }, function (res) {
            if (!respuestaUtil(res)) return
            if (busquedaCliente.trim().toLowerCase() !== txt) return
            datos = Object.assign({}, datos, { clientes: res.clt.map(L.mapClienteVelneo) })
            hiResultadoCliente = 0
        })
    }

    // BUSCAR_CUIT: cuando el CUIT de Factura A llega a 11 dígitos.
    function pedirCuit(digitos) {
        puente.pedir("BUSCAR_CUIT", { cuit: digitos, cuitFormateado: L.formatCuit(digitos) }, function (res) {
            if (!respuestaUtil(res)) return
            if (faCuit.replace(/\D/g, "") !== digitos) return   // lo cambió mientras tanto
            // Coincidencia exacta de CUIT sobre lo que respondió el contenedor.
            var encontrados = L.clientesPorCuit({ clientes: res.clt.map(L.mapClienteVelneo) }, digitos)
            if (encontrados.length === 1) {
                faRazon = encontrados[0].nombre
                faEncontrado = true
            } else if (encontrados.length > 1) {
                faCoincidencias = encontrados
            }
        })
    }

    // PRECIOS: al entrar al Carrito se relee precio y stock de lo que hay en él.
    // No toca la lista del buscador; solo suma precios y actualiza las líneas
    // (marca "Precio actualizado (antes $ X)").
    function actualizarPreciosCarrito() {
        if (!items.length) return
        // Arreglo de objetos {id: "123"} (id como string), por el mismo motivo que las palabras.
        var codigos = items.map(function (it) { return { id: String(it.codigo) } })
        puente.pedir("PRECIOS", { articulos: codigos }, function (res) {
            if (!respuestaUtil(res)) return
            var r = L.conRespuestaArticulos(datos, res.art, res.tar, listaPrecioSeleccionada, false)
            datos = r.datos
            items = L.refrescarItems(items, { articulos: r.articulos })
            rev++
        })
    }

    // Botón "Configurar": el contenedor abre el diálogo y recarga los datos
    // fijos; al terminar avisa LISTO. Sin límite de espera (hay un diálogo abierto).
    function pedirConfigurar() {
        if (ocupadoTexto !== "") return
        ocupadoTexto = "Esperando la configuración…"
        puente.escribirVar("LISTO", "")     // así se espera el "1" nuevo y no el viejo
        puente.pedir("CONFIGURAR", {}, function (res) {
            if (res.sinVelneo) { ocupadoTexto = ""; return }
            esperarListo(function () {
                recargarDatosFijos()
                ocupadoTexto = ""
            })
        }, true)
    }

    // ---------------- navegación ----------------
    function enfocarBuscador() {
        if (pantalla.item && pantalla.item.enfocarBuscador) pantalla.item.enfocarBuscador()
    }
    function irAArticulos() {
        paso = "articulos"
        // Con el buscador vacío se pide la lista por defecto (con búsqueda ya hay resultados).
        if (busquedaArticulo.trim() === "") pedirArticulos()
        Qt.callLater(enfocarBuscador)
    }
    function irACarrito() {
        paso = "carrito"
        actualizarPreciosCarrito()
    }
    function irAPaso(p) {
        if (p === "articulos") irAArticulos()
        else if (p === "carrito") irACarrito()
        else paso = p
    }

    // ---------------- paso Cliente ----------------
    function setModo(id) { cliMode = id }
    function setNombreLibre(v) { nombreLibre = v }
    function toggleTest() {
        var fp = formaPagoSeleccionada
        if (!ventaTest && fp && !fp.admiteTest) {
            avisoTest = "No se puede marcar TEST porque la forma de pago “" + fp.nombre + "” no lo acepta."
        } else {
            ventaTest = !ventaTest
            avisoTest = ""
        }
    }
    function setVentaTest(valor) { if (!!valor !== ventaTest) toggleTest() }
    // Se dispara al completarse los 11 dígitos del CUIT: busca en el padrón (BUSCAR_CUIT).
    function setFaCuit(v) {
        faCuit = L.formatCuit(v)
        faCoincidencias = []
        faEncontrado = false
        var digitos = faCuit.replace(/\D/g, "")
        if (digitos.length === 11) pedirCuit(digitos)
    }
    function setFaRazon(v) { faRazon = v; faEncontrado = false }
    function elegirClientePorCuit(c) {
        faRazon = c.nombre
        faCoincidencias = []
        faEncontrado = true
    }
    function setBusquedaCliente(txt) {
        busquedaCliente = txt
        clienteSeleccionado = null
        hiResultadoCliente = 0
        debounceClientes.restart()
    }
    function limpiarBusquedaCliente() { busquedaCliente = ""; clienteSeleccionado = null }
    function seleccionarCliente(c) { clienteSeleccionado = c; busquedaCliente = c.nombre }
    // Para pruebas/guiones: elige por su ID un cliente ya traído por la búsqueda.
    function seleccionarClientePorId(id) {
        var c = datos.clientes.filter(function (x) { return x.id === String(id) })[0]
        if (c) seleccionarCliente(c)
    }
    function moverResaltadoCliente(d) {
        hiResultadoCliente = d > 0 ? Math.min(resultadosClientes.length - 1, hiResultadoCliente + 1) : Math.max(0, hiResultadoCliente - 1)
    }
    function enterEnBusquedaCliente() {
        if (resultadosClientes.length > 0 && !clienteSeleccionado) {
            var c = resultadosClientes[hiResultadoCliente]
            if (c) seleccionarCliente(c)
        } else if (puedeContinuarCliente) {
            irAArticulos()
        }
    }

    // ---------------- paso Artículos ----------------
    function setBusquedaArticulo(txt) { busquedaArticulo = txt; hiResultados = 0 }
    function moverResaltado(d) {
        hiResultados = d > 0 ? Math.min(resultadosArticulos.length - 1, hiResultados + 1) : Math.max(0, hiResultados - 1)
    }
    // commitAdd del HTML.
    function agregarArticulo(a) {
        items = L.agregarArticulo(items, a, cantidadBuscador)
        busquedaArticulo = ""
        cantidadBuscador = "1"
        hiResultados = 0
        Qt.callLater(enfocarBuscador)
    }
    // Para pruebas/guiones: agrega por código un artículo ya cargado en el buscador.
    function agregarPorCodigo(codigo, cantidadTexto) {
        var a = datos.articulos.filter(function (x) { return x.codigo === String(codigo) })[0]
        if (!a) { console.log("agregarPorCodigo: el artículo " + codigo + " no está entre los cargados"); return }
        if (cantidadTexto !== undefined && cantidadTexto !== null) cantidadBuscador = String(cantidadTexto)
        agregarArticulo(a)
    }
    function quitarItem(i) { items = L.quitarItem(items, i) }
    function restarPaso(i) { items = L.restarPaso(items, i) }
    function sumarPaso(i) { items = L.sumarPaso(items, i) }
    function escribirCantidad(i, txt) { items = L.escribirCantidad(items, i, txt) }

    // ---------------- lista de precios ----------------
    function reiniciarListaPrecio() {
        listaPrecioSeleccionada = datos.listaPrecioDefault
        L.aplicarPreciosDeLista(datos, listaPrecioSeleccionada)
        rev++
    }
    // Cambio hecho por el usuario: recalcula buscador y carrito (sin marcar "Precio actualizado").
    function cambiarListaPrecio(id) {
        if (!L.existeLista(datos, id)) return
        if (id === listaPrecioSeleccionada) return
        listaPrecioSeleccionada = id
        // Los precios de todas las listas ya vienen acumulados (RES_TAR).
        L.aplicarPreciosDeLista(datos, id)
        items = L.preciosDeListaEnItems(items, datos, id)
        rev++
    }

    // ---------------- paso Carrito ----------------
    function elegirFormaPago(id) {
        formaPagoSeleccionada = datos.formasPago.filter(function (fp) { return fp.id === id })[0] || null
    }
    function setDescuentoTexto(v) {
        descuentoManual = L.parsearPorcentaje(L.textoDescuento(v))
        descuentoManualTexto = L.textoDescuento(v)
    }

    // ---------------- finalizar ----------------
    // pasarACaja = true: "Pasar a CAJA" (solo genera el pedido); false: "Finalizar venta".
    // El JSON de salida es el mismo de siempre; viaja en CON_HTML. Mientras el
    // contenedor trabaja (cobro, impresión...) un overlay bloquea la pantalla.
    function confirmarVenta(pasarACaja) {
        if (!puedeFinalizar) { console.log("confirmarVenta ignorada: falta carrito o forma de pago válida"); return }
        if (procesandoVenta) return
        var salida = L.armarSalida(venta, datos, pasarACaja, null)
        salidaJson = salida
        procesandoVenta = true
        ocupadoTexto = "Procesando la venta…"
        puente.pedir("VENTA", { conHtml: JSON.stringify(salida) }, function (res) {
            procesandoVenta = false
            ocupadoTexto = ""
            // Sin Velneo (vista previa suelta) se sigue como siempre: a la confirmación.
            ventaOk = !!res.sinVelneo || (res.ok && res.ventaOk)
            mensajeVenta = res.msg || (ventaOk ? "" : "Sygemat no confirmó el pedido. Volvé al carrito y probá de nuevo.")
            paso = "confirmacion"
        }, true)
    }
    function resetVenta() {
        paso = "cliente"
        avisoTest = ""
        cliMode = "cf"
        clienteSeleccionado = null
        nombreLibre = ""
        faCuit = ""
        faRazon = ""
        faCoincidencias = []
        faEncontrado = false
        guardarCliente = false
        busquedaCliente = ""
        hiResultadoCliente = 0
        busquedaArticulo = ""
        cantidadBuscador = "1"
        hiResultados = 0
        items = []
        reiniciarListaPrecio()
        descuentoManual = 0
        descuentoManualTexto = ""
        formaPagoSeleccionada = datos.formaPagoPorDefecto
        ventaTest = datos.ventaTestPorDefecto
        salidaJson = null
        ventaOk = true
        mensajeVenta = ""
    }
    // Si la venta no se pudo registrar: vuelve al carrito con todo como estaba.
    function volverAlCarrito() {
        paso = "carrito"
        ventaOk = true
        mensajeVenta = ""
    }

    // ---------------- para el arnés de vista previa ----------------
    // Ejecuta por nombre una función de esta raíz (args = arreglo JSON).
    function ejecutarPaso(nombre, argsJson) {
        try {
            var args = argsJson ? JSON.parse(argsJson) : []
            var f = raiz[nombre]
            if (typeof f !== "function") { console.log("ejecutarPaso: no existe la función " + nombre); return }
            f.apply(raiz, args)
        } catch (e) {
            console.log("ejecutarPaso(" + nombre + ") falló: " + e)
        }
    }

    // ---------------- pantalla ----------------
    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        Encabezado {
            Layout.fillWidth: true
            app: raiz
        }
        Component {
            id: cCargando
            Item { Etq { anchors.centerIn: parent; text: "Cargando…"; tam: 16; color: tema.muted } }
        }
        Component { id: cBloqueo; PantallaBloqueo { app: raiz } }
        Component { id: cCliente; PantallaCliente { app: raiz } }
        Component { id: cArticulos; PantallaArticulos { app: raiz } }
        Component { id: cCarrito; PantallaCarrito { app: raiz } }
        Component { id: cConfirmacion; PantallaConfirmacion { app: raiz } }

        Loader {
            id: pantalla
            Layout.fillWidth: true
            Layout.fillHeight: true
            sourceComponent: raiz.cargando ? cCargando
                : raiz.bloqueada ? cBloqueo
                : raiz.paso === "cliente" ? cCliente
                : raiz.paso === "articulos" ? cArticulos
                : raiz.paso === "carrito" ? cCarrito
                : cConfirmacion
        }

        Pie {
            visible: raiz.paso !== "confirmacion" && !raiz.bloqueada && !raiz.cargando
            Layout.fillWidth: true
            app: raiz
        }
    }

    // Overlay mientras el contenedor trabaja (venta, configuración): no deja tocar nada.
    Rectangle {
        anchors.fill: parent
        z: 100
        visible: raiz.ocupadoTexto !== ""
        color: Qt.rgba(244 / 255, 246 / 255, 249 / 255, 0.82)
        focus: visible
        Keys.onPressed: function (e) { e.accepted = true }
        MouseArea { anchors.fill: parent; hoverEnabled: true; onPressed: function (m) { m.accepted = true } }
        Rectangle {
            anchors.centerIn: parent
            width: Math.min(parent.width - 60, mensaje.implicitWidth + 60)
            height: mensaje.implicitHeight + 44
            radius: 12
            color: tema.white
            border.width: 1
            border.color: tema.line
            Etq { id: mensaje; anchors.centerIn: parent; text: raiz.ocupadoTexto; tam: 17; negrita: true; color: tema.ink2 }
        }
    }
}
