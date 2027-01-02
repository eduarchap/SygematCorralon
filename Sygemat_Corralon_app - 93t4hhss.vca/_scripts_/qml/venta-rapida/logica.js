// =====================================================================
// Venta Rápida (QML) - lógica pura portada de venta-rapida.html
//
// Todo lo que no toca pantalla ni Velneo vive acá: mapeos de los JSON de
// entrada, precios por lista, coeficiente COE, IVA (normal y TEST),
// descuento/recargo de la forma de pago, descuento adicional y armado del
// JSON de salida. Los nombres de las funciones son los del HTML para poder
// compararlas lado a lado.
//
// No usa nada de Qt: se puede cargar también desde Node para las pruebas de
// equivalencia (ver comparar-salida.py). Los avisos van por console.log (el
// HTML usa console.warn): así el canal de warnings de QML queda limpio.
// Sin pragma de libreria: el banco de Velneo lo rechaza (cada importador
// obtiene su propia instancia, por eso acá no se guarda estado).
// =====================================================================

var STEPS = [["cliente", 1, "Cliente"], ["articulos", 2, "Artículos"], ["carrito", 3, "Carrito"]];

var MAX_RESULTADOS_ARTICULO = 50;
var MAX_RESULTADOS_CLIENTE = 50;

// Estado vacío: se usa mientras el contenedor no avisó LISTO.
function datosVacios() {
  return { contexto: null, clientes: [], articulos: [], formasPago: [], formaPagoPorDefecto: null, ventaTestPorDefecto: false, porcentajeTest: null, ivaTestMantieneArticulo: false, clienteCFDefault: null, configFaltante: [], imprimeRemito: false, esSupervisor: false, configuracionLeida: false, preciosPorLista: {}, listasPrecio: [], listaPrecioDefault: null, unidadesPorId: {} };
}

// Texto -> objeto JSON. null si viene vacío o no es JSON válido (en el HTML:
// el archivo no existe / no se pudo leer). Esa lista queda vacía sin romper.
function parsearJSON(texto) {
  if (texto == null) return null;
  var s = String(texto);
  if (s.trim() === "") return null;
  try { return JSON.parse(s); }
  catch (e) { console.log("JSON inválido (se toma como vacío): " + e); return null; }
}

// Busca un campo en un registro crudo de Velneo probando varias formas
// posibles de serializar un path con punto (ej. "CON_IVA.NAME").
function campoAnidado(rec, path) {
  if (rec == null) return undefined;
  if (rec[path] !== undefined) return rec[path];
  var partes = path.split(".");
  var cur = rec;
  for (var i = 0; i < partes.length; i++) {
    if (cur == null) break;
    cur = cur[partes[i]];
  }
  if (cur !== undefined) return cur;
  return rec[path.replace(/\./g, "_")];
}

function mapClienteVelneo(rec) {
  return {
    id: String(campoAnidado(rec, "ID")),
    nombre: campoAnidado(rec, "NAME") || "",
    documento: String(campoAnidado(rec, "CIF") || ""),
    condicionIva: campoAnidado(rec, "CON_IVA.NAME") || "Consumidor Final",
    listaPrecio: campoAnidado(rec, "VTA_TAR.NAME") || ""
  };
}

function esResponsableInscripto(condicionIva) {
  var normalizado = String(condicionIva || "").toLowerCase().replace(/[^a-z]/g, "");
  return normalizado.indexOf("inscripto") !== -1;
}

// REG_IVA_VTA viene como letra (código de régimen de IVA), no como número.
var REG_IVA_VTA_A_PORCENTAJE = { "G": 21, "R": 10.5 };
function alicuotaDesdeCodigo(codigo) {
  if (codigo == null || codigo === "") return 0;
  if (REG_IVA_VTA_A_PORCENTAJE.hasOwnProperty(codigo)) return REG_IVA_VTA_A_PORCENTAJE[codigo];
  console.log('Código de REG_IVA_VTA desconocido: "' + codigo + '" (se usa 0%)');
  return 0;
}

// Compara IDs ignorando espacios y ceros a la izquierda ("11" == " 011" == 11).
function mismoId(a, b) {
  var sa = String(a).trim(), sb = String(b).trim();
  if (sa === sb) return true;
  return sa !== "" && sb !== "" && !isNaN(sa) && !isNaN(sb) && Number(sa) === Number(sb);
}

