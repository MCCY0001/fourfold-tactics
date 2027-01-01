extends SceneTree
## Produce the offline library from the same constants as the shipped game.
const Cards = preload("res://data/cards.gd")
const Heroes = preload("res://data/heroes.gd")


func _init():
	var cards = Cards.CARDS.duplicate(true)
	var search_words = Cards.search_words()
	for slot in Cards.FOLIO.size():
		var k = Cards.FOLIO[slot]
		cards[k].slot = slot
		var alt = Cards.TALE_ART.find(k)
		if alt >= 0: cards[k].story_slot = Cards.FOLIO.size()+alt
		cards[k].badge = Cards.insignia(k)
		cards[k].unit_type = Cards.unit_type(k)
		cards[k].caption = Cards.type_line(k)
		cards[k].terms = Cards.CARD_KEYWORDS.get(k, [])
		cards[k].labels = Cards.NOTE_LABELS.get(k, {})
		cards[k].notes = {}
		for term in cards[k].terms:
			cards[k].notes[term] = Cards.meaning(term, cards[k].labels[term])
		cards[k].search_terms = search_words.filter(func(word): return Cards.describes(k, word))
		cards[k].segments = Cards.mechanic(k).split("**")
		cards[k].full_rule = Cards.full_rule(k)
		cards[k].desc = Cards.rule_text(k)
	var decks = Cards.DECKS.duplicate(true)
	for i in decks.size():
		decks[i].race = Cards.deck_race(i)
	print("CATALOGUE ", JSON.stringify([cards, decks, [[]] + Cards.GROUPS, Heroes.ALL, Cards.KEYWORDS, Cards.CATEGORIES, Cards.RANKS]))
	quit()
