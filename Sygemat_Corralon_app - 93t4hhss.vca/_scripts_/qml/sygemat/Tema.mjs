// Tokens Sygemat (tema.txt + css.txt de la app). Velneo 38 + MCP 38.
// Modulo ES (.mjs): QML lo comparte entre pantallas; el MCP 38 rechaza '.pragma library' en .js.
// Uso: import "../sygemat/Tema.mjs" as T   ->   color: T.fondo

export const fondo = "#e7eaef"   // $color-BGN3: fondo del formulario
export const blanco = "#ffffff"   // $bgnivel1: campos, pestana elegida, rejilla
export const bgn2 = "#f4f7fa"   // $bgnivel2: campos deshabilitados / totales
export const barra = "#cbd0d8"   // $grisppal30: barra de botones
export const borde = "#cbd0d8"   // $grisppal30: borde de QLineEdit / QComboBox / botones
export const linea = "#e8eef4"   // $grisppal20: linea de la cabecera de rejilla
export const resalto = "#dfdfdf"   // $color-gris-resalto: barra de scroll
export const texto = "#3a3c3e"   // $color-gris-100: QLabel, rejilla
export const textoEdit = "#3f3f3f"   // texto de QLineEdit / QComboBox
export const textoRO = "#5e6162"   // $grisppal80: campo deshabilitado
export const suave = "#838990"   // $grisppal40: cabecera de rejilla, pestanas
export const negro = "#000000"
export const foco = "#f07f46"   // $color-naranja-principal: borde con foco
export const naranja = "#ef5526"   // $naranjappal100
export const naranja80 = "#ef6933"   // hover de Eliminar / Salir
export const azul40 = "#c2dbff"   // hover de Grabar, item de QMenu
export const amarillo = "#ffc700"   // hover de Analizar
export const verdeBoton = "#0ac862"   // hover de Confirmar
export const filaElegida = "#ddeeff"   // QTableView::item:selected
export const filaHover = "#eef5fd"   // fila bajo el raton (mas suave que la elegida)
export const peligro = "#ce220b"
export const alerta = "#b58900"

// medidas (css.txt): campos 32 / radio 5, botones 40 / radio 20, fuente Arial 14
export const altoCampo = 32
export const radioCampo = 5
export const altoBoton = 40
export const radioBoton = 20
export const fuente = 14
export const anchoCabVert = 21   // cabecera vertical de la rejilla
// tamano minimo de diseno de una ventana: 1260 x 800 (pantalla 1280x960 menos barra de Windows); responsive hacia arriba
export const anchoMinimo = 1260
export const altoMinimo = 800
