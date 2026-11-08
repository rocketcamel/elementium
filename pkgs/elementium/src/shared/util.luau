const ReplicatedStorage = game:GetService "ReplicatedStorage"
const RunService = game:GetService "RunService"

const ecs = require "./ecs"
const jecs = require "../roblox_packages/jecs"

const world = ecs.world
const components = ecs.components

const IS_SERVER = RunService:IsServer()
const IS_CLIENT = RunService:IsClient()

export type Animation =
	"dash"
	| "dash_endjump"
	| "double_jump"
	| "wallrun_l"
	| "wallrun_r"

const function retrieve_animation(name: Animation): string
	const result =
		ReplicatedStorage.animations:FindFirstChild(name) :: StringValue?
	assert(result)

	return `rbxassetid://{result.Value}`
end

const function instance_entity_id(instance: Instance): jecs.Entity?
	return if IS_SERVER
		then instance:GetAttribute "entity_id" :: jecs.Entity?
		else instance:GetAttribute "client_entity_id" :: jecs.Entity?
end

const function player_entity_id(player: Player): jecs.Entity?
	return instance_entity_id(player)
end

const function player_entity_id_fatal(player: Player): jecs.Entity
	const entity_id = instance_entity_id(player)
	assert(entity_id, "player has no entity id")

	return entity_id
end

const function get_character(player: Player): ecs.Character?
	if not player.Character then return nil end
	const entity = instance_entity_id(player.Character)
	if not entity then return nil end

	return world:get(entity, components.Character)
end

const function validate_character(character: ecs.Character?)
	if
		character
		and character.instance.Parent
		and character.instance:FindFirstChild "Humanoid"
		and character.instance:FindFirstChild "HumanoidRootPart"
	then
		return true
	else
		return false
	end
end

const function character_hip_height(character: ecs.CharacterModel): number
	const root = character.HumanoidRootPart
	const size_y = root.Size.Y
	const base_height = character.Humanoid.HipHeight + size_y

	return base_height + size_y * 0.5
end

export type Signal<T... = ...any> = {
	Connect: (
		self: Signal<T...>,
		callback: (T...) -> ()
	) -> RBXScriptConnection,
	ConnectParallel: (
		self: Signal<T...>,
		callback: (T...) -> ()
	) -> RBXScriptConnection,
	Once: (self: Signal<T...>, callback: (T...) -> ()) -> RBXScriptConnection,
	Wait: (self: Signal<T...>) -> T...,
}

const function collect<T...>(signal: Signal<T...>): (() -> T..., RBXScriptConnection)
	const queue = {}
	local n = 0

	const connection = signal:Connect(function(...)
		table.insert(queue, { ... })
		n += 1
	end)

	return function(): any
		if n == 0 then return end
		n -= 1

		const args: any = table.remove(queue, 1)
		return unpack(args)
	end,
		connection
end

return {
	collect = collect,
	player_entity_id = player_entity_id,
	player_entity_id_fatal = player_entity_id_fatal,
	get_character = get_character,
	validate_character = validate_character,
	character_hip_height = character_hip_height,
	retrieve_animation = retrieve_animation,
}
