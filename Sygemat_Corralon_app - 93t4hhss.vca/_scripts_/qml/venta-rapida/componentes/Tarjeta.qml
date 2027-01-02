import QtQuick
import QtQuick.Layouts

// .vr-card: fondo blanco, esquinas redondeadas y sombra suave. Los hijos van
// en una columna con el relleno indicado.
Rectangle {
    id: raiz
    default property alias contenido: col.data
    property int relleno: 22
    property alias espaciado: col.spacing
    Tema { id: t }
    color: t.white
    radius: 14
    implicitHeight: col.implicitHeight + relleno * 2

    // Sombra: un rectángulo corrido 2 px hacia abajo, detrás de la tarjeta.
    Rectangle {
        z: -1
        x: 0
        y: 2
        width: parent.width
        height: parent.height
        radius: parent.radius
        color: t.sombra
    }

    ColumnLayout {
        id: col
        x: raiz.relleno
        y: raiz.relleno
        width: raiz.width - raiz.relleno * 2
        height: raiz.height - raiz.relleno * 2
        spacing: 0
    }
}