// tarifaporarticulo.json trae TODAS las listas de precios: ART,NAME,PRE,VTA_TAR.
// Devuelve { precios: { idLista: { idArticulo: PRE } }, listas: [{ id, nombre }], listaDefault }.
function construirPreciosPorLista(rawTarifas, listaDefaultCfg, rawListas) {
  var precios = {}, listas = [];
  function claveLista(idCrudo) {
    for (var i = 0; i < listas.length; i++) if (mismoId(listas[i].id, idCrudo)) return listas[i].id;
    return null;
  }
  if (Array.isArray(rawListas)) {
    rawListas.forEach(function (l) {
      var id = campoAnidado(l, "ID");
      if (id == null) id = campoAnidado(l, "VTA_TAR");
      if (id == null || String(id).trim() === "" || claveLista(id) != null) return;
      id = String(id).trim();
      var nombre = campoAnidado(l, "NAME") || campoAnidado(l, "NOMBRE") || ("Lista " + id);
      listas.push({ id: id, nombre: String(nombre) });
      precios[id] = {};
    });
  } else if (rawListas != null) {
    console.log("listasprecio no es una lista: se ignora");
  }
  (Array.isArray(rawTarifas) ? rawTarifas : []).forEach(function (t) {
    var tar = campoAnidado(t, "VTA_TAR");
    if (tar != null && typeof tar === "object") tar = campoAnidado(tar, "ID");
    if (tar == null) tar = campoAnidado(t, "VTA_TAR.ID");
    if (tar == null) tar = campoAnidado(t, "TAR");
    var idLista = (tar == null || String(tar).trim() === "") ? (listaDefaultCfg || "") : String(tar).trim();
    var clave = claveLista(idLista);
    if (clave == null) {
      clave = idLista;
      var nombre = campoAnidado(t, "VTA_TAR.NAME") || campoAnidado(t, "NAME") || "";
      listas.push({ id: clave, nombre: String(nombre || ("Lista " + clave)) });
      precios[clave] = {};
    }
    precios[clave][String(campoAnidado(t, "ART"))] = Number(campoAnidado(t, "PRE")) || 0;
  });
  var listaDefault = listaDefaultCfg != null ? claveLista(listaDefaultCfg) : null;
  if (listaDefault == null && listaDefaultCfg) {
    // La lista de la configuración no tiene precios: se muestra igual (todo en $0).
    listaDefault = String(listaDefaultCfg);
    listas.unshift({ id: listaDefault, nombre: "Lista " + listaDefault });
    precios[listaDefault] = {};
  }
  if (listaDefault == null && listas.length) listaDefault = listas[0].id;
  return { precios: precios, listas: listas, listaDefault: listaDefault };
}

// Precio de un artículo en una lista (0 si la lista no lo tiene).
function precioEnLista(datos, idLista, codigo) {
  var mapa = datos.preciosPorLista && datos.preciosPorLista[idLista];
  return (mapa && mapa[codigo]) || 0;
}

function nombreLista(datos, idLista) {
  var l = (datos.listasPrecio || []).filter(function (x) { return x.id === idLista; })[0];
  return l ? l.nombre : "";
}

function construirMapaUnidadesMedida(rawUnidades) {
  var mapa = {};
  (Array.isArray(rawUnidades) ? rawUnidades : []).forEach(function (u) {
    var id = String(campoAnidado(u, "ID"));
    mapa[id] = {
      nombre: campoAnidado(u, "NAME") || "",
      clave: campoAnidado(u, "CLV") || ""
    };
  });
  return mapa;
}

function mapArticuloVelneo(rec, preciosPorId, unidadesPorId) {
  var id = String(campoAnidado(rec, "ID"));
  var idUnidad = campoAnidado(rec, "UND_MED_INV");
  var unidad = idUnidad != null ? unidadesPorId[String(idUnidad)] : null;
  return {
    codigo: id,
    ref: String(campoAnidado(rec, "REF") || ""),
    codBarra: String(campoAnidado(rec, "COD_BAR") || ""),
    descripcion: campoAnidado(rec, "NAME") || "",
    unidadMedida: (unidad && (unidad.clave || unidad.nombre)) || "und",
    precio: preciosPorId[id] || 0,
    alicuotaIva: alicuotaDesdeCodigo(campoAnidado(rec, "REG_IVA_VTA")),
    // COE: la cantidad se vende en múltiplos de este valor (ej. 1,35 m2 por caja).
    coeficiente: Number(campoAnidado(rec, "COE")) || 0,
    // stock: disponible del artículo, tal cual viene en EXS_DIS.
    stock: Number(campoAnidado(rec, "EXS_DIS")) || 0
  };
}

function mapFormaPagoVelneo(rec) {
  return {
    id: String(campoAnidado(rec, "ID")),
    nombre: campoAnidado(rec, "NAME") || "",
    porcentajeDescuento: Number(campoAnidado(rec, "POR_DTO")) || 0,
    porcentajeRecargo: Number(campoAnidado(rec, "POR_RGO")) || 0,
    // TST: 1 = la forma de pago admite ventas TEST. Si no viene, se admite.
    admiteTest: campoAnidado(rec, "TST") == null || Number(campoAnidado(rec, "TST")) === 1
  };
}

