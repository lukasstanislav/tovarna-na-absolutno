class_name EconomyRules
extends Resource
## Money: start, wages, hiring, what happens when it runs out.
## Edited in data/economy_rules.tres. Building costs live on building types.

@export var start_money: float = 0.0
## Paid every second to everyone who still works for MEAS.
@export var wage_per_second: float = 0.0
@export var hire_cost: float = 0.0
## Wage multipliers by role. A foreman also gets a bonus for every other
## worker in their team, as a share of the base wage.
@export var gendarme_wage_multiplier: float = 1.0
@export var foreman_wage_multiplier: float = 1.0
@export var foreman_bonus_per_worker: float = 0.0
## While wages cannot be paid, one person leaves this often.
@export var leave_interval_seconds: float = 1.0
