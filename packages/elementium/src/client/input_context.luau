const Players = game:GetService "Players"
const ecs = require "../shared/ecs"
const util = require "../shared/util"
const client_util = require "./util"

export type Context = "projectile"

const function get_character_fatal(): ecs.Character
	const character = util.get_character(Players.LocalPlayer)
	assert(character)
	assert(util.validate_character(character))

	return character
end

const function get_context(context: Context): unknown
	if context == "projectile" then
		const character = get_character_fatal()
		return { direction = client_util.get_mouse_vector(character.instance) }
	else
		return nil
	end
end

return {
	get_context = get_context,
}
