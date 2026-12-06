class_name SeaPig
extends Enemy


func die(args: Entity.DieArgs = Utils.default_die_args) -> void :
	.die(args)

	if ProgressData.is_curse_active() and args.enemy_killed_by_player and args.killed_by_player_index >= 0 and args.killed_by_player_index < players_ref.size() and is_instance_valid(players_ref[args.killed_by_player_index]):
		RunData.add_stat(Keys.stat_curse_hash, 1, args.killed_by_player_index)
