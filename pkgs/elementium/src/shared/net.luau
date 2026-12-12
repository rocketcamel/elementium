const ReplicatedStorage = game:GetService "ReplicatedStorage"
const RunService = game:GetService "RunService"
const replication = require "./ecs/replication"

const ecs = require "./ecs"
const jecs = require "../roblox_packages/jecs"
const types = require "./types"

const run_context: "server" | "client" = if RunService:IsServer()
	then "server"
	else "client"

const function assert_run_context(context: "server" | "client")
	assert(
		run_context == context,
		`expected run context: {context}, but got {run_context}`
	)
end

export type Snapshot = {
	[string]: {
		set: { jecs.Entity }?,
		values: { unknown }?,
		removed: { jecs.Entity }?,
		pair: true,
		relation: jecs.Entity,
		target: jecs.Entity,
	} | {
		set: { jecs.Entity }?,
		values: { unknown }?,
		removed: { jecs.Entity }?,
		pair: false,
	},
}

export type RemoteIndex = {
	replicate: RemoteEvent,
	movement: RemoteEvent,
	ability: RemoteEvent,
	delete_entity: RemoteEvent,
	hotbar: RemoteEvent,
}

local remotes: RemoteIndex

const net = {
	server = {
		initialized = false,
	},
	client = {
		initialized = false,
	},
}

function net.server.create()
	assert_run_context "server"

	local net_folder = ReplicatedStorage:FindFirstChild "networking" :: Instance

	if net_folder == nil then
		net_folder = Instance.new "Folder"
		net_folder.Name = "networking"
		net_folder.Archivable = false
		net_folder.Parent = ReplicatedStorage
	end

	assert(net_folder)

	local function remote(name: string): RemoteEvent
		local instance = net_folder:FindFirstChild(name)
			or Instance.new "RemoteEvent"
		instance.Name = name
		instance.Archivable = false
		instance.Parent = net_folder

		return instance :: any
	end

	local remote_index: RemoteIndex = {
		replicate = remote "replicate",
		movement = remote "movement",
		ability = remote "ability",
		delete_entity = remote "delete_entity",
		hotbar = remote "hotbar",
	}

	remotes = remote_index
	net.server.initialized = true
end

function net.client.create()
	assert_run_context "client"

	local net_folder = ReplicatedStorage:WaitForChild "networking"

	local function remote(name: string): RemoteEvent
		return net_folder:WaitForChild(name) :: RemoteEvent
	end

	local remote_index: RemoteIndex = {
		replicate = remote "replicate",
		movement = remote "movement",
		ability = remote "ability",
		delete_entity = remote "delete_entity",
		hotbar = remote "hotbar",
	}

	remotes = remote_index
	net.client.initialized = true
end

function net.client.hotbar(
	slot: number,
	type: ecs.ActivationType,
	meta: unknown?
)
	assert_run_context "client"
	assert(net.client.initialized)

	remotes.hotbar:FireServer(slot, type, meta)
end

function net.server.on_hotbar(fn: (
	player: Player,
	slot: number,
	type: ecs.ActivationType,
	meta: unknown?
) -> ())
	assert_run_context "server"
	assert(net.server.initialized)

	remotes.hotbar.OnServerEvent:Connect(fn)
end

function net.server.delete_entity(
	targets: Player | { Player } | "all",
	entity: jecs.Entity
)
	assert_run_context "server"
	assert(net.server.initialized)

	if targets == "all" then
		remotes.delete_entity:FireAllClients(entity)
	elseif typeof(targets) == "table" then
		for _, target in targets do
			remotes.delete_entity:FireClient(target, entity)
		end
	else
		remotes.delete_entity:FireClient(targets, entity)
	end
end

function net.client.on_delete_entity(fn: (entity: jecs.Entity) -> ())
	assert_run_context "client"
	assert(net.client.initialized)

	remotes.delete_entity.OnClientEvent:Connect(fn)
end

function net.server.on_ability(fn: (
	player: Player,
	packet: types.GenericMoveRepresentation
) -> ())
	assert_run_context "server"
	assert(net.server.initialized)

	remotes.ability.OnServerEvent:Connect(fn)
end

function net.client.ability(packet: types.GenericMoveRepresentation)
	assert_run_context "client"
	assert(net.client.initialized)

	remotes.ability:FireServer(packet)
end

function net.server.replicate(snapshot: replication.Snapshot)
	assert_run_context "server"
	assert(net.server.initialized, "server not initialized")

	remotes.replicate:FireAllClients(snapshot)
end

function net.client.on_replicate(fn: (snapshot: replication.Snapshot) -> ())
	assert_run_context "client"
	assert(net.client.initialized)

	remotes.replicate.OnClientEvent:Connect(fn)
end

function net.server.on_movement(fn: (
	player: Player,
	ability: ecs.MovementKind
) -> ())
	assert_run_context "server"
	assert(net.server.initialized)

	remotes.movement.OnServerEvent:Connect(fn)
end

function net.client.movement(ability: ecs.MovementKind)
	assert_run_context "client"
	assert(net.client.initialized)

	remotes.movement:FireServer(ability)
end

return net
