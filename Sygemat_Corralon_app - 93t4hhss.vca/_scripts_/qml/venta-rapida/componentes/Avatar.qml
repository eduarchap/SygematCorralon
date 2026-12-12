import QtQuick
import "../logica.js" as L

// Círculo con las iniciales del cliente (.av).
Rectangle {
    property string nombre: ""
    Tema { id: t }
    implicitWidth: 32
    implicitHeight: 32
    radius: width / 2
    color: t.brandTint
    Etq {
        anchors.centerIn: parent
        tam: 12
        negrita: true
        color: t.white
        text: L.iniciales(nombre)
    }
}
