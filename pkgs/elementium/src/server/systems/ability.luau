const ecs = require "../../../ReplicatedStorage/shared/ecs"
const jecs = require "../../../ReplicatedStorage/roblox_packages/jecs"
const element = require "../../../ReplicatedStorage/shared/element"
const net = require "../../../ReplicatedStorage/shared/net"
const util = require "../../../ReplicatedStorage/shared/util"
const hotbar = require "../hotbar"

const world = ecs.world
const components = ecs.components

const function play_sound(root: Instance, id: string)
	const instance = Instance.new "Sound"
	instance.Parent = root
	instance.SoundId = id
	instance.Volume = 1
	instance:Play()

	task.delay(instance.TimeLength, function() instance:Destroy() end)
end

const function dash(player: Player)
	const character = util.get_character(player)
	if not character or not util.validate_character(character) then return end
	play_sound(
		character.instance.HumanoidRootPart,
		"rbxassetid://116541827502640"
	)
end

const function dash_endjump(player: Player)
	const character = util.get_character(player)
	if not character or not util.validate_character(character) then return end
	play_sound(character.instance.HumanoidRootPart, "rbxassetid://6128977275")
end

const function get_character_fatal(player: Player): ecs.Character
	const character = util.get_character(player)
	assert(character)
	assert(util.validate_character(character))

	return character
end

const function on_cooldown(node: ecs.MovesetNode): boolean
	if node.cooldown then
		return (node.cooldown - workspace:GetServerTimeNow()) > 0
	else
		return false
	end
end

const function ability()
	net.server.on_movement(function(player, movement)
		if movement == "dash" then
			dash(player)
		elseif movement == "dash_endjump" then
			dash_endjump(player)
		end
	end)

	net.server.on_hotbar(function(player, slot, type, meta: unknown?)
		const entity = util.player_entity_id(player)
		if not entity then return end

		const moveset = world:get(entity, components.Moveset)
		if not moveset then return end

		const node = hotbar.get_move(moveset, slot)
		if not node then return end
		const move = element.find(node.move)
		if not move then return end

		print(player, slot, type, meta, node, move)

		const cooldown = on_cooldown(node)

		if type == "charge" and not node.charge and not cooldown then
			node.charge = os.clock()
		elseif type == "execute" and not cooldown then
			move.execute(player, meta)
			node.cooldown = workspace:GetServerTimeNow() + move.cooldown
			node.charge = nil
		end

		world:set(entity, components.Moveset, moveset)
	end)
end

return {
	phase = "startup",
	system = ability,
}
