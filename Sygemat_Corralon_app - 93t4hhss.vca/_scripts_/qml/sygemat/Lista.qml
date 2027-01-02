import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Layouts
import "Tema.js" as T

// Libreria Sygemat QML (Velneo 38, programada con el MCP de la 38). No editar en el banco a mano:
// la fuente es Velneo38-analisis/qml/sygemat/. Ver protocolo «Pantallas QML (v38 + MCP 38)».
// QComboBox: blanco, borde gris-30, radio 5, flecha ABA.png; lista con borde naranja
// Lista desplegable con busqueda: se puede escribir y el desplegable filtra (sin importar mayusculas ni tildes)
Item {
    property bool bloqueado: false   // la pantalla lo enlaza a su estado (solo lectura / ocupado)
    id: lst
    property var modelo
    property bool cambiado: false
    property bool valido: true
    property string rolCod: "cod"         // rol del modelo con el codigo (por defecto cod)
    property string rolNom: "nom"         // rol del modelo con el texto (por defecto nom)
    property string rolExtra: ""          // rol adicional a exponer en 'extra'
    property var deshabilitar: null       // function(cod) -> bool
    property string textoSinLista: ""     // lo que se muestra si el valor actual no esta en la lista
    property string pendiente: ""
    property bool tocado: false           // el usuario eligio algo a mano
    property bool anchoPorTexto: false    // implicitWidth = texto completo + flecha
    property int sel: -1                  // indice elegido en 'filas'
    property int hi: -1                   // indice resaltado en la lista filtrada
    property bool escrito: false          // el usuario tecleo algo y todavia no confirmo
    readonly property bool hayFila: sel >= 0 && sel < filas.count && filas.objectAt(sel) !== null
    readonly property string valor: hayFila ? filas.objectAt(sel).c : ""
    readonly property var extra: hayFila ? filas.objectAt(sel).x : ""
    readonly property string textoActual: hayFila ? filas.objectAt(sel).n : textoSinLista
    implicitWidth: anchoPorTexto ? Math.max(160, Math.ceil(medida.advanceWidth) + ed.leftPadding + ed.rightPadding + 10) : 160
    implicitHeight: 32
    TextMetrics { id: medida; font: ed.font; text: lst.textoActual }

    Instantiator {
        id: filas
        model: lst.modelo
        delegate: QtObject {
            readonly property string c: "" + model[lst.rolCod]
            readonly property string n: "" + model[lst.rolNom]
            readonly property var x: lst.rolExtra !== "" ? model[lst.rolExtra] : ""
        }
        onCountChanged: lst.resincronizar()
    }
    ListModel { id: vis }
    function norm(t) { return ("" + t).normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase() }
    function filtrar(txt) {
        vis.clear()
        var q = norm(txt)
        for (var i = 0; i < filas.count; i++) {
            var o = filas.objectAt(i)
            if (!o) continue
            if (q === "" || norm(o.n).indexOf(q) >= 0)
                vis.append({ idx: i, nom: o.n, dis: !!(deshabilitar && deshabilitar(o.c)) })
        }
        hi = vis.count > 0 ? 0 : -1
        if (q === "") for (var j = 0; j < vis.count; j++) if (vis.get(j).idx === sel) { hi = j; break }
    }
    function confirmar(j) {
        if (j < 0 || j >= vis.count) return
        var r = vis.get(j)
        if (r.dis) return
        sel = r.idx; tocado = true; escrito = false
        pop.close()
        ed.text = textoActual
        ed.selectAll()
    }
    function elegir(cod) {
        pendiente = "" + cod
        tocado = false
        for (var i = 0; i < filas.count; i++) {
            var o = filas.objectAt(i)
            if (o && o.c === pendiente) { sel = i; return }
        }
        sel = -1
    }
    function resincronizar() { if (!tocado && pendiente !== "") Qt.callLater(function() { if (!lst.tocado) lst.elegir(lst.pendiente) }) }
    function abrirTodo() { filtrar(""); pop.open() }

    TextField {
        id: ed
        anchors.fill: parent
        enabled: lst.enabled && !lst.bloqueado
        leftPadding: 7; rightPadding: 36
        font.pixelSize: 14
        color: enabled ? T.textoEdit : T.textoRO
        selectByMouse: true
        Binding on text { when: !ed.activeFocus; value: lst.textoActual }
        onActiveFocusChanged: {
            // Solo se despliega si el foco lo trajo el usuario (clic / Tab). Cuando el campo se deshabilita mientras
            // el contenedor trabaja y vuelve a habilitarse, Qt le devuelve el foco con OtherFocusReason: sin este
            // filtro la lista se abria sola despues de cada accion (prueba de la linea en vClient, 3/12/2026).
            if (activeFocus) {
                lst.escrito = false
                if (focusReason === Qt.MouseFocusReason || focusReason === Qt.TabFocusReason || focusReason === Qt.BacktabFocusReason)
                    lst.abrirTodo()
                selectAll()
            }
            else {
                if (lst.escrito && lst.hi >= 0) lst.confirmar(lst.hi)
                pop.close(); lst.escrito = false
                text = lst.textoActual
            }
        }
        onTextEdited: { lst.escrito = true; lst.filtrar(text); if (!pop.opened) pop.open() }
        Keys.onDownPressed: { if (!pop.opened) lst.abrirTodo(); else if (lst.hi < vis.count - 1) lst.hi++ }
        Keys.onUpPressed: { if (lst.hi > 0) lst.hi-- }
        Keys.onReturnPressed: { if (pop.opened) lst.confirmar(lst.hi) }
        Keys.onEnterPressed: { if (pop.opened) lst.confirmar(lst.hi) }
        Keys.onEscapePressed: function(e) {
            if (pop.opened) { pop.close(); lst.escrito = false; text = lst.textoActual; selectAll(); e.accepted = true }
        }
        background: Rectangle {
            radius: 5
            color: ed.enabled ? T.blanco : T.bgn2
            border.width: 1
            border.color: !lst.valido ? T.peligro : (ed.activeFocus || pop.visible ? T.foco : T.borde)
        }
    }
    Flecha {
        x: lst.width - width - 16; anchors.verticalCenter: parent.verticalCenter
        opacity: ed.enabled ? 1 : 0.4
        MouseArea {
            anchors.fill: parent; anchors.margins: -10; enabled: ed.enabled
            onClicked: { if (pop.opened) pop.close(); else { ed.forceActiveFocus(); lst.abrirTodo() } }
        }
    }
    Popup {
        id: pop
        y: lst.height + 2; width: lst.width; padding: 1
        height: Math.max(40, Math.min(lv.contentHeight + 2, 240))
        focus: false
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        background: Rectangle { radius: 5; color: T.blanco; border.color: T.foco; border.width: 1 }
        contentItem: ListView {
            id: lv
            clip: true; model: vis; currentIndex: lst.hi; highlightMoveDuration: 0
            ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
            delegate: ItemDelegate {
                width: lv.width; height: 32
                enabled: !model.dis
                highlighted: lst.hi === index
                contentItem: Label { text: model.nom; leftPadding: 6; color: parent.enabled ? T.textoEdit : T.suave
                                     verticalAlignment: Text.AlignVCenter; elide: Text.ElideRight; font.pixelSize: 14
                                     font.bold: model.idx === lst.sel }
                background: Rectangle { color: highlighted ? T.azul40 : (hovered ? T.bgn2 : T.blanco) }
                onClicked: lst.confirmar(index)
                onHoveredChanged: if (hovered) lst.hi = index
            }
            Label { anchors.centerIn: parent; visible: vis.count === 0; text: "Sin coincidencias"; color: T.suave }
        }
    }
}
