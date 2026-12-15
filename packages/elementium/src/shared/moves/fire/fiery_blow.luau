const ReplicatedStorage = game:GetService "ReplicatedStorage"
const TweenService = game:GetService "TweenService"

const jecs = require "../../../roblox_packages/jecs"
const ecs = require "../../ecs"
const util = require "../../util"

const folder =
	ReplicatedStorage.ElementiumVFX_SFX.Elements.Fire.fiery_blow_VFX_SFX

export type FieryBlow = typeof(folder.fiery_blow)

const world = ecs.world
const components = ecs.components

const VELOCITY = 120

const function get_character_fatal(player: Player): ecs.Character
	const character = util.get_character(player)
	assert(character)
	assert(util.validate_character(character))

	return character
end

const function execute(player: Player, meta: unknown)
	if typeof(meta) ~= "table" then return end
	if typeof(meta.direction) ~= "Vector3" then return end

	const target = meta.direction

	const entity = world:entity()
	const character = get_character_fatal(player)

	const position = character.instance.HumanoidRootPart.CFrame
		* Vector3.new(0, 0, -3)
	const direction = (target - position).Unit
	const cframe = CFrame.new(position, position + direction)
	const now = workspace:GetServerTimeNow()

	jecs.bulk_insert(world, entity, {
		components.Projectile,
		components.Velocity,
		components.Owner,
	}, {
		{
			kind = "simple" :: "simple",
			move = { from = "fire", name = "fiery_blow" },

			origin = cframe,
			initial_velocity = direction * VELOCITY,
			acceleration = Vector3.zero,
			spawn_time = now,
		},
		direction * VELOCITY,
		character.instance,
	})
end

const function finish(object: FieryBlow)
	const instance = Instance.new "Sound"
	instance.Parent = object.FPart
	instance.SoundId = "rbxassetid://131756915295707"
	instance:Play()

	const particles = object.FPart.fiery_blow_coreVFX
	particles.FireMid.Enabled = false
	particles.FireEnd.Enabled = false
	particles.FireStart.Enabled = false
	particles.Smoke.Enabled = false

	const explosion_particles = object.FPart.fiery_blow_explosionVFX
	explosion_particles.FireEnd:Emit(20)
	explosion_particles.FireFlash:Emit(1)
	explosion_particles.FireMid:Emit(15)
	explosion_particles.FireRing:Emit(2)
	explosion_particles.FireSpark:Emit(2)
	explosion_particles["Images/Slash"]:Emit(20)
	explosion_particles.Smoke:Emit(20)

	object.FPart.Transparency = 1

	const result = TweenService:Create(
		object.FPart.PointLight,
		TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		{
			Brightness = 0,
		}
	)
	result:Play()

	task.delay(3, function() object:Destroy() end)
end

const function get_instance(): Model return folder.fiery_blow end

return {
	velocity = VELOCITY,

	execute = execute,
	finish = finish,
	get_instance = get_instance,
}
