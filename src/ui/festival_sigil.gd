extends RefCounted
const Hex=preload("res://data/festival_hex.gd")
const Art=preload("res://src/ui/festival_art.gd")

static func draw(h,id,p,size,tint=Color.WHITE):
	Art.draw(h,id,p,size,tint)
