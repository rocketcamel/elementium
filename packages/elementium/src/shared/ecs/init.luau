const ContextActionService = game:GetService "ContextActionService"
const RunService = game:GetService "RunService"

const storage = require "../../ServerScriptService/server/storage"
const jabby = require "../roblox_packages/jabby"
const jecs = require "../roblox_packages/jecs"
const scheduler = require "../roblox_packages/scheduler"
const types = require "./types"

const world = jecs.world()

const IS_SERVER = RunService:IsServer()

const function component<T>(name: string): jecs.Entity<T>
	const id = world:component<<T>>()
	world:set(id, jecs.Name, name)

	return id
end

const function tag(name: string): jecs.Entity
	const id = world:entity()
	world:set(id, jecs.Name, name)

	return id
end

export type CharacterModel = Model & {
	Head: BasePart,
	Torso: BasePart,
	HumanoidRootPart: BasePart & {
		RootAttachment: Attachment,
	},
	Humanoid: Humanoid & {
		Animator: Animator,
	},
	["Left Arm"]: BasePart,
	["Right Arm"]: BasePart,
	["Left Leg"]: BasePart,
	["Right Leg"]: BasePart,
}

export type Character = {
	health: number,
	max_health: number,
	walk_speed: number,
	jump_power: number,
	instance: CharacterModel,
}

export type CameraFOV = {
	fov: number,
}

export type CharacterRef = {
	instance: CharacterModel,
	invalidated: boolean,
}

export type Meta = {
	permissions: { string },
}

--------------------------------------------------------------------------------
-- movement
--------------------------------------------------------------------------------

export type MovementKind =
	"dash"
	| "dash_endjump"
	| "side_dash"
	| "double_jump"
	| "wallrun"

export type Movement = {
	previous: MovementKind?,
	current: (Dash | Dash_EndJump | SideDash | DoubleJump | Wallrun)?,
	air_jump: number,
}

export type Dash = {
	kind: "dash",
	vector: Vector3,
	lifetime: number,
	animation_track: AnimationTrack,
	linear_velocity: LinearVelocity?,
}

export type Dash_EndJump = {
	kind: "dash_endjump",
	vector: Vector3,
	lifetime: number,
	animation_track: AnimationTrack,
	linear_velocity: LinearVelocity?,
}

export type SideDash = {
	kind: "side_dash",
	vector: Vector3,
	lifetime: number,
	animation_track: AnimationTrack,
	linear_velocity: LinearVelocity?,
}

export type DoubleJump = {
	kind: "double_jump",
	vector: Vector3,
	lifetime: number,
	linear_velocity: LinearVelocity?,
}

export type Wallrun = {
	kind: "wallrun",
	vector: Vector3,
	animation_track: AnimationTrack,
	linear_velocity: LinearVelocity?,
}

--------------------------------------------------------------------------------
-- abilities
--------------------------------------------------------------------------------

export type ActivationType = "execute" | "charge"

export type MovesetNode = {
	slot: number,
	move: types.Move,
	cooldown_duration: number,
	cooldown: number?,
	charge: number?,
}

export type SimpleProjectile = {
	kind: "simple",
	move: types.Move,

	origin: CFrame,
	initial_velocity: Vector3,
	acceleration: Vector3,
	spawn_time: number,
}

export type InterpolatedProjectile = {
	kind: "interpolated",
	move: types.Move,
}

export type InterpolatedSnapshot = {
	cframe: CFrame,
	time: number,
}

export type Projectile = SimpleProjectile | InterpolatedProjectile

const components = {
	Player = component<<Player>> "Player",
	Character = component<<Character>> "Character",
	Session = component<<storage.Store>> "Session",
	CharacterRef = component<<CharacterRef>> "CharacterRef",

	Movement = component<<Movement>> "Movement",
	Dash = component<<Dash>> "Dash",

	Moveset = component<<{ MovesetNode }>> "Moveset",

	ReplicatedPosition = component<<InterpolatedSnapshot>> "ReplicatedPosition",
	Snapshots = component<<{ InterpolatedSnapshot }>> "Snapshots",
	Transform = component<<CFrame>> "Transform",
	Velocity = component<<Vector3>> "Velocity",
	Renderable = component<<PVInstance>> "Renderable",
	Projectile = component<<Projectile>> "Projectile",
	PreviousPosition = component<<Vector3>> "PreviousPosition",
	Raycast = component<<RaycastParams>> "Raycast",
	Owner = component<<Instance>> "Owner",

	AbilityTarget = component<<CharacterModel>> "AbilityTarget",
	Networked = tag "Networked",
	NetworkedPair = tag "NetworkedPair",
	CameraFOV = component "CameraFOV",
	Meta = component<<Meta>> "Meta",
}

world:add(components.Character, components.Networked)
world:add(components.Player, components.Networked)
world:add(components.Meta, components.Networked)
world:add(components.Session, components.Networked)
world:add(components.ReplicatedPosition, components.Networked)
world:add(components.Velocity, components.Networked)
world:add(components.Projectile, components.Networked)
world:add(components.Owner, components.Networked)
world:add(components.Moveset, components.Networked)

const ecs_scheduler = scheduler.create()

const function create()
	const function server()
		RunService.PostSimulation:Connect(
			function(delta) ecs_scheduler.run(delta) end
		)
	end

	const function client()
		const jabby_client = jabby.obtain_client()

		const function spawn_applet(_, state: Enum.UserInputState)
			if state ~= Enum.UserInputState.Begin then return end
			jabby_client.spawn_app(jabby_client.apps.home :: any, nil)
		end

		ContextActionService:BindAction(
			"open jabby",
			spawn_applet :: any,
			false,
			Enum.KeyCode.F4
		)

		RunService.PostSimulation:Connect(
			function(delta) ecs_scheduler.run(delta) end
		)
	end

	jabby.register({
		applet = jabby.applets.world,
		name = "world",
		configuration = {
			world = world,
		},
	} :: any)

	jabby.register({
		applet = jabby.applets.scheduler,
		name = "scheduler",
		configuration = {
			scheduler = ecs_scheduler.jabby_scheduler,
		},
	} :: any)

	jabby.set_check_function(function(player)
		const entity_id = if IS_SERVER
			then player:GetAttribute "entity_id" :: number?
			else player:GetAttribute "client_entity_id" :: number?

		if entity_id then
			const meta = world:get(entity_id, components.Meta)

			if meta and table.find(meta.permissions, "owner") then
				return true
			end
		end

		return false
	end)

	if RunService:IsServer() then
		server()
	else
		client()
	end
end

return {
	world = world,
	components = components,
	scheduler = ecs_scheduler,
	component = component,

	create = create,
}