// JSON_CFG viene doblemente serializado: { "cfg": "<json>" }.
// Tolera también que "cfg" venga ya como objeto.
function leerConfiguracionDefault(rawConfig) {
  if (!rawConfig || rawConfig.cfg == null) return null;
  if (typeof rawConfig.cfg === "object") return rawConfig.cfg;
  if (typeof rawConfig.cfg !== "string") return null;
  try { return JSON.parse(rawConfig.cfg); }
  catch (e) { console.log("No se pudo parsear JSON_CFG: " + e); return null; }
}

// Claves de configuración sin las cuales no se puede usar la venta rápida.
var CONFIG_OBLIGATORIA = [
  { clave: "ClienteConsumidorFinalDefault", nombre: "Cliente para ventas a Consumidor Final" },
  { clave: "ListaPrecio", nombre: "Lista de precios" },
  { clave: "CanaldeVenta", nombre: "Canal de venta" }
];

// Devuelve el valor (como string) si está configurado; null si falta, viene vacío o en 0.
function valorConfigObligatorio(configuracion, clave) {
  var v = configuracion ? configuracion[clave] : null;
  if (v == null) return null;
  var s = String(v).trim();
  return (s === "" || s === "0") ? null : s;
}

// Valor numérico de la configuración (acepta "10,5"); null si no viene o no es un número.
function numeroConfig(configuracion, clave) {
  var v = configuracion ? configuracion[clave] : null;
  if (v == null || String(v).trim() === "") return null;
  var n = Number(String(v).trim().replace(",", "."));
  return isNaN(n) ? null : n;
}

// Datos fijos de la pantalla (sin E/S): recibe los JSON ya parseados (null =
// vacío o inválido) de las variables JSON_* del formulario.
// raw = { clientes, articulos, tarifas, formasPago, config, unidades, listas }
// En la versión nativa clientes/articulos/tarifas llegan en null: se piden
// en vivo al contenedor (ver acumularTarifas / respuestaArticulos).
function construirDatos(raw) {
  var rawClientes = Array.isArray(raw.clientes) ? raw.clientes : null;
  var rawArticulos = Array.isArray(raw.articulos) ? raw.articulos : null;
  var rawFormasPago = Array.isArray(raw.formasPago) ? raw.formasPago : null;
  var configuracion = leerConfiguracionDefault(raw.config);
  var tarifas = construirPreciosPorLista(raw.tarifas, valorConfigObligatorio(configuracion, "ListaPrecio"), raw.listas);
  var preciosPorId = tarifas.listaDefault != null ? tarifas.precios[tarifas.listaDefault] : {};
  var unidadesPorId = construirMapaUnidadesMedida(raw.unidades);

  var formasPago = rawFormasPago ? rawFormasPago.map(mapFormaPagoVelneo) : [];
  var formaPagoPorDefecto = null;
  if (configuracion && configuracion.fpg != null) {
    formaPagoPorDefecto = formasPago.filter(function (fp) { return mismoId(fp.id, configuracion.fpg); })[0] || null;
    if (!formaPagoPorDefecto) console.log("cfg.fpg = " + configuracion.fpg + " no coincide con ninguna forma de pago de JSON_FPG");
  } else {
    console.log("JSON_CFG no se pudo leer o no trae cfg.fpg: no hay forma de pago por defecto");
  }
  var ventaTestPorDefecto = !!(configuracion && configuracion.test === true);
  // IVA de las ventas TEST (igual que el presupuesto): PorcentajeTest = EMP.POR_IVA_TEST;
  // IvaTestMantieneArticulo = EMP.IVA_TST_MAN_ART (1 = se usa la alícuota del artículo).
  var porcentajeTest = numeroConfig(configuracion, "PorcentajeTest");
  var ivaTestMantieneArticulo = !!(configuracion && Number(configuracion.IvaTestMantieneArticulo) === 1);
  if (porcentajeTest == null && !ivaTestMantieneArticulo) console.log("JSON_CFG no trae PorcentajeTest: las ventas TEST se calculan con la alícuota de cada artículo");
  var clienteCFDefault = valorConfigObligatorio(configuracion, "ClienteConsumidorFinalDefault");
  var configFaltante = CONFIG_OBLIGATORIA.filter(function (c) {
    return !valorConfigObligatorio(configuracion, c.clave);
  });
  var imprimeRemito = !!(configuracion && Number(configuracion.ImprimeRemito) === 1);
  var esSupervisor = !!(configuracion && Number(configuracion.supervisor) === 1);

  return {
    contexto: null,
    clientes: rawClientes ? rawClientes.map(mapClienteVelneo) : [],
    articulos: rawArticulos ? rawArticulos.map(function (rec) { return mapArticuloVelneo(rec, preciosPorId, unidadesPorId); }) : [],
    formasPago: formasPago,
    formaPagoPorDefecto: formaPagoPorDefecto,
    ventaTestPorDefecto: ventaTestPorDefecto,
    porcentajeTest: porcentajeTest,
    ivaTestMantieneArticulo: ivaTestMantieneArticulo,
    clienteCFDefault: clienteCFDefault,
    configFaltante: configFaltante,
    imprimeRemito: imprimeRemito,
    esSupervisor: esSupervisor,
    configuracionLeida: !!configuracion,
    preciosPorLista: tarifas.precios,
    listasPrecio: tarifas.listas,
    listaPrecioDefault: tarifas.listaDefault,
    unidadesPorId: unidadesPorId
  };
}

