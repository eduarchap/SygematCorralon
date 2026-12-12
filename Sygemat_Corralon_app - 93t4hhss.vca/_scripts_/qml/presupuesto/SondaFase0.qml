import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Sonda Fase 0 (v38 + MCP 38). No escribe nada: solo informa en pantalla.
// 1) ¿Se puede usar una librería QML compartida del banco (qml/sygemat/)?
//    a) Loader con ruta relativa  b) Qt.createComponent  c) import "../sygemat" (archivo aparte: SondaImport.qml)
// 2) ¿Resuelve vClient las imágenes image://velneo (dibujo e icono de tabla estática)?
// 3) ¿Llega la ruta del cache del cliente (iconos del CSS)?
Rectangle {
    id: root
    width: 1100; height: 720
    color: "#e7eaef"

    function f(x) { try { var v = theRoot.calcFormulaVelneo(x); return v === undefined || v === null ? "" : "" + v } catch (e) { return "ERR " + e } }
    property string base: Qt.resolvedUrl(".")
    property string cache: f("sysCacheClientPath")
    function ico(n) { var c = cache.split("\\").join("/").replace(/\/+$/, ""); return (c.charAt(0) === "/" ? "file://" : "file:///") + c + "/" + n + ".png" }
    property string compEstado: ""
    Component.onCompleted: {
        var c = Qt.createComponent("../sygemat/SondaBoton.qml")
        compEstado = c.status === Component.Ready ? "Ready" : (c.status === Component.Error ? "Error: " + c.errorString() : "status " + c.status)
    }

    // Imágenes a probar: [etiqueta, url]
    property var imagenes: [
        ["D app BUS (dibujo)",            "image://velneo/D/93t4hhss.vca/BUS"],
        ["D app CIR_VER (dibujo)",        "image://velneo/D/93t4hhss.vca/CIR_VER"],
        ["I app SEM_REP_SUS_DIS/2",       "image://velneo/I/93t4hhss.vca/SEM_REP_SUS_DIS/2"],
        ["I dat SEM_REP_SUS_DIS/2",       "image://velneo/I/93t4hhsr.vcd/SEM_REP_SUS_DIS/2"],
        ["I dat EST_PED_LIN/C",           "image://velneo/I/93t4hhsr.vcd/EST_PED_LIN/C"],
        ["Cache CSS: ADD.png",            ico("ADD")],
        ["Cache CSS: SUP.png",            ico("SUP")]
    ]

    ScrollView {
        anchors.fill: parent; anchors.margins: 20
        ColumnLayout {
            spacing: 10
            Label { text: "Sonda Fase 0 — QML v38"; font.pixelSize: 24; font.underline: true; color: "#3a3c3e" }
            Label { text: "Base URL del QML: " + root.base; color: "#3a3c3e"; font.pixelSize: 14 }
            Label { text: "Cache del cliente: " + root.cache; color: "#3a3c3e"; font.pixelSize: 14 }

            Label { text: "1a) Loader '../sygemat/SondaBoton.qml' → " + ["Null", "Ready", "Loading", "Error"][ld.status]; font.bold: true; color: ld.status === Loader.Ready ? "#0a8a40" : "#ce220b" }
            Loader { id: ld; source: "../sygemat/SondaBoton.qml" }
            Label { text: "1b) Qt.createComponent → " + root.compEstado; font.bold: true; color: root.compEstado === "Ready" ? "#0a8a40" : "#ce220b" }
            Label { text: "1c) import \"../sygemat\" (SondaImport.qml) → " + ["Null", "Ready", "Loading", "Error"][ldImp.status]; font.bold: true; color: ldImp.status === Loader.Ready ? "#0a8a40" : "#ce220b" }
            Loader { id: ldImp; source: "SondaImport.qml" }

            Label { text: "2-3) Imágenes"; font.bold: true; color: "#3a3c3e" }
            Repeater {
                model: root.imagenes
                RowLayout {
                    spacing: 10
                    Rectangle { width: 40; height: 40; color: "white"; border.color: "#cbd0d8"
                        Image { id: im; anchors.centerIn: parent; width: 32; height: 32; fillMode: Image.PreserveAspectFit; source: modelData[1] } }
                    Label { text: modelData[0] + " → " + ["Null", "Ready", "Loading", "Error"][im.status] + "   " + modelData[1]
                            color: im.status === Image.Ready ? "#0a8a40" : "#ce220b"; font.pixelSize: 13 }
                }
            }
        }
    }
}
