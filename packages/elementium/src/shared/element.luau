const fiery_blow = require "./moves/fire/fiery_blow"
const types = require "./types"

type Kind = types.Kind
type Move = types.Move
type Element = types.Element

export type MoveKind = "projectile"
export type Activation = "release" | "press"

export type MoveType = Projectile

export type MoveBase = {
	kind: MoveKind,
	name: string,
	activation: Activation,
	cooldown: number,

	get_instance: () -> PVInstance,
	finish: (...unknown) -> (),
	execute: (player: Player, meta: unknown) -> (),
	tick: (delta: number, renderable: unknown) -> (),
}

export type Projectile = MoveBase & {
	max_charge: number,
	velocity: number,
}

export type ProjectileWith<T> = Projectile & T

export type FieryBlow = Projectile & typeof(fiery_blow)

const moves = {
	fire = {
		fiery_blow = {
			kind = "projectile",
			name = "Fiery blow",
			activation = "release",
			max_charge = 2,
			cooldown = 1.5,
			velocity = fiery_blow.velocity,
			execute = fiery_blow.execute,
			finish = fiery_blow.finish,
			get_instance = fiery_blow.get_instance,
			tick = fiery_blow.tick,
		} :: FieryBlow,
	},
}

const function find<T>(move: types.Move): (MoveBase & T)?
	return moves[move.from][move.name]
end

return {
	moves = moves,
	find = find,
}
