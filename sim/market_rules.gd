class_name MarketRules
extends Resource
## Balancing values for the goods market. Edited in data/market_rules.tres.
##
## Price = base_price * exp(-glut / glut_scale). The market absorbs
## absorption_rate of the glut per second, so steady production p leaves a
## glut of p / absorption_rate. Money per second then peaks at
## p = absorption_rate * glut_scale and falls beyond it: overproduction.

@export var base_price: float = 0.0
## Glut at which the price has fallen to about 37 % (1/e) of base.
@export var glut_scale: float = 1.0
## Share of the glut the market absorbs per second.
@export var absorption_rate: float = 0.0
