--!strict
-- Authoritative party roster: who is in which party, with a hard cap on size.
--
-- The server is the only writer. Clients never send a roster; they receive
-- read-only PartyView snapshots built here. Capacity is enforced at join time.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("PartyShared")
local Config = require(Shared:WaitForChild("Config"))
local Types = require(Shared:WaitForChild("Types"))

-- Rejection message for a player who tries to create or join while in a party.
local ALREADY_IN_PARTY = "You are already in a party."

-- A party as stored on the server. `memberIds` is ordered: index 1 is the oldest
-- remaining member and is promoted to leader if the current leader leaves.
export type Party = {
	id: string,
	leaderUserId: number,
	memberIds: { number },
}

local PartyService = {}
PartyService.__index = PartyService

export type PartyService = typeof(setmetatable(
	{} :: {
		_parties: { [string]: Party },
		_playerParty: { [number]: string },
		_nextId: number,
		_changed: BindableEvent,
		-- Fires (partyId: string) whenever a party's roster changes. The party may
		-- already be disbanded, so always look it up before use.
		Changed: RBXScriptSignal,
	},
	PartyService
))

function PartyService.new(): PartyService
	local changed = Instance.new("BindableEvent")
	return setmetatable({
		_parties = {},
		_playerParty = {},
		_nextId = 0,
		_changed = changed,
		Changed = changed.Event,
	}, PartyService)
end

function PartyService._allocateId(self: PartyService): string
	self._nextId += 1
	return `party-{self._nextId}`
end

function PartyService.getParty(self: PartyService, partyId: string): Party?
	return self._parties[partyId]
end

function PartyService.getPartyIdOf(self: PartyService, userId: number): string?
	return self._playerParty[userId]
end

function PartyService.getPartyOf(self: PartyService, userId: number): Party?
	local id = self._playerParty[userId]
	return if id then self._parties[id] else nil
end

-- Resolve the currently-connected Player objects for a party. Members who have
-- already left the game are skipped.
function PartyService.getMemberPlayers(self: PartyService, party: Party): { Player }
	local players: { Player } = {}
	for _, userId in party.memberIds do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			table.insert(players, player)
		end
	end
	return players
end

-- Create a new party led by `player`. Returns (true, partyId) on success, or
-- (false, message) explaining why it could not be created.
function PartyService.create(self: PartyService, player: Player): (boolean, string)
	if self._playerParty[player.UserId] then
		return false, ALREADY_IN_PARTY
	end
	local id = self:_allocateId()
	self._parties[id] = {
		id = id,
		leaderUserId = player.UserId,
		memberIds = { player.UserId },
	}
	self._playerParty[player.UserId] = id
	self._changed:Fire(id)
	return true, id
end

-- Add `player` to an existing party. Enforces the capacity cap.
function PartyService.join(self: PartyService, player: Player, partyId: string): (boolean, string)
	if self._playerParty[player.UserId] then
		return false, ALREADY_IN_PARTY
	end
	local party = self._parties[partyId]
	if not party then
		return false, "That party no longer exists."
	end
	if #party.memberIds >= Config.maxPartySize then
		return false, `That party is full (max {Config.maxPartySize} players).`
	end
	table.insert(party.memberIds, player.UserId)
	self._playerParty[player.UserId] = partyId
	self._changed:Fire(partyId)
	return true, partyId
end

-- Remove a member from their party. Promotes a new leader, or disbands the party
-- if it becomes empty. Returns the affected partyId (if any).
function PartyService.leave(self: PartyService, userId: number): string?
	local partyId = self._playerParty[userId]
	if not partyId then
		return nil
	end
	self._playerParty[userId] = nil

	local party = self._parties[partyId]
	if party then
		local index = table.find(party.memberIds, userId)
		if index then
			table.remove(party.memberIds, index)
		end
		if #party.memberIds == 0 then
			self._parties[partyId] = nil
		elseif party.leaderUserId == userId then
			party.leaderUserId = party.memberIds[1]
		end
		self._changed:Fire(partyId)
	end

	return partyId
end

-- Build a read-only snapshot of a party for replication to its members.
function PartyService.buildView(self: PartyService, party: Party, phase: Types.PartyPhase): Types.PartyView
	local members: { Types.PartyMemberView } = {}
	for _, userId in party.memberIds do
		local player = Players:GetPlayerByUserId(userId)
		table.insert(members, {
			userId = userId,
			name = if player then player.DisplayName else `User {userId}`,
			isLeader = userId == party.leaderUserId,
		})
	end
	return {
		partyId = party.id,
		leaderUserId = party.leaderUserId,
		phase = phase,
		members = members,
	}
end

return PartyService
