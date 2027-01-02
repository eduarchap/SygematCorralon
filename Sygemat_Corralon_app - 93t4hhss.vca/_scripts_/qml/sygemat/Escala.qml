import QtQuick

// Escala de la pantalla (Velneo 38, programada con el MCP de la 38). Fuente: Velneo38-analisis/qml/sygemat/.
// Uso: S.Escala { id: esc }  en la raiz de la pantalla; despues  height: esc.px(48),  font.pixelSize: esc.fuente.
//
// Que resuelve y que NO:
//  - vClient 38 es Qt 6: el escalado de Windows (100 %, 125 %, 150 %) ya lo aplica Qt, los px del QML son logicos.
//    Por eso NO se multiplica por el porcentaje de Windows (se veria doble).
//  - u sale de la altura real de la fuente del sistema (FontMetrics): 1 con la fuente por defecto, crece si el puesto
//    usa una fuente mas grande. Alturas, margenes y anchos minimos se expresan con px(n) = n * u.
//  - snap(v) alinea a pixel FISICO (Screen.devicePixelRatio): con 125 % / 150 % evita lineas y filas borrosas.
//  - fino es el grosor de una linea de 1 pixel fisico (1 / dpr).
//  - El area util en px logicos baja al subir el porcentaje (1280 x 960 fisicos al 125 % son 1024 x 768 logicos):
//    las pantallas se adaptan por ANCHO (columnas que se ocultan, layouts), no por escala.
Item {
    id: esc
    visible: false
    width: 0; height: 0

    readonly property real dpr: Screen.devicePixelRatio > 0 ? Screen.devicePixelRatio : 1
    readonly property real referencia: 16   // altura de la fuente por defecto de Windows en px logicos (Segoe UI 9 pt)
    readonly property real u: Math.max(1, Math.min(1.6, Math.round(fm.height / referencia * 20) / 20))

    FontMetrics { id: fm; font: Qt.application.font }

    function snap(v) { return Math.round(v * dpr) / dpr }
    function px(n) { return snap(n * u) }
    readonly property real fino: 1 / dpr
    readonly property real fuente: Math.round(14 * u)       // texto de rejilla y campos (T.fuente)
    readonly property real fuenteChica: Math.round(12 * u)  // cabeceras de rejilla, pie, etiquetas suaves
    readonly property real fuenteTitulo: Math.round(24 * u)
}