// ---------- Helpers de formato y cantidad ----------

function money(n) {
  // Sin toLocaleString (igual que el HTML): separador de miles con punto, sin decimales.
  n = Math.round(n || 0);
  var neg = n < 0;
  var digits = String(Math.abs(n));
  var withDots = "";
  for (var i = 0; i < digits.length; i++) {
    var posDesdeElFinal = digits.length - i;
    withDots += digits[i];
    if (posDesdeElFinal > 1 && posDesdeElFinal % 3 === 1) withDots += ".";
  }
  return "$ " + (neg ? "-" : "") + withDots;
}

function round2(n) { return Math.round((n || 0) * 100) / 100; }

// Cantidades/stock: separador de miles con punto, decimales con coma.
function formatCantidad(n) {
  n = round2(n);
  var neg = n < 0;
  var partes = String(Math.abs(n)).split(".");
  var enteros = partes[0];
  var decimales = partes[1];
  var withDots = "";
  for (var i = 0; i < enteros.length; i++) {
    var posDesdeElFinal = enteros.length - i;
    withDots += enteros[i];
    if (posDesdeElFinal > 1 && posDesdeElFinal % 3 === 1) withDots += ".";
  }
  return (neg ? "-" : "") + withDots + (decimales ? "," + decimales : "");
}

// Quita los puntos de miles y pasa la coma decimal a punto antes de parsear.
function limpiarCantidad(v) {
  return String(v == null ? "" : v).replace(/\./g, "").replace(",", ".");
}

function usaCoeficiente(coef) { return coef > 0 && coef !== 1; }

function ajustarACoeficiente(cant, coef) {
  if (!usaCoeficiente(coef)) return cant;
  // El -1e-9 evita que errores de punto flotante suban un múltiplo de más.
  var multiplos = Math.max(1, Math.ceil(cant / coef - 1e-9));
  return Math.round(multiplos * coef * 10000) / 10000;
}

function pasoCantidad(coef) { return usaCoeficiente(coef) ? coef : 1; }

function textoCoeficiente(coef, unidad) {
  return usaCoeficiente(coef) && coef >= 0.1 ? " · x " + formatCantidad(coef) + " " + unidad : "";
}

function parseCantidad(v) {
  var n = parseFloat(limpiarCantidad(v));
  return isFinite(n) && n > 0 ? n : 1;
}

// Equivalente de reformatearInputCantidad(): recibe el texto y la posición del
// cursor y devuelve { texto, cursor } con los puntos de miles puestos
// (1000 -> "1.000"), reubicando el cursor contando dígitos.
function reformatearTextoCantidad(texto, cursor) {
  texto = String(texto == null ? "" : texto);
  if (cursor == null || cursor > texto.length) cursor = texto.length;
  var digitosPrevios = texto.slice(0, cursor).replace(/[^\d]/g, "").length;
  var limpio = texto.replace(/[^\d,]/g, "");
  var idxComa = limpio.indexOf(",");
  if (idxComa !== -1) limpio = limpio.slice(0, idxComa + 1) + limpio.slice(idxComa + 1).replace(/,/g, "");
  var partes = limpio.split(",");
  var enteros = partes[0];
  // Ceros a la izquierda fuera (queda al menos un dígito); bucle y no regex con lookahead.
  while (enteros.length > 1 && enteros.charAt(0) === "0") enteros = enteros.slice(1);
  var withDots = "";
  for (var i = 0; i < enteros.length; i++) {
    var posDesdeElFinal = enteros.length - i;
    withDots += enteros[i];
    if (posDesdeElFinal > 1 && posDesdeElFinal % 3 === 1) withDots += ".";
  }
  var formateado = withDots + (partes.length > 1 ? "," + partes[1] : "");
  var pos = 0, digitos = 0;
  while (pos < formateado.length && digitos < digitosPrevios) {
    if (/\d/.test(formateado[pos])) digitos++;
    pos++;
  }
  return { texto: formateado, cursor: pos };
}

// 30516631178 -> 30-51663117-8
function formatCuit(valor) {
  var digitos = String(valor || "").replace(/\D/g, "").slice(0, 11);
  var partes = [digitos.slice(0, 2)];
  if (digitos.length > 2) partes.push(digitos.slice(2, 10));
  if (digitos.length > 10) partes.push(digitos.slice(10, 11));
  return partes.join("-");
}

