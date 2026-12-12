const UserInputService = game:GetService "UserInputService"

const character = require "@self/character"
const tool = require "@self/tool"
const wallrun = require "@self/wallrun"
const ecs = require "../shared/ecs"

const DASH_VELOCITY = 80

const function get_dash_vector(character: ecs.CharacterModel): Vector3
	const forward_vector = character.HumanoidRootPart.CFrame.LookVector
	return Vector3.new(forward_vector.X, 0, forward_vector.Z) * DASH_VELOCITY
end

const function get_mouse_vector(character: ecs.CharacterModel): Vector3
	const camera = workspace.CurrentCamera
	assert(camera)

	const location = UserInputService:GetMouseLocation()
	const ray = camera:ViewportPointToRay(location.X, location.Y)

	const params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { character }

	const result = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)

	return if result then result.Position else ray.Origin + ray.Direction * 1000
end

return {
	wallrun = wallrun,
	dash = {
		DASH_VELOCITY = DASH_VELOCITY,
		get_dash_vector = get_dash_vector,
	},
	state_jump = character.state_jump,
	tool = tool,
	get_mouse_vector = get_mouse_vector,
}
