extends PanelContainer
## Shows offers from other nations, one at a time.

@export var negotiations: Negotiations
@export var commands: Commands
@export var offer_label: Label
@export var accept_button: Button
@export var refuse_button: Button

func _ready() -> void:
	negotiations.local_offers_changed.connect(_update)
	accept_button.pressed.connect(_answer.bind(true))
	refuse_button.pressed.connect(_answer.bind(false))
	_update()

func _update() -> void:
	visible = not negotiations.local_offers.is_empty()
	if visible:
		offer_label.text = _describe(negotiations.local_offers[0])
		offset_bottom = offset_top # Shrink back to fit

func _answer(is_accepted: bool) -> void:
	commands.request_answer(negotiations.local_offers[0], is_accepted)

func _describe(offer: Offer) -> String:
	if offer.kind == Offer.Kind.ALLIANCE:
		return "%s offers an alliance" % offer.from.display_name
	var lines := PackedStringArray(["%s offers peace" % offer.from.display_name])
	if not offer.given.is_empty():
		lines.append("You get: %s" % _join(offer.given))
	if not offer.demanded.is_empty():
		lines.append("You give: %s" % _join(offer.demanded))
	if lines.size() == 1:
		lines.append("Everyone keeps what they hold")
	return "\n".join(lines)

func _join(cities: Array[City]) -> String:
	return ", ".join(cities.map(func(city: City): return city.display_name))
