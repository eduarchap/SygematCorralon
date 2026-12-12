import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T
// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Pie de un dialogo: linea gris y, debajo, la botonera en fila (los hijos van a la fila: LineaEstado, Pildora, etc.).
// Margenes de Analizar por defecto; Linea y PlazoPago pasan los suyos. separacion = espacio sobre la linea.
ColumnLayout {
    property int margenIzq: 30
    property int margenDer: 30
    property int margenSup: 10
    property int margenInf: 10
    property int separacion: 0
    default property alias botonera: fila.data
    Layout.fillWidth: true
    spacing: 0
    Rectangle { Layout.fillWidth: true; height: 1; color: T.linea; Layout.topMargin: parent.separacion }
    RowLayout {
        id: fila
        Layout.fillWidth: true
        Layout.leftMargin: parent.margenIzq; Layout.rightMargin: parent.margenDer
        Layout.topMargin: parent.margenSup; Layout.bottomMargin: parent.margenInf
        spacing: 10
    }
}