// "10,5" -> 10.5, recortado a 0-100; texto vacío o inválido -> 0.
function parsearPorcentaje(txt) {
  var n = parseFloat(String(txt || "").trim().replace(",", "."));
  if (!isFinite(n) || n < 0) return 0;
  return Math.min(100, n);
}

// Lo que se escribe en el campo "Descuento adicional": solo dígitos, punto y
// coma; más de 100 se corrige en el momento a "100". Devuelve el texto limpio.
function textoDescuento(texto) {
  var limpio = String(texto == null ? "" : texto).replace(/[^0-9.,]/g, "");
  if (parseFloat(limpio.replace(",", ".")) > 100) limpio = "100";
  return limpio;
}

function iniciales(nombre) {
  return String(nombre || "").split(" ").slice(0, 2).map(function (w) { return w[0] || ""; }).join("").toUpperCase();
}

// ---------- Cálculo de la venta ----------
// ctx = { ventaTest, descuentoManual, formaPago, porcentajeTest, ivaTestMantieneArticulo }

// Factor según la forma de pago: (1 - %dto/100) * (1 + %rgo/100). 1 si no hay.
function factorFormaPago(fp) {
  if (!fp) return 1;
  return (1 - (fp.porcentajeDescuento || 0) / 100) * (1 + (fp.porcentajeRecargo || 0) / 100);
}

// Alícuota con la que se calcula el IVA de la línea: la del artículo, o en
// TEST PorcentajeTest (salvo que la empresa mantenga el IVA del artículo).
function alicuotaAplicada(it, ctx) {
  if (!ctx.ventaTest || ctx.ivaTestMantieneArticulo || ctx.porcentajeTest == null) return it.alicuotaIva;
  return ctx.porcentajeTest;
}

function factorDescuentoManual(ctx) {
  return 1 - (ctx.descuentoManual || 0) / 100;
}

function itemsCalculados(items, ctx) {
  var factor = factorFormaPago(ctx.formaPago);
  var factorDto = factorDescuentoManual(ctx);
  return items.map(function (it) {
    var netoSinDtoManual = it.precioUnitario * it.cantidad * factor;
    var subtotalNeto = netoSinDtoManual * factorDto;
    var alicuota = alicuotaAplicada(it, ctx);
    var ivaMonto = subtotalNeto * (alicuota / 100);
    return Object.assign({}, it, {
      alicuotaAplicada: alicuota,
      descuentoManualMonto: netoSinDtoManual - subtotalNeto,
      subtotalNeto: subtotalNeto,
      ivaMonto: ivaMonto,
      subtotalConIva: subtotalNeto + ivaMonto
    });
  });
}

function ivaPorAlicuota(calc) {
  var map = {};
  calc.forEach(function (it) {
    var k = it.alicuotaAplicada;
    if (!map[k]) map[k] = { alicuota: k, neto: 0, iva: 0 };
    map[k].neto += it.subtotalNeto;
    map[k].iva += it.ivaMonto;
  });
  return Object.keys(map).map(function (k) { return map[k]; }).sort(function (a, b) { return b.alicuota - a.alicuota; });
}

// "IVA 21%" o, en una venta TEST, "IVA Test 10,5%".
function etiquetaIva(alicuota, ventaTest) {
  return "IVA " + (ventaTest ? "Test " : "") + String(alicuota).replace(".", ",") + "%";
}

function totales(calc) {
  var subtotalNeto = calc.reduce(function (s, it) { return s + it.subtotalNeto; }, 0);
  var ivaTotal = calc.reduce(function (s, it) { return s + it.ivaMonto; }, 0);
  return { subtotalNeto: subtotalNeto, ivaTotal: ivaTotal, total: subtotalNeto + ivaTotal };
}

function montoDescuentoManual(calc) {
  return calc.reduce(function (s, it) { return s + it.descuentoManualMonto; }, 0);
}

function cantItems(items) {
  return items.reduce(function (s, it) { return s + it.cantidad; }, 0);
}

function hayStockInsuficiente(calc) {
  return calc.some(function (it) { return it.cantidad > it.stock; });
}

// Texto del chip de forma de pago del encabezado: " −15%" / " +10%" / "".
function detalleFormaPagoChip(fp) {
  return fp.porcentajeDescuento > 0 ? (" −" + fp.porcentajeDescuento + "%")
    : fp.porcentajeRecargo > 0 ? (" +" + fp.porcentajeRecargo + "%")
    : "";
}

// Texto de cada opción del combo de forma de pago.
function textoOpcionFormaPago(fp, ventaTest) {
  var detalle =
    fp.porcentajeDescuento > 0 ? ("−" + fp.porcentajeDescuento + "% descuento")
    : fp.porcentajeRecargo > 0 ? ("+" + fp.porcentajeRecargo + "% recargo")
    : null;
  var t = detalle ? (fp.nombre + " (" + detalle + ")") : fp.nombre;
  if (ventaTest && !fp.admiteTest) t += " — no admite TEST";
  return t;
}

