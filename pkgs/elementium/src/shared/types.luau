export type Kind = "fire" | "water" | "wind" | "earth"

export type Move = {
	from: Kind,
	name: string,
}

export type GenericMoveRepresentation = {
	move: Move,
	meta: unknown,
}

export type Element = {
	name: string,
	kind: Kind,
	moveset: { Move },
}

return nil
