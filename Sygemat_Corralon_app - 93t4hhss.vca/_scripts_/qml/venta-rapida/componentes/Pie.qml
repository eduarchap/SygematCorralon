import QtQuick
import QtQuick.Layouts
import "../logica.js" as L

// .vr-foot: botones de navegación según el paso.
Rectangle {
    id: raiz
    property var app
    Tema { id: t }
    color: t.white
    implicitHeight: fila.implicitHeight + 20
    Rectangle { anchors.top: parent.top; width: parent.width; height: 1; color: t.line }

    RowLayout {
        id: fila
        x: 22
        y: 10
        width: raiz.width - 44
        spacing: 10

        // Paso Cliente
        Item { visible: app.paso === "cliente"; Layout.fillWidth: true }
        Boton {
            visible: app.paso === "cliente"
            text: "Cargar artículos →"
            grande: true
            enabled: app.puedeContinuarCliente
            onClicked: app.irAArticulos()
        }
        // Paso Artículos ("Revisar carrito" está en el panel del carrito)
        Boton {
            visible: app.paso === "articulos"
            text: "← Cliente"
            variante: "ghost"
            onClicked: app.irAPaso("cliente")
        }
        Item { visible: app.paso === "articulos"; Layout.fillWidth: true }
        // Paso Carrito
        Boton {
            visible: app.paso === "carrito"
            text: "← Seguir agregando"
            variante: "ghost"
            onClicked: app.irAArticulos()
        }
        Item { visible: app.paso === "carrito"; Layout.fillWidth: true }
        Chip {
            visible: app.paso === "carrito" && app.datos.imprimeRemito
            texto: "🖨 Remito automático al cobrar"
            ayuda: "Al finalizar la venta se cobra todo y el remito por el total se imprime apenas termina el cobro. \"Pasar a CAJA\" no imprime remito."
            tam: 11
            colorTexto: t.muted
            colorFondo: t.line3
            colorBorde: t.line
        }
        Boton {
            visible: app.paso === "carrito"
            text: "🧾 Pasar a CAJA"
            grande: true
            enabled: app.puedeFinalizar
            onClicked: app.confirmarVenta(true)
        }
        Boton {
            visible: app.paso === "carrito"
            text: "✅ Finalizar venta"
            variante: "go"
            grande: true
            enabled: app.puedeFinalizar
            onClicked: app.confirmarVenta(false)
        }
    }
}
