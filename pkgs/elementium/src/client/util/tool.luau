export type Binding = {
	activated: () -> (),
	deactivated: () -> (),
	set_activated: (self: Binding, fn: () -> ()) -> (),
	set_deactivated: (self: Binding, fn: () -> ()) -> (),

	instance: Tool,
	properties: Properties,
}

export type Properties = {
	name: string,
	parent: Instance,
	requires_handle: boolean?,
	can_be_dropped: boolean?,
	[string]: unknown,
}

const function noop() end

type function Partial(table: type)
	assert(table:is "table")
	const new = types.newtable()

	for key, value in table:properties() do
		const read = assert(value.read, "properties need read")
		new:setreadproperty(key, types.optional(read))
	end

	new:setindexer(types.any, types.never)
	return new
end

const binding_callback_cache: {
	[Binding]: {
		activated: RBXScriptConnection?,
		deactivated: RBXScriptConnection?,
	},
} = setmetatable(
	{},
	{ __mode = "k" }
)

const binding_cache: { [string]: Binding } = {}

const function get_callback_cache(tool: Binding): {
	activated: RBXScriptConnection?,
	deactivated: RBXScriptConnection?,
}
	local result = binding_callback_cache[tool]
	if not result then
		result = { activated = nil, deactivated = nil } :: any
		binding_callback_cache[tool] = result
	end

	return result
end

const function valid_binding(player: Player, instance: Tool)
	const backpack = player.Backpack
	const character = player.Character
	const parent = instance.Parent

	return parent ~= nil
		and (
			(backpack ~= nil and parent == backpack)
			or (character ~= nil and parent == character)
		)
end

const function activated(tool: Binding, fn: () -> ())
	const result = get_callback_cache(tool)
	if result then
		if result.activated then result.activated:Disconnect() end
	end

	tool.activated = fn
	const connection = tool.instance.Activated:Connect(tool.activated)

	binding_callback_cache[tool].activated = connection
end

const function deactivated(tool: Binding, fn: () -> ())
	const result = get_callback_cache(tool)
	if result then
		if result.deactivated then result.deactivated:Disconnect() end
	end

	tool.deactivated = fn
	const connection = tool.instance.Deactivated:Connect(tool.deactivated)

	binding_callback_cache[tool].deactivated = connection
end

const function create_from_properties(properties: Properties): Tool
	const instance = Instance.new "Tool"
	instance.Parent = properties.parent
	instance.Name = properties.name

	instance.RequiresHandle = properties.requires_handle or false
	instance.CanBeDropped = properties.can_be_dropped or false

	return instance
end

const function create(properties: Properties): Binding
	-- if binding_cache[properties.name] then error "binding already exists" end

	const instance = create_from_properties(properties)

	const binding: Binding = {
		activated = noop,
		deactivated = noop,
		set_activated = activated,
		set_deactivated = deactivated,

		instance = instance,
		properties = properties,
	}

	binding_cache[properties.name] = binding

	return binding
end

const function get(name: string): Binding? return binding_cache[name] end

const function update(tool: Binding, properties: Partial<Properties>)
	const target = tool.properties
	const instance = tool.instance

	-- hacky solution to allow players to change the parent freely unless explicitly updated
	local parent_dirty = false

	for key, value in properties do
		target[key] = value
		if key == "parent" then parent_dirty = true end
	end

	if parent_dirty then instance.Parent = target.parent end

	instance.Name = target.name
	instance.RequiresHandle = target.requires_handle or false
	instance.CanBeDropped = target.can_be_dropped or false
end

const function ensure_player(binding: Binding, player: Player)
	if not valid_binding(player, binding.instance) then
		binding.instance:Destroy()
		binding.properties.parent = player.Backpack
		binding.instance = create_from_properties(binding.properties)

		binding.instance.Activated:Connect(binding.activated)
		binding.instance.Deactivated:Connect(binding.deactivated)
	end
end

const function remove(tool: Binding)
	tool.instance:Destroy()

	const result = binding_callback_cache[tool]
	if result then
		if result.activated then result.activated:Disconnect() end
		if result.deactivated then result.deactivated:Disconnect() end
	end
end

return {
	create = create,
	get = get,
	remove = remove,
	update = update,
	valid_binding = valid_binding,
	ensure_player = ensure_player,
}
