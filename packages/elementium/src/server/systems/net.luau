const net_util = require "../../../ReplicatedStorage/shared/net"
const replication = require "../../../ReplicatedStorage/shared/ecs/replication"

local state = 0

const function net(delta: number)
	state += delta
	if state < 0.05 then return end
	state %= 0.05

	const snapshot = replication.generate_snapshot()
	if next(snapshot) then net_util.server.replicate(snapshot) end
end

return {
	system = net,
	phase = "post_simulation",
}
