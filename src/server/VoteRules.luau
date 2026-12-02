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

return VoteRules
