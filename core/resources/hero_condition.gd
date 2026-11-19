class_name HeroCondition
extends Resource
## When a Hero weapon may be used. All conditions of a weapon must hold.

enum Kind { FIGHTING_BOSS, HP_BELOW, PRIMARY_IS, GOD_BUFFS_AT_LEAST }

@export var kind: Kind = Kind.FIGHTING_BOSS
## HP_BELOW: ratio (0.3 = 30%). GOD_BUFFS_AT_LEAST: count.
@export var value: float = 0.3
## PRIMARY_IS: attribute id. GOD_BUFFS_AT_LEAST: god id.
@export var id: StringName


func is_met(player: Player, c: CharacterData) -> bool:
	match kind:
		Kind.FIGHTING_BOSS:
			for b in player.get_tree().get_nodes_in_group(&"boss"):
				var e := b as Enemy
				if e and not e.health.is_dead and e.state_machine.current_state and not e.state_machine.is_in(&"idle"):
					return true
			return false
		Kind.HP_BELOW:
			return player.health.get_ratio() < value
		Kind.PRIMARY_IS:
			return player.primary_attribute == id
		Kind.GOD_BUFFS_AT_LEAST:
			if c == null:
				return false
			var n := 0
			for bid in c.buffs:
				var b := DataRegistry.buff(bid)
				if b and b.god and b.god.id == id:
					n += 1
			return n >= int(value)
	return false


func describe() -> String:
	match kind:
		Kind.FIGHTING_BOSS:
			return TranslationServer.translate("HERO_COND_BOSS")
		Kind.HP_BELOW:
			return TranslationServer.translate("HERO_COND_HP") % roundi(value * 100.0)
		Kind.PRIMARY_IS:
			var a := DataRegistry.attribute(id)
			return TranslationServer.translate("HERO_COND_PRIMARY") % (TranslationServer.translate(a.name_key) if a else String(id))
		Kind.GOD_BUFFS_AT_LEAST:
			var g: GodData = DataRegistry.find(DataRegistry.GODS_DIR, id)
			return TranslationServer.translate("HERO_COND_GOD") % [int(value), TranslationServer.translate(g.name_key) if g else String(id)]
	return ""
