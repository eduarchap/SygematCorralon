import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// Total del pie (QDoubleSpinBox 155 px): etiqueta arriba a la derecha, valor alineado a la derecha
ColumnLayout {
    property string etiqueta
    property string valor
    property bool fuerte: false
    spacing: 4
    Layout.preferredWidth: 155; Layout.minimumWidth: 118; Layout.fillWidth: false
    Label { text: etiqueta; color: T.texto; Layout.alignment: Qt.AlignRight; Layout.rightMargin: 4 }
    Lectura { texto: valor; fuerte: parent.fuerte; alinear: Text.AlignRight; Layout.fillWidth: true }
}
