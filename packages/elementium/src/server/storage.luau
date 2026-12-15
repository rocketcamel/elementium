const Players = game:GetService "Players"

const profile_store = require "../roblox_server_packages/profile_store"

export type Meta = {
	permissions: { string },
}

export type Store = {
	elementium: number,
	meta: Meta?,
}

export type Display = Folder & {
	Elementium: IntValue,
}

export type Session = {
	player: Player,
	profile: profile_store.Profile<Store>,
	listener: (Store) -> (),
	display: Display?,

	patch: <U...>(session: Session, (Store, U...) -> Store, U...) -> (),
	updated: (session: Session, (Store) -> ()) -> (),
}

const template = {
	elementium = 200,
}

const store = profile_store.New("player_data", template)
const session_player_map: { [Player]: Session } = {}

const function noop() end

const function clone<T>(x: T)
	if typeof(x) == "table" then
		const t = table.clone(x) :: any

		for k, v in t do
			if typeof(k) == "table" or typeof(v) == "table" then
				t[clone(k)] = clone(v)
			end
		end

		return t
	else
		return x
	end
end

const function get_session(player: Player): Session?
	return session_player_map[player]
end

const function run_updated(session: Session)
	local data = clone(session.profile.Data)
	session.listener(data)
end

const function updated(session: Session, fn: (Store) -> ())
	session.listener = fn
	run_updated(session)
end

const function patch<U...>(session: Session, fn: (Store, U...) -> Store, ...: U...)
	const data = clone(session.profile.Data)
	const result = fn(data, ...)

	session.profile.Data = result :: any
end

const function get_data(player: Player): Store
	const session = get_session(player)
	assert(session)

	return session.profile.Data
end

const function initialize(player: Player): Session?
	const profile = store:StartSessionAsync(
		`player_{player.User.Id}`,
		{ Cancel = function() return player.Parent ~= Players end }
	) :: profile_store.Profile<Store>

	if not profile then return player:Kick "data load fail" end

	profile:AddUserId(player.User.Id)
	profile:Reconcile()

	profile.OnSessionEnd:Connect(function()
		session_player_map[player] = nil
		player:Kick "session ended"
	end)

	if player.Parent ~= Players then
		profile:EndSession()
		return nil
	end

	const session: Session = {
		player = player,
		profile = profile,
		listener = noop,

		patch = patch,
		updated = updated,
	}

	session_player_map[player] = session

	return session
end

const function cleanup(player: Player)
	const session = get_session(player)
	if not session then return end

	session.profile:EndSession()
end

--------------------------------------------------------------------------------
-- display
--------------------------------------------------------------------------------

const function create_display(session: Session)
	const data = session.profile.Data

	const folder = Instance.new "Folder"
	folder.Parent = session.player
	folder.Name = "leaderstats"

	const elementium = Instance.new "IntValue"
	elementium.Parent = folder
	elementium.Name = "Elementium"
	elementium.Value = data.elementium

	session.display = folder
end

const function update_display(session: Session)
	const data = session.profile.Data
	const display = session.display
	assert(display, "no display")

	display.Elementium.Value = data.elementium
end

return {
	initialize = initialize,
	cleanup = cleanup,
	get_session = get_session,
	get_data = get_data,
	display = create_display,
	update_display = update_display,
}
