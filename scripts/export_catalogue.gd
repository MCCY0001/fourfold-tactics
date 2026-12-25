extends SceneTree
## Produce the offline library from the same constants as the shipped game.
const Cards = preload("res://data/cards.gd")
const Heroes = preload("res://data/heroes.gd")


func _init():
	var cards = Cards.CARDS.duplicate(true)
	var search_words = Cards.KEYWORDS.keys() + Cards.REFERENCE.keys() + Cards.SHADOW_ALIASES
	for slot in Cards.FOLIO.size():
		var k = Cards.FOLIO[slot]
		cards[k].slot = slot
		cards[k].badge = Cards.insignia(k)
		cards[k].terms = Cards.CARD_KEYWORDS.get(k, [])
		cards[k].search_terms = search_words.filter(func(word): return Cards.describes(k, word))
		cards[k].segments = cards[k].desc.split("**")
		cards[k].desc = Cards.rule_text(k)
	print("CATALOGUE ", JSON.stringify([cards, Cards.DECKS, [[]] + Cards.GROUPS, Heroes.ALL, Cards.KEYWORDS]))
	quit()
