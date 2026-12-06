extends RefCounted
## Paleta de colores compartida para los sprites pixel a mano.
## Cada letra del SPRITE de un personaje se traduce aquí a un Color.

const COLORS := {
	"h": Color("#a96635"), # sombrero / marrón
	"y": Color("#efcc73"), # amarillo / paja / sandalias
	"r": Color("#d64e40"), # rojo / faja
	"s": Color("#efb786"), # piel
	"k": Color("#19282d"), # negro / contorno / pelo
	"b": Color("#3b77a0"), # azul / pantalones
	"w": Color("#f5e4bf"), # blanco / cinturón
	"g": Color("#68b678"), # pelo verde (claro)
	"G": Color("#326e57"), # ropa verde (oscuro)
	"p": Color("#ca8364"), # cicatriz / sombra de piel
	"t": Color("#d5dbbe"), # espada / tela
}


static func color(key: String, alpha: float = 1.0) -> Color:
	var c: Color = COLORS[key]
	c.a = alpha
	return c
