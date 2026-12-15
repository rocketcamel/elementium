const GroupService = game:GetService "GroupService"
const Players = game:GetService "Players"

const ecs = require "../../../ReplicatedStorage/shared/ecs"
const jecs = require "../../../ReplicatedStorage/roblox_packages/jecs"
const net = require "../../../ReplicatedStorage/shared/net"
const storage = require "../storage"
const util = require "../../../ReplicatedStorage/shared/util"

const world = ecs.world
const components = ecs.components

const function update_character(character: ecs.Character)
	local humanoid = character.instance.Humanoid

	humanoid.WalkSpeed = character.walk_speed
	humanoid.MaxHealth = character.max_health
	humanoid.Health = character.health
	humanoid.JumpPower = character.jump_power
end

world:changed(
	components.Character,
	function(entity, _, data) update_character(data) end
)

const character_entity_map = {}

const function initialize_data_lifecycle(player: Player, entity: jecs.Entity)
	const session = storage.initialize(player)
	assert(session)

	-- apply ranks
	const result =
		GroupService:GetRolesInGroupAsync(player.User, 524756377) :: {
			IsMember: boolean,
			Roles: { { Id: number, Name: string, Rank: number } },
		}

	for _, role in result.Roles do
		if role.Rank == 254 then
			session:patch(function(data)
				local meta = data.meta

				const function add(rank: string)
					assert(meta)

					if not table.find(meta.permissions, rank) then
						table.insert(meta.permissions, rank)
					end
				end

				if not meta then
					meta = {
						permissions = { "owner", "admin" },
					}
					data.meta = meta
				else
					add "owner"
					add "admin"
				end

				return data
			end)
		end
	end

	storage.display(session)

	session:updated(function() storage.update_display(session) end)

	const meta = session.profile.Data.meta
	if meta and meta.permissions then
		world:set(entity, components.Meta, {
			permissions = meta.permissions,
		})

		print(
			"assigned rank(s)",
			table.concat(meta.permissions, ","),
			"to player",
			player
		)
	end
end

const function create_character(character: ecs.CharacterModel)
	const entity = world:entity()

	world:set(entity, components.Character, {
		health = 100,
		max_health = 100,
		walk_speed = 20,
		jump_power = 50,
		instance = character,
	})

	character:SetAttribute("entity_id", entity)
	character_entity_map[character] = entity
end

const players_added = util.collect(Players.PlayerAdded)

const function character_lifecycle(player: Player)
	player.CharacterAdded:Connect(
		function(instance) create_character(instance :: ecs.CharacterModel) end
	)

	player.CharacterRemoving:Connect(function(character)
		const entity = character_entity_map[character :: ecs.CharacterModel]
		if entity and world:contains(entity) then world:delete(entity) end
	end)
end

const function player()
	for player in players_added do
		const entity = world:entity()
		world:set(entity, components.Player, player)

		player:SetAttribute("entity_id", entity)
		character_lifecycle(player)

		task.spawn(initialize_data_lifecycle, player, entity)

		world:set(entity, components.Moveset, {
			{
				slot = 1,
				move = { from = "fire" :: "fire", name = "fiery_blow" },
				cooldown_duration = 1.5,
			},
			{
				slot = 2,
				move = { from = "fire" :: "fire", name = "fiery_blow" },
				cooldown_duration = 2,
			},
		})
	end
end

Players.PlayerRemoving:Connect(function(player)
	const entity_id = util.player_entity_id(player)
	if not entity_id then return end

	world:delete(entity_id)
	net.server.delete_entity("all", entity_id)
	storage.cleanup(player)
end)

return {
	phase = "update",
	system = player,
}
