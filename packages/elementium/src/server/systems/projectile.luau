const ecs = require "../../../ReplicatedStorage/shared/ecs"
const projectile = require "../../../ReplicatedStorage/shared/projectile"

const world = ecs.world
const components = ecs.components

const query = world
	:query(components.Projectile, components.Velocity, components.Owner)
	:cached()

const function projectile_system(delta: number)
	local now = workspace:GetServerTimeNow()

	for entity, definition, velocity, owner in query do
		if (definition.despawn - now) <= 0 then
			projectile.server.delete_projectile(entity)
			continue
		end

		if definition.kind == "simple" then
			const next_position =
				projectile.evaluate_simple_vector(definition, now)

			if projectile.evaluate_collision(entity, next_position, owner) then
				projectile.server.delete_projectile(entity)
				continue
			end

			world:set(entity, components.PreviousPosition, next_position)
		elseif definition.kind == "interpolated" then
			projectile.server.interpolated_tick(entity, velocity, delta)
		end
	end
end

return {
	name = "projectile",
	phase = "update",
	system = projectile_system,
}
