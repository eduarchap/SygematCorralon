import QtQuick
import QtQuick.Controls.Basic

// Prueba 2: como lee el QML la ficha en curso (solo lectura)
Rectangle {
    id: root
    width: 760; height: 560
    color: "#f4f6f9"
    property string salida: ""

    function log(s) { salida += s + "\n" }
    function probar(nombre, fn) {
        try { var r = fn(); log(nombre + " = [" + r + "]  (" + typeof r + ")") }
        catch (e) { log(nombre + ": ERROR " + e) }
    }
    function miembros(nombre, o) {
        try {
            var l = []
            for (var k in o) l.push(k)
            log(nombre + ": " + l.join(", "))
        } catch (e) { log(nombre + ": ERROR " + e) }
    }

    Component.onCompleted: {
        log("== A: calcFormulaVelneo ==")
        probar("#NUM_PRE", function() { return theRoot.calcFormulaVelneo("#NUM_PRE") })
        probar("#ID", function() { return theRoot.calcFormulaVelneo("#ID") })
        probar("#FCH", function() { return theRoot.calcFormulaVelneo("#FCH") })
        probar("#CLT.NOM_FIS", function() { return theRoot.calcFormulaVelneo("#CLT.NOM_FIS") })
        probar("#TOT_PRE", function() { return theRoot.calcFormulaVelneo("#TOT_PRE") })
        probar("1+2", function() { return theRoot.calcFormulaVelneo("1+2") })

        log("\n== B: content / objectInfo / tipos ==")
        probar("content()", function() { return theRoot.content() })
        probar("content (prop)", function() { return theRoot.content })
        probar("objectInfo()", function() { return JSON.stringify(theRoot.objectInfo()) })
        probar("inputType()", function() { return theRoot.inputType() })
        probar("outputType()", function() { return theRoot.outputType() })
        probar("objectType()", function() { return theRoot.objectType() })
        probar("viewType()", function() { return theRoot.viewType() })
        probar("listSize()", function() { return theRoot.listSize() })
        probar("listPos()", function() { return theRoot.listPos() })

        log("\n== C: dataView() ==")
        var dv = null
        try { dv = theRoot.dataView(); log("dataView: " + dv) } catch (e) { log("dataView: ERROR " + e) }
        if (dv) {
            miembros("miembros dataView", dv)
            probar("dv.getRegister()", function() { return dv.getRegister() })
            probar("dv.register()", function() { return dv.register() })
        }

        log("\n== D: propiedades de contexto ==")
        probar("typeof NUM_PRE", function() { return typeof NUM_PRE })
        probar("typeof model", function() { return typeof model })
        probar("typeof theModel", function() { return typeof theModel })
        probar("typeof VRegister", function() { return typeof VRegister })
        probar("typeof VQuery", function() { return typeof VQuery })
        probar("typeof theRegisterOut", function() { return typeof theRegisterOut })
        probar("typeof lineas", function() { return typeof lineas })
    }

    Column {
        anchors.fill: parent; anchors.margins: 16; spacing: 10
        Label { text: "Prueba QML 2 · ¿Cómo leo la ficha?"; font.pixelSize: 20; font.bold: true }
        ScrollView {
            width: parent.width; height: parent.height - 100
            TextArea { id: ta; readOnly: true; selectByMouse: true; text: root.salida; font.family: "Consolas"; font.pixelSize: 12 }
        }
        Row {
            spacing: 10
            Button { text: "Copiar todo"; onClicked: { ta.selectAll(); ta.copy(); ta.deselect() } }
            Button { text: "Cerrar"; onClicked: theRoot.closeForm() }
        }
    }
}
