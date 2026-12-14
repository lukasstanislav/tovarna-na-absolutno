class_name GameRules
extends Resource
## All balancing data a World needs, bundled so the constructor stays short.

@export var faith: FaithRules
@export var person: PersonRules
@export var market: MarketRules
@export var economy: EconomyRules
@export var day: DayRules
@export var cult: CultRules


## Missing parts get neutral defaults, so tests set only what they need.
static func create(p_faith: FaithRules = null, p_person: PersonRules = null,
		p_market: MarketRules = null, p_economy: EconomyRules = null,
		p_day: DayRules = null, p_cult: CultRules = null) -> GameRules:
	var rules: GameRules = GameRules.new()
	rules.faith = p_faith if p_faith != null else FaithRules.new()
	rules.person = p_person if p_person != null else PersonRules.new()
	rules.market = p_market if p_market != null else MarketRules.new()
	rules.economy = p_economy if p_economy != null else EconomyRules.new()
	rules.day = p_day if p_day != null else DayRules.new()
	rules.cult = p_cult if p_cult != null else CultRules.new()
	return rules
