class_name Market
extends RefCounted
## One product, one price curve. Everything produced is sold at once at the
## current price and adds to the glut, which the market slowly absorbs.

var rules: MarketRules
## Everything earned so far. The money itself lives in World.
var income_total: float = 0.0
## Unabsorbed goods on the market. Drives the price down.
var glut: float = 0.0
var total_sold: float = 0.0
## Goods per second sold in the last step, for display.
var sales_rate: float = 0.0


func _init(p_rules: MarketRules) -> void:
	rules = p_rules


func price() -> float:
	return rules.base_price * exp(-glut / rules.glut_scale)


## Sells `goods` and returns what they earned.
func step(goods: float, delta: float) -> float:
	var earned: float = goods * price()
	income_total += earned
	total_sold += goods
	glut += goods
	glut -= glut * rules.absorption_rate * delta
	sales_rate = goods / delta if delta > 0.0 else 0.0
	return earned