// ---------- Validaciones ----------

function puedeContinuarCliente(v) {
  if (v.cliMode === "factA") return v.faCuit.trim().length === 13 && v.faRazon.trim().length > 1;
  if (v.cliMode === "regis") return !!v.clienteSeleccionado;
  return true;
}

function formaPagoNoAdmiteTest(ventaTest, fp) {
  return ventaTest && !!fp && !fp.admiteTest;
}

function puedeFinalizarVenta(items, fp, ventaTest) {
  return items.length > 0 && !!fp && !formaPagoNoAdmiteTest(ventaTest, fp);
}

function nombreClienteActual(v) {
  if (v.cliMode === "factA") return v.faRazon || "Factura A";
  if (v.cliMode === "regis") return v.clienteSeleccionado ? v.clienteSeleccionado.nombre : "Consumidor Final";
  return v.nombreLibre || "Consumidor Final";
}

// ---------- Búsquedas ----------
// Las búsquedas de artículos y clientes las resuelve el contenedor Velneo;
// acá solo queda el filtro exacto por CUIT sobre lo que respondió.

// Clientes con ese CUIT (11 dígitos); [] si no hay o no está completo. Se aplica
// sobre la respuesta de BUSCAR_CUIT para asegurar la coincidencia exacta.
function clientesPorCuit(datos, cuitTexto) {
  var digitos = String(cuitTexto || "").replace(/\D/g, "");
  if (digitos.length !== 11) return [];
  return datos.clientes.filter(function (c) { return c.documento.replace(/\D/g, "") === digitos; });
}

// ---------- Operaciones sobre el carrito (devuelven un arreglo nuevo) ----------

function copiarItems(items) {
  return items.map(function (it) { return Object.assign({}, it); });
}

// commitAdd del HTML: agrega el artículo con la cantidad escrita en el buscador.
function agregarArticulo(items, a, cantidadTexto) {
  var out = copiarItems(items);
  var cant = parseCantidad(cantidadTexto);
  var existente = out.filter(function (it) { return it.codigo === a.codigo; })[0];
  if (existente) {
    // Se ajusta el total (no cada agregado) para no sumar cajas de más.
    existente.cantidad = ajustarACoeficiente(existente.cantidad + cant, existente.coeficiente);
    if (existente.retiraAhora) existente.cantidadARetirar = existente.cantidad;
  } else {
    cant = ajustarACoeficiente(cant, a.coeficiente);
    out.push({ codigo: a.codigo, ref: a.ref, descripcion: a.descripcion, unidadMedida: a.unidadMedida, precioUnitario: a.precio, alicuotaIva: a.alicuotaIva, coeficiente: a.coeficiente, stock: a.stock, cantidad: cant, retiraAhora: true, cantidadARetirar: cant });
  }
  return out;
}

function quitarItem(items, idx) {
  var out = copiarItems(items);
  out.splice(idx, 1);
  return out;
}

function clampCantidadARetirar(it) {
  if (it.cantidadARetirar != null && it.cantidadARetirar > it.cantidad) it.cantidadARetirar = it.cantidad;
}

// Botón "–" del stepper.
function restarPaso(items, idx) {
  var out = copiarItems(items);
  var it = out[idx];
  var paso = pasoCantidad(it.coeficiente);
  it.cantidad = Math.max(paso, ajustarACoeficiente(round2(it.cantidad - paso), it.coeficiente));
  clampCantidadARetirar(it);
  return out;
}

// Botón "+" del stepper.
function sumarPaso(items, idx) {
  var out = copiarItems(items);
  var it = out[idx];
  var paso = pasoCantidad(it.coeficiente);
  it.cantidad = ajustarACoeficiente(round2(it.cantidad + paso), it.coeficiente);
  return out;
}

// Cantidad escrita a mano en el stepper (evento "change"). Si no es > 0 no cambia nada.
function escribirCantidad(items, idx, texto) {
  var v = parseFloat(limpiarCantidad(texto));
  if (!(v > 0)) return items;
  var out = copiarItems(items);
  var it = out[idx];
  it.cantidad = ajustarACoeficiente(v, it.coeficiente);
  clampCantidadARetirar(it);
  return out;
}

// ---------- Listas de precio ----------

// Pone en datos.articulos[].precio el precio de la lista elegida (muta datos, como el HTML).
function aplicarPreciosDeLista(datos, idLista) {
  datos.articulos.forEach(function (a) { a.precio = precioEnLista(datos, idLista, a.codigo); });
}

