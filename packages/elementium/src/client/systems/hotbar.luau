const Players = game:GetService "Players"

const ecs = require "../../shared/ecs"
const element = require "../../shared/element"
const net = require "../../shared/net"
const util = require "../../shared/util"
const context = require "../input_context"
const tool = require "../util/tool"

const world = ecs.world
const components = ecs.components

const bindings = {}

const function GET(): { ecs.MovesetNode }?
	const entity = util.player_entity_id(Players.LocalPlayer)
	if not entity then return nil end

	return world:get(entity, components.Moveset)
end

const function create_binding(node: ecs.MovesetNode): tool.Binding
	const move = element.find(node.move)
	if not move then error "unreachable - element move does not exist" end

	const result = tool.create {
		name = move.name,
		parent = Players.LocalPlayer.Backpack,
	}

	result:set_activated(function()
		if node.cooldown then return end

		const meta = context.get_context(move.kind)
		if move.activation == "press" then
			net.client.hotbar(node.slot, "execute", meta)
		else
			net.client.hotbar(node.slot, "charge")
		end
	end)

	result:set_deactivated(function()
		if node.cooldown then return end

		const meta = context.get_context(move.kind)
		if move.activation == "release" then
			net.client.hotbar(node.slot, "execute", meta)
		end
	end)

	bindings[node.slot] = result

	return result
end

const function get_cooldown(node: ecs.MovesetNode): number?
	if not node.cooldown then return nil end
	return node.cooldown - workspace:GetServerTimeNow()
end

const function hotbar()
	const moveset = GET()
	if not moveset then return end

	for _, node in moveset do
		local binding = bindings[node.slot]
		if not binding then binding = create_binding(node) end

		tool.ensure_player(binding, Players.LocalPlayer)

		const cooldown = get_cooldown(node)
		const move = element.find(node.move)
		assert(move)

		if cooldown and cooldown > 0 then
			tool.update(
				binding,
				{ name = `{move.name} ({string.format("%.1f", cooldown)})` }
			)
		else
			tool.update(binding, {
				name = move.name,
			})
		end
	end
end

return {
	system = hotbar,
	phase = "update",
}
