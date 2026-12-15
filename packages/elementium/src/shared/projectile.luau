const RunService = game:GetService "RunService"

const jecs = require "../roblox_packages/jecs"
const util = require "../roblox_packages/util"
const ecs = require "./ecs"
const element = require "./element"
const net = require "./net"
const types = require "./types"

type SimpleProjectile = ecs.SimpleProjectile
type InterpolatedProjectile = ecs.InterpolatedProjectile
type InterpolatedSnapshot = ecs.InterpolatedSnapshot

type Projectile = ecs.Projectile

const world = ecs.world
const components = ecs.components

const IS_CLIENT = RunService:IsClient()

const projectile_folder = if IS_CLIENT then Instance.new "Folder" else nil
if projectile_folder then projectile_folder.Parent = workspace end

const function evaluate_simple(
	projectile: SimpleProjectile,
	time: number
): CFrame
	const age = math.max(0, time - projectile.spawn_time)
	const displacement = projectile.initial_velocity * age
		+ 0.5 * projectile.acceleration * age * age

	return projectile.origin + displacement
end

const function evaluate_simple_vector(
	projectile: SimpleProjectile,
	time: number
): Vector3
	const age = math.max(0, time - projectile.spawn_time)
	const displacement = projectile.initial_velocity * age
		+ 0.5 * projectile.acceleration * age * age

	return projectile.origin.Position + displacement
end

const function evaluate_collision(
	entity: jecs.Entity,
	next_position: Vector3,
	owner: Instance
): RaycastResult?
	const previous_position = world:get(entity, components.PreviousPosition)
	local params = world:get(entity, components.Raycast)

	if not params then
		params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances =
			{ owner, projectile_folder :: Folder }
		world:set(entity, components.Raycast, params)
	end

	if not previous_position then
		world:set(entity, components.PreviousPosition, next_position)
		return nil
	end

	const displacement = next_position - previous_position

	return workspace:Raycast(previous_position, displacement, params)
end

--------------------------------------------------------------------------------
-- client
--------------------------------------------------------------------------------

const function client_evaluate_interpolated(
	snapshots: { InterpolatedSnapshot },
	time: number
): CFrame
	while #snapshots >= 2 and snapshots[2].time <= time do
		table.remove(snapshots, 1)
	end

	const a = snapshots[1]
	const b = snapshots[2]

	if time <= a.time or not b then return a.cframe end

	const alpha = (time - a.time) / (b.time - a.time)

	return a.cframe:Lerp(b.cframe, math.clamp(alpha, 0, 1))
end

const function create_projectile(move: types.Move): PVInstance
	const result = element.find(move)
	assert(result)
	return result.get_instance():Clone()
end

const function initiate_default_lifecycle()
	util.observer(world:query(components.ReplicatedPosition), function(entity)
		local snapshots =
			world:get(entity, components.Snapshots) :: { ecs.InterpolatedSnapshot }
		const replicated_position =
			world:get(entity, components.ReplicatedPosition)
		if not replicated_position then return end

		if not snapshots then
			snapshots = {}
			world:set(entity, components.Snapshots, snapshots)
		end

		local latest = snapshots[#snapshots] :: ecs.InterpolatedSnapshot?

		if latest and replicated_position.time <= latest.time then return end

		table.insert(snapshots, {
			cframe = replicated_position.cframe,
			time = replicated_position.time,
		})

		if #snapshots > 30 then table.remove(snapshots, 1) end
	end)

	world:set(components.Projectile, jecs.OnRemove, function(entity, id)
		const definition = world:get(entity, components.Projectile)
		const renderable = world:get(entity, components.Renderable)
		if not definition or not renderable then return end

		const move = element.find(definition.move)
		if not move then return end
		move.finish(renderable)
	end)
end

--------------------------------------------------------------------------------
-- server
--------------------------------------------------------------------------------

const function delete_projectile(entity: jecs.Entity)
	net.server.delete_entity("all", entity)
	world:delete(entity)
end

const function interpolated_tick(
	entity: jecs.Entity,
	velocity: Vector3,
	delta: number
)
	const replicated_position = world:get(entity, components.ReplicatedPosition)
	if not replicated_position then return end

	const next_position = replicated_position.cframe + velocity * delta

	replicated_position.cframe = next_position
	replicated_position.time = workspace:GetServerTimeNow()

	world:set(entity, components.ReplicatedPosition, replicated_position)
end

return {
	server = {
		delete_projectile = delete_projectile,
		interpolated_tick = interpolated_tick,
	},

	client = {
		evaluate_interpolated = client_evaluate_interpolated,
		create_projectile = create_projectile,
		initiate_default_lifecycle = initiate_default_lifecycle,

		projectile_folder = projectile_folder,
	},

	evaluate_simple = evaluate_simple,
	evaluate_simple_vector = evaluate_simple_vector,
	evaluate_collision = evaluate_collision,
}
