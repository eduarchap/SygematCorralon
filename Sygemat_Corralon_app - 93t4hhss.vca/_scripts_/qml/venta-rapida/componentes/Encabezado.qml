import QtQuick
import QtQuick.Layouts
import "../logica.js" as L

// .vr-head: título, estado de la consulta, Configurar (solo supervisor), cliente,
// chips (TEST, lista, forma de pago), cantidad de ítems y Total; debajo el
// stepper de pasos.
Rectangle {
    id: raiz
    property var app
    Tema { id: t }
    color: t.white
    implicitHeight: col.implicitHeight + 10
    readonly property var fp: app.formaPagoSeleccionada

    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 1; color: t.line }

    ColumnLayout {
        id: col
        x: 20
        y: 10
        width: raiz.width - 40
        spacing: 0

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 34
            spacing: 14

            RowLayout {
                spacing: 8
                Etq { text: "⚡"; tam: 18 }
                Etq { text: "Venta Rápida"; tam: 18; negrita: true }
            }
            // Estado de la conexión con Sygemat: consulta en curso o aviso de falla.
            Etq {
                visible: app.consultando || app.avisoConexion !== ""
                text: app.avisoConexion !== "" && !app.consultando ? app.avisoConexion : "⏳ Consultando Sygemat…"
                tam: 12
                color: app.avisoConexion !== "" && !app.consultando ? t.amberInk : t.muted
            }
            Pildora {
                visible: app.datos.esSupervisor
                text: "⚙ Configurar"
                ayuda: "Abre la configuración de Venta Rápida en Sygemat"
                onClicked: app.pedirConfigurar()
            }

            Item { Layout.fillWidth: true }

            // --- barra de totales ---
            RowLayout {
                Layout.fillWidth: true
                spacing: 18
                RowLayout {
                    spacing: 6
                    Etq { text: "👤"; tam: 13 }
                    Etq { text: L.nombreClienteActual(app.venta); tam: 13; negrita: true; color: t.ink2; elide: Text.ElideRight; Layout.maximumWidth: 260 }
                }
                Chip {
                    visible: app.ventaTest
                    texto: "🧪 TEST"
                    colorTexto: t.amberInk
                    colorFondo: t.amberBg
                }
                Item { Layout.fillWidth: true }
                Chip {
                    visible: app.listaPrecioSeleccionada !== null && (app.datos.listasPrecio || []).length > 0
                    texto: "🏷 " + L.nombreLista(app.datos, app.listaPrecioSeleccionada)
                    ayuda: "Lista de precios"
                    readonly property bool cambiada: app.listaPrecioSeleccionada !== app.datos.listaPrecioDefault
                    colorTexto: cambiada ? t.white : t.brandInk
                    colorFondo: cambiada ? t.brand : t.brandSoft
                    colorBorde: cambiada ? t.brand : t.brandTint
                }
                Chip {
                    visible: raiz.fp !== null
                    texto: raiz.fp ? "💳 " + raiz.fp.nombre + L.detalleFormaPagoChip(raiz.fp) : ""
                    colorTexto: t.blueInk
                    colorFondo: t.blueSoft
                }
                Etq {
                    textFormat: Text.RichText
                    text: "<b>" + L.formatCantidad(app.cantTotal) + "</b> " + (app.cantTotal === 1 ? "ítem" : "ítems")
                    tam: 13
                    color: t.muted
                }
                RowLayout {
                    spacing: 8
                    Etq { text: "TOTAL"; tam: 11; color: t.muted }
                    Etq { text: L.money(app.tot.total); tam: 18; negrita: true; color: t.brand2 }
                }
            }
        }

        PasosBarra {
            visible: app.paso !== "confirmacion" && !app.bloqueada && !app.cargando
            Layout.topMargin: 10
            Layout.bottomMargin: 14
            app: raiz.app
        }
        Item { visible: !(app.paso !== "confirmacion" && !app.bloqueada && !app.cargando); Layout.preferredHeight: 10 }
    }
}
