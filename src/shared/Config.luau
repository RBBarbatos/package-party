--!strict
-- Single source of truth for party configuration, shared by server and client.
-- Keep tunables here rather than scattering magic numbers through the codebase.

export type Config = {
	-- Maximum number of members allowed in a single party.
	maxPartySize: number,
	-- Seconds a member has to respond to a teleport vote before their vote
	-- defaults to Cancel (fail closed).
	voteTimeoutSeconds: number,
	-- Length of the pre-teleport countdown, in seconds, shown to every member.
	countdownSeconds: number,
	-- Name of the Folder under ReplicatedStorage that holds every RemoteEvent.
	remotesFolderName: string,
}

local Config: Config = {
	maxPartySize = 6,
	voteTimeoutSeconds = 20,
	countdownSeconds = 5,
	remotesFolderName = "PartyRemotes",
}

return Config
