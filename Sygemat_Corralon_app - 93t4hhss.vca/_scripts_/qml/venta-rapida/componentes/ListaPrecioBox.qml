import QtQuick
import QtQuick.Layouts
import "../logica.js" as L

// Bloque destacado "Lista de precios" (Artículos: con combo; Carrito: solo lectura).
Rectangle {
    id: raiz
    property var app
    property bool soloLectura: false
    signal cambiada(string id)
    signal volver()
    Tema { id: t }
    readonly property var listas: app.datos.listasPrecio || []
    readonly property bool esOtra: raiz.listas.length > 1 && raiz.app.listaPrecioSeleccionada !== raiz.app.datos.listaPrecioDefault
    visible: listas.length > 0
    color: t.brandSoft
    border.width: 2
    border.color: t.brand
    radius: 12
    implicitHeight: visible ? fila.implicitHeight + 24 : 0

    function opcionesCombo() {
        var out = []
        for (var i = 0; i < listas.length; i++)
            out.push({ valor: listas[i].id, texto: listas[i].nombre + (listas[i].id === app.datos.listaPrecioDefault ? " (por defecto)" : ""), habilitado: true })
        return out
    }

    RowLayout {
        id: fila
        x: 16
        y: 12
        width: raiz.width - 32
        spacing: 14
        RowLayout {
            spacing: 6
            Etq { text: "🏷"; tam: 18 }
            Etq { text: "Lista de precios"; tam: 15; negrita: true }
        }
        Combo {
            visible: !raiz.soloLectura
            Layout.fillWidth: true
            Layout.maximumWidth: 380
            Layout.minimumWidth: 200
            destacado: true
            enabled: raiz.listas.length > 1
            opciones: raiz.opcionesCombo()
            valorActual: raiz.app.listaPrecioSeleccionada === null ? "" : raiz.app.listaPrecioSeleccionada
            onElegido: function (v) { raiz.cambiada(v) }
        }
        Etq {
            visible: !raiz.soloLectura
            Layout.fillWidth: true
            tam: 12
            color: raiz.esOtra ? t.brand2 : t.muted2
            negrita: raiz.esOtra
            wrapMode: Text.WordWrap
            text: raiz.listas.length === 1 ? "Sygemat envió una sola lista de precios"
                : raiz.esOtra
                    ? "Lista cambiada: los precios son de " + L.nombreLista(raiz.app.datos, raiz.app.listaPrecioSeleccionada)
                    : "Cambiala para recalcular los precios"
        }
        Etq {
            visible: raiz.soloLectura
            Layout.fillWidth: true
            tam: 16
            negrita: true
            color: t.brand2
            text: L.nombreLista(raiz.app.datos, raiz.app.listaPrecioSeleccionada) +
                  (raiz.app.listaPrecioSeleccionada === raiz.app.datos.listaPrecioDefault ? " (por defecto)" : "")
        }
        Boton {
            visible: raiz.soloLectura
            variante: "ghost"
            chico: true
            text: "Cambiar en Artículos"
            onClicked: raiz.volver()
        }
    }
}
