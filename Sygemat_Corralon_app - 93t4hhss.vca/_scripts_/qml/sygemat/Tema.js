// Tokens Sygemat (tema.txt + css.txt de la app). Velneo 38 + MCP 38.
// JS comun SIN '.pragma library' (el MCP 38 la rechaza) y en .js (vClient no baja .mjs del banco).
// Uso: import "../sygemat/Tema.js" as T   ->   color: T.fondo

var fondo = "#e7eaef"   // $color-BGN3: fondo del formulario
var blanco = "#ffffff"   // $bgnivel1: campos, pestana elegida, rejilla
var bgn2 = "#f4f7fa"   // $bgnivel2: campos deshabilitados / totales
var barra = "#cbd0d8"   // $grisppal30: barra de botones
var borde = "#cbd0d8"   // $grisppal30: borde de QLineEdit / QComboBox / botones
var linea = "#e8eef4"   // $grisppal20: linea de la cabecera de rejilla
var resalto = "#dfdfdf"   // $color-gris-resalto: barra de scroll
var texto = "#3a3c3e"   // $color-gris-100: QLabel, rejilla
var textoEdit = "#3f3f3f"   // texto de QLineEdit / QComboBox
var textoRO = "#5e6162"   // $grisppal80: campo deshabilitado
var suave = "#838990"   // $grisppal40: cabecera de rejilla, pestanas
var negro = "#000000"
var foco = "#f07f46"   // $color-naranja-principal: borde con foco
var naranja = "#ef5526"   // $naranjappal100
var naranja80 = "#ef6933"   // hover de Eliminar / Salir
var azul40 = "#c2dbff"   // hover de Grabar, item de QMenu
var amarillo = "#ffc700"   // hover de Analizar
var verdeBoton = "#0ac862"   // hover de Confirmar
var filaElegida = "#ddeeff"   // QTableView::item:selected
var filaHover = "#eef5fd"   // fila bajo el raton (mas suave que la elegida)
var azulBoton = "#3b8dc3"   // $color-azul-boton-syg: Nuevo (BTN_ADD_SYG)
var azul100 = "#0078b2"   // $azulsecundario100: hover de Nuevo
var gris50 = "#bec5cd"   // $color-gris-50: hover y estado activo de Mas filtros
var gris60 = "#717579"   // $color-gris-60: texto de Mas filtros
var peligro = "#ce220b"
var alerta = "#b58900"

// medidas (css.txt): campos 32 / radio 5, botones 40 / radio 20, fuente Arial 14
var altoCampo = 32
var radioCampo = 5
var altoBoton = 40
var radioBoton = 20
var fuente = 14
var anchoCabVert = 21   // cabecera vertical de la rejilla
// area de CONTENIDO de una ventana vClient de 1260 x 800 (menu lateral 270 px + bordes, barra de pestanas 30, barra de estado ~25); no es la ventana. Responsive hacia arriba
var anchoMinimo = 980
var altoMinimo = 745
