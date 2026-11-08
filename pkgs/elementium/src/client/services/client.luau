const Players = game:GetService "Players"

const ecs = require "../../shared/ecs"
const jecs = require "../../roblox_packages/jecs"

const world = ecs.world
const components = ecs.components

const function on_add(entity: jecs.Entity, id: number, data: Player)
	if data.Name ~= Players.LocalPlayer.Name then return end
	data:SetAttribute("client_entity_id", entity)
end

const function character_on_add(
	entity: jecs.Entity,
	id: number,
	character: ecs.Character
)
	character.instance:SetAttribute("client_entity_id", entity)
end

return function()
	world:set(ecs.components.Player, jecs.OnAdd, on_add :: any)
	world:set(components.Character, jecs.OnAdd, character_on_add :: any)
end
