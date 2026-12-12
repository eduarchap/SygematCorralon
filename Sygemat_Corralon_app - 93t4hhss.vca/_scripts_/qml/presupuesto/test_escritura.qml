import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts

// Prueba 2.0 (v2): escribir FCH_VAL desde QML a traves del formulario contenedor.
// QML -> setVar(ACCION, NUE_FCH_VAL) -> parentDataView().startTimer ->
// contenedor QTIM: lee vars, pone ACCION = "" en el QML, modificarcampo, aceptar/cancelar.
// El QML para el timer del contenedor cuando ve ACCION vacia (ya procesada).
// Fechas: Velneo las entrega como medianoche UTC; se leen con partes UTC y se
// escriben a mediodia UTC para que GMT-3 no corra el dia.
Rectangle {
    id: root
    width: 760; height: 560
    color: "#eef1f6"
    property string salida: ""
    property string valorAntes: ""
    property int intentos: 0

    function log(s) { salida += s + "\n" }
    function f(formula) {
        try { var v = theRoot.calcFormulaVelneo(formula); return (v === undefined || v === null) ? "" : v }
        catch (e) { return "ERROR " + e }
    }
    function dos(n) { return (n < 10 ? "0" : "") + n }
    function fechaTxt(v) {
        if (!v || !(v instanceof Date) || isNaN(v.getTime()) || v.getUTCFullYear() < 1900) return "(vacía)"
        return dos(v.getUTCDate()) + "/" + dos(v.getUTCMonth() + 1) + "/" + v.getUTCFullYear()
    }
    function fechaVelneo(a, m, d) { return new Date(Date.UTC(a, m - 1, d, 12, 0, 0)) }
    function leerValidez() { return fechaTxt(f("#FCH_VAL")) }

    function contenedor() {
        try { return theRoot.dataView().parentDataView() } catch (e) { return null }
    }

    function enviar(accion) {
        var d = fechaVelneo(anio.value, mes.value, dia.value)
        log("\n> " + accion + " con validez " + fechaTxt(d))
        try { theRoot.setVar("NUE_FCH_VAL", d) } catch (e) { log("  setVar NUE_FCH_VAL ERROR " + e) }
        try { theRoot.setVar("ACCION", accion) } catch (e) { log("  setVar ACCION ERROR " + e) }
        valorAntes = leerValidez()
        var c = contenedor()
        if (c && c.startTimer) { c.startTimer(100); intentos = 0; espera.restart(); log("  aviso al contenedor OK") }
        else log("  ERROR: sin contenedor para avisar")
    }

    Timer {   // espera a que el contenedor procese (ACCION vuelve a "") y para su timer
        id: espera
        interval: 150; repeat: true
        onTriggered: {
            intentos++
            var pendiente = ""
            try { pendiente = theRoot.varToString("ACCION") } catch (e) { pendiente = "?" }
            if (pendiente === "" || intentos > 30) {
                stop()
                var c = contenedor()
                try { if (c) c.stopTimer() } catch (e) { log("  stopTimer ERROR " + e) }
                var ahora = leerValidez()
                lblValidez.text = ahora
                log("  procesado en ~" + (intentos * 150) + " ms" + (intentos > 30 ? " (TIMEOUT)" : "")
                    + " · #FCH_VAL antes " + valorAntes + " / ahora " + ahora
                    + (ahora !== valorAntes ? "  -> CAMBIÓ" : "  -> igual"))
            }
        }
    }

    Component.onCompleted: {
        var v = f("#FCH_VAL")
        log("Presupuesto " + f("#NUM_PRE") + "  ·  validez actual " + fechaTxt(v) + "  (crudo: " + v + ")")
        var ok = (v instanceof Date && v.getUTCFullYear() > 1900)
        var base = ok ? v : new Date()
        dia.value = ok ? base.getUTCDate() : base.getDate()
        mes.value = (ok ? base.getUTCMonth() : base.getMonth()) + 1
        anio.value = ok ? base.getUTCFullYear() : base.getFullYear()
        lblValidez.text = leerValidez()
    }

    ColumnLayout {
        anchors.fill: parent; anchors.margins: 16; spacing: 10
        Label { text: "Prueba 2.0 (v2) · Escribir la fecha de validez"; font.pixelSize: 20; font.bold: true; color: "#1f3a5f" }
        RowLayout {
            spacing: 8
            Label { text: "Validez en la ficha:"; color: "#6b7686" }
            Label { id: lblValidez; font.bold: true; font.pixelSize: 16 }
        }
        RowLayout {
            spacing: 8
            Label { text: "Nueva validez:" }
            SpinBox { id: dia; from: 1; to: 31; editable: true }
            Label { text: "/" }
            SpinBox { id: mes; from: 1; to: 12; editable: true }
            Label { text: "/" }
            SpinBox { id: anio; from: 2020; to: 2035; editable: true }
            Button { text: "+7 días"; onClicked: { var d = new Date(Date.UTC(anio.value, mes.value - 1, dia.value + 7, 12)); dia.value = d.getUTCDate(); mes.value = d.getUTCMonth() + 1; anio.value = d.getUTCFullYear() } }
        }
        RowLayout {
            spacing: 8
            Button { text: "1 · Aplicar (sin grabar)"; onClicked: enviar("APLICAR") }
            Button { text: "2 · Grabar y cerrar"; highlighted: true; onClicked: enviar("GRABAR") }
            Button { text: "3 · Cancelar"; onClicked: enviar("CANCELAR") }
        }
        ScrollView {
            Layout.fillWidth: true; Layout.fillHeight: true
            TextArea { id: ta; readOnly: true; selectByMouse: true; text: root.salida; font.family: "Consolas"; font.pixelSize: 12 }
        }
        RowLayout {
            Button { text: "Copiar todo"; onClicked: { ta.selectAll(); ta.copy(); ta.deselect() } }
            Item { Layout.fillWidth: true }
            Label { text: "Probá con un presupuesto de prueba"; color: "#b0453a" }
        }
    }
}
