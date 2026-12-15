const ecs = require "../../ReplicatedStorage/shared/ecs"

const function get_move(
	moveset: { ecs.MovesetNode },
	slot: number
): ecs.MovesetNode?
	for _, candidate in moveset do
		if candidate.slot == slot then return candidate end
	end

	return nil
end

return {
	get_move = get_move,
}
