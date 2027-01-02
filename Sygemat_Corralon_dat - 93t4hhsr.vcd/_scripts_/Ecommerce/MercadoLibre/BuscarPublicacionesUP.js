// Busca las publicaciones (MLA) de un User Product (MLAU) de la cuenta conectada.
// Entrada: ID_UPR (MLAU...), OPC (numero elegido de la lista, vacio la primera vez)
// Salida:  CANT, ID_SEL (MLA elegido), LISTA (texto numerado), ERR
#include "(CurrentProject)/Ecommerce/MercadoLibre.js"

importClass("XMLHttpRequest");

var API = "https://api.mercadolibre.com";

function consultar(url) {
    var xhr = new XMLHttpRequest();
    xhr.withCredentials = true;
    xhr.open("GET", url);
    xhr.setRequestHeader("Authorization", "Bearer " + theApp.globalVarToString("sygemat_corralon_dat/DOC_MLA_AUT_TOK"));
    xhr.send();

    while (xhr.readyState != 4) {
        xhr.processEvents();
    }

    if (xhr.errorCode == 0 && xhr.status == 200) {
        return { ok: true, status: 200, data: JSON.parse(xhr.responseText) };
    }
    return { ok: false, status: xhr.status };
}

function errorConsulta(status) {
    return "No se pudo consultar MercadoLibre (respuesta " + status + "). Verifique que la sesion de MercadoLibre este activa e intente nuevamente.";
}

// Confirma que la publicacion pertenece al producto pedido
function esDelProducto(item, idProducto) {
    if (item.user_product_id === idProducto) {
        return true;
    }
    var variaciones = item.variations || [];
    for (var i = 0; i < variaciones.length; i++) {
        if (variaciones[i].user_product_id === idProducto) {
            return true;
        }
    }
    return false;
}

function nombreEstado(estado) {
    if (estado === "active") return "activa";
    if (estado === "paused") return "pausada";
    return estado;
}

function buscar() {
    var idProducto = theRoot.varToString("ID_UPR").replace(/[^A-Z0-9]/g, "");
    var opcionTexto = theRoot.varToString("OPC").trim();

    theRoot.setVar("CANT", 0);
    theRoot.setVar("ID_SEL", "");
    theRoot.setVar("LISTA", "");
    theRoot.setVar("ERR", "");

    if (!/^MLAU[0-9]+$/.test(idProducto)) {
        theRoot.setVar("ERR", "El codigo de producto no es valido. Debe ser MLAU seguido de numeros.");
        return;
    }

    var usuario = consultar(API + "/users/me");
    if (!usuario.ok) {
        theRoot.setVar("ERR", errorConsulta(usuario.status));
        return;
    }

    var busqueda = consultar(API + "/users/" + usuario.data.id + "/items/search?user_product_id=" + idProducto);
    if (!busqueda.ok) {
        theRoot.setVar("ERR", errorConsulta(busqueda.status));
        return;
    }

    // Se ordena para que la numeracion sea la misma en la segunda llamada
    var ids = (busqueda.data.results || []).slice().sort().slice(0, 30);
    var publicaciones = [];

    for (var i = 0; i < ids.length; i++) {
        var item = consultar(API + "/items/" + ids[i]);
        if (!item.ok) {
            theRoot.setVar("ERR", errorConsulta(item.status));
            return;
        }
        if (item.data.status !== "closed" && esDelProducto(item.data, idProducto)) {
            publicaciones.push(item.data);
        }
    }

    if (publicaciones.length === 0) {
        theRoot.setVar("ERR", "El producto " + idProducto + " no tiene publicaciones activas ni pausadas en la cuenta de MercadoLibre conectada.");
        return;
    }

    theRoot.setVar("CANT", publicaciones.length);

    if (publicaciones.length === 1) {
        theRoot.setVar("ID_SEL", publicaciones[0].id);
        return;
    }

    if (opcionTexto !== "") {
        var opcion = Number(opcionTexto);
        if (opcion >= 1 && opcion <= publicaciones.length && opcion === Math.floor(opcion)) {
            theRoot.setVar("ID_SEL", publicaciones[opcion - 1].id);
        } else {
            theRoot.setVar("ERR", "El numero ingresado no esta en la lista.");
        }
        return;
    }

    var lineas = ["El producto " + idProducto + " tiene " + publicaciones.length + " publicaciones. Recuerde el numero de la que desea asociar:", ""];
    for (var j = 0; j < publicaciones.length; j++) {
        var p = publicaciones[j];
        lineas.push((j + 1) + ") " + p.id + " - " + p.title + " - $" + p.price + " (" + nombreEstado(p.status) + ")");
    }
    theRoot.setVar("LISTA", lineas.join("\n"));
}

buscar();
