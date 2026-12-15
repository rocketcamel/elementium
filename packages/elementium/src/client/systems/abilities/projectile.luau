const ecs = require "../../../shared/ecs"
const jecs = require "../../../roblox_packages/jecs"
const element = require "../../../shared/element"
const projectile = require "../../../shared/projectile"

const world = ecs.world
const components = ecs.components

const setup = world:entity()

const setup_query = world:query(components.Projectile):without(setup):cached()
const query = world
	:query(components.Projectile, components.Renderable, components.Owner)
	:with(components.Transform)
	:cached()

projectile.client.initiate_default_lifecycle()

const function projectile_system(delta: number)
	for entity, definition in setup_query do
		const instance = projectile.client.create_projectile(definition.move)
		instance.Parent = projectile.client.projectile_folder

		local result
		const now = workspace:GetServerTimeNow()

		if definition.kind == "simple" then
			result = projectile.evaluate_simple(definition, now)
		elseif definition.kind == "interpolated" then
			const replicated_position =
				world:get(entity, components.ReplicatedPosition)
			if not replicated_position then continue end

			result = replicated_position.cframe
		end

		jecs.bulk_insert(world, entity, {
			components.Renderable,
			components.Transform,
			setup,
		}, { instance, result })
	end

	for entity, definition, renderable, owner in query do
		local result: CFrame
		const now = workspace:GetServerTimeNow()

		if definition.kind == "simple" then
			result = projectile.evaluate_simple(definition, now)
		elseif definition.kind == "interpolated" then
			const snapshots = world:get(entity, components.Snapshots)
			if not snapshots then continue end

			result =
				projectile.client.evaluate_interpolated(snapshots, now - 0.1)
		end

		const move = element.find(definition.move)

		if projectile.evaluate_collision(entity, result.Position, owner) then
			if move then move.finish(renderable) end

			world:delete(entity)
			continue
		end

		if result then world:set(entity, components.Transform, result) end

		if not move then continue end
		move.tick(delta, renderable)
	end
end

return {
	phase = "update",
	system = projectile_system,
}