// Cambio de lista hecho por el usuario: recalcula los precios del carrito sin
// marcar "Precio actualizado" (eso queda para los cambios que vienen de Velneo).
function preciosDeListaEnItems(items, datos, idLista) {
  return copiarItems(items).map(function (it) {
    it.precioUnitario = precioEnLista(datos, idLista, it.codigo);
    it.precioAnterior = null;
    return it;
  });
}

function existeLista(datos, idLista) {
  return (datos.listasPrecio || []).some(function (l) { return l.id === idLista; });
}

// ---------- Respuestas del contenedor (BUSCAR_ART / PRECIOS) ----------

// Suma los precios de RES_TAR (ART,NAME,PRE,VTA_TAR) al mapa acumulado de
// precios por lista, sin tocar el original. Así los artículos que ya están en
// el carrito conservan precio en todas las listas aunque la búsqueda siguiente
// no los traiga. Devuelve { preciosPorLista, listasPrecio } nuevos.
function acumularTarifas(datos, rawTarifas) {
  var precios = {};
  Object.keys(datos.preciosPorLista || {}).forEach(function (id) {
    precios[id] = Object.assign({}, datos.preciosPorLista[id]);
  });
  var listas = (datos.listasPrecio || []).slice();
  function claveLista(idCrudo) {
    for (var i = 0; i < listas.length; i++) if (mismoId(listas[i].id, idCrudo)) return listas[i].id;
    return null;
  }
  (Array.isArray(rawTarifas) ? rawTarifas : []).forEach(function (t) {
    var tar = campoAnidado(t, "VTA_TAR");
    if (tar != null && typeof tar === "object") tar = campoAnidado(tar, "ID");
    if (tar == null) tar = campoAnidado(t, "VTA_TAR.ID");
    if (tar == null) tar = campoAnidado(t, "TAR");
    var idLista = (tar == null || String(tar).trim() === "") ? (datos.listaPrecioDefault || "") : String(tar).trim();
    var clave = claveLista(idLista);
    if (clave == null) {
      clave = idLista;
      var nombre = campoAnidado(t, "VTA_TAR.NAME") || campoAnidado(t, "NAME") || "";
      listas.push({ id: clave, nombre: String(nombre || ("Lista " + clave)) });
      precios[clave] = {};
    }
    if (!precios[clave]) precios[clave] = {};
    precios[clave][String(campoAnidado(t, "ART"))] = Number(campoAnidado(t, "PRE")) || 0;
  });
  return { preciosPorLista: precios, listasPrecio: listas };
}

// Artículos de RES_ART ya mapeados, con el precio de la lista elegida.
function mapearArticulos(datos, rawArticulos, idLista) {
  var preciosPorId = (datos.preciosPorLista && datos.preciosPorLista[idLista]) || {};
  return (Array.isArray(rawArticulos) ? rawArticulos : []).map(function (rec) {
    return mapArticuloVelneo(rec, preciosPorId, datos.unidadesPorId || {});
  });
}

// Datos nuevos con los precios acumulados y, si reemplazar, los artículos de la respuesta.
// (BUSCAR_ART reemplaza la lista del buscador; PRECIOS no: solo suma precios.)
function conRespuestaArticulos(datos, rawArticulos, rawTarifas, idLista, reemplazar) {
  var acum = acumularTarifas(datos, rawTarifas);
  var nuevo = Object.assign({}, datos, { preciosPorLista: acum.preciosPorLista, listasPrecio: acum.listasPrecio });
  var articulos = mapearArticulos(nuevo, rawArticulos, idLista);
  if (reemplazar) nuevo.articulos = articulos;
  return { datos: nuevo, articulos: articulos };
}

// Al recargar los datos fijos (después de Configurar) se conservan los precios ya acumulados.
function conservarPrecios(nuevos, viejos) {
  Object.keys(viejos.preciosPorLista || {}).forEach(function (id) {
    if (!nuevos.preciosPorLista[id]) nuevos.preciosPorLista[id] = {};
    Object.keys(viejos.preciosPorLista[id]).forEach(function (art) {
      if (nuevos.preciosPorLista[id][art] === undefined) nuevos.preciosPorLista[id][art] = viejos.preciosPorLista[id][art];
    });
  });
}

// Lista de objetos que respondió el contenedor ("" y "[]" valen lo mismo: vacío).
function listaDeRespuesta(texto) {
  var o = parsearJSON(texto);
  return Array.isArray(o) ? o : [];
}

// Cambio y marca de "Precio actualizado (antes $ X)".
function actualizarPrecioItem(it, precio) {
  if (!isFinite(precio) || precio === it.precioUnitario) return;
  it.precioAnterior = it.precioUnitario;
  it.precioUnitario = precio;
}

// Respuesta de PRECIOS: stock, coeficiente y precio de cada línea.
// (datos.articulos ya trae el precio de la lista elegida.)
function refrescarItems(items, datos) {
  return copiarItems(items).map(function (it) {
    var a = datos.articulos.filter(function (x) { return x.codigo === it.codigo; })[0];
    if (a) {
      it.stock = a.stock;
      it.coeficiente = a.coeficiente;
      actualizarPrecioItem(it, a.precio);
    }
    return it;
  });
}

