--!strict
-- Pure rules of a teleport vote round. Takes values, returns values; no state
-- and no effects, so the state machine in TeleportManager stays about effects.

local VoteRules = {}

-- True when `value` is a usable destination: a positive integer place id.
-- `value` may be untrusted client input of any type.
function VoteRules.isValidPlaceId(value: any): boolean
	return typeof(value) == "number"
		and value == value -- not NaN
		and value > 0
		and math.floor(value) == value
end

-- The required voters of a round: every member except the initiator, who is
-- treated as having accepted by virtue of requesting the teleport. Returns the
-- vote map (each voter starts as not yet accepted) and the number of voters.
function VoteRules.requiredVoters(memberIds: { number }, initiatorUserId: number): ({ [number]: boolean }, number)
	local votes: { [number]: boolean } = {}
	local requiredCount = 0
	for _, userId in memberIds do
		if userId ~= initiatorUserId then
			votes[userId] = false
			requiredCount += 1
		end
	end
	return votes, requiredCount
end

return VoteRules