// ---------- Salida ----------

// confirmarVenta del HTML: arma el JSON de salida.
// v = { cliMode, clienteSeleccionado, nombreLibre, faCuit, faRazon, guardarCliente,
//       ventaTest, formaPago, listaPrecio, descuentoManual, items }
function armarSalida(v, datos, pasarACaja, generadoEn) {
  var ctx = { ventaTest: v.ventaTest, descuentoManual: v.descuentoManual, formaPago: v.formaPago, porcentajeTest: datos.porcentajeTest, ivaTestMantieneArticulo: datos.ivaTestMantieneArticulo };
  var calc = itemsCalculados(v.items, ctx);
  var t = totales(calc);
  var iva = ivaPorAlicuota(calc);

  // Consumidor Final sin nombre se registra con el cliente de
  // cfg.ClienteConsumidorFinalDefault. Con nombre para el ticket va sin id:
  // Velneo crea un cliente nuevo con ese nombre.
  var nombreTicket = (v.nombreLibre || "").trim();
  var idCF = (v.cliMode === "cf" && !nombreTicket) ? datos.clienteCFDefault : null;
  var cliente = { modo: v.cliMode, id: idCF, documento: null, razonSocial: null, condicionIva: "Consumidor Final", guardarCliente: false };
  if (v.cliMode === "regis" && v.clienteSeleccionado) {
    cliente.id = v.clienteSeleccionado.id;
    cliente.documento = v.clienteSeleccionado.documento;
    cliente.razonSocial = v.clienteSeleccionado.nombre;
    cliente.condicionIva = v.clienteSeleccionado.condicionIva;
  } else if (v.cliMode === "factA") {
    cliente.documento = v.faCuit.replace(/\D/g, "");
    cliente.razonSocial = v.faRazon;
    cliente.condicionIva = "Resp. Inscripto";
    cliente.guardarCliente = v.guardarCliente;
  } else {
    cliente.razonSocial = nombreTicket || null;
  }

  var comprobante = { tipoSugerido: esResponsableInscripto(cliente.condicionIva) ? "A" : "B" };

  var fp = v.formaPago;
  var formaPago = fp ? {
    id: fp.id,
    nombre: fp.nombre,
    porcentajeDescuento: fp.porcentajeDescuento,
    porcentajeRecargo: fp.porcentajeRecargo
  } : null;

  return {
    origen: "venta-rapida-html",
    generadoEn: (generadoEn || new Date()).toISOString(),
    contexto: datos.contexto,
    test: v.ventaTest,
    pasarACaja: !!pasarACaja,
    // true = al terminar el cobro se imprime el remito por todo (cfg.ImprimeRemito = 1).
    // Nunca en "Pasar a CAJA", que no cobra.
    imprimeRemito: datos.imprimeRemito && !pasarACaja,
    cliente: cliente,
    comprobante: comprobante,
    formaPago: formaPago,
    listaPrecio: v.listaPrecio != null
      ? { id: v.listaPrecio, nombre: nombreLista(datos, v.listaPrecio) }
      : null,
    descuentoManual: {
      porcentaje: v.descuentoManual || 0,
      monto: round2(montoDescuentoManual(calc))
    },
    items: calc.map(function (it) {
      return {
        codigo: it.codigo, ref: it.ref, descripcion: it.descripcion, unidadMedida: it.unidadMedida,
        cantidad: it.cantidad, precioUnitario: it.precioUnitario, alicuotaIva: it.alicuotaIva, alicuotaAplicada: it.alicuotaAplicada,
        subtotalNeto: round2(it.subtotalNeto), ivaMonto: round2(it.ivaMonto), subtotalConIva: round2(it.subtotalConIva),
        // "Retira ahora" / retiro parcial oculto por el momento: toda línea sale
        // como retirada por completo ahora mismo.
        retiraAhora: true,
        cantidadARetirar: it.cantidad
      };
    }),
    ivaPorAlicuota: iva.map(function (i) { return { alicuota: i.alicuota, neto: round2(i.neto), iva: round2(i.iva) }; }),
    totales: { subtotalNeto: round2(t.subtotalNeto), ivaTotal: round2(t.ivaTotal), total: round2(t.total) }
  };
}

// Mensaje de la pantalla de confirmación según el tipo de venta.
function mensajeConfirmacion(salida) {
  return salida.pasarACaja
    ? "Sygemat va a generar el pedido. Todavía no se ejecuta la facturación."
    : salida.imprimeRemito
      ? "Sygemat va a continuar con el cobro y la facturación. Al terminar el cobro se imprime el remito por todo."
      : "Sygemat va a continuar con el resto del proceso (cobro, facturación, etc.).";
}
