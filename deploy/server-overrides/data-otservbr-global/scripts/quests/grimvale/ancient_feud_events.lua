-- LunarisOT (2026-10-02): An Ancient Feud's events (data-otservbr-global/lib/quests/ancient_feud.lua,
-- deploy/LION-SANCTUM-DESIGN.md).

-- Domizian's phrase opens the Lion Sanctum's door: "The sun guides our hearts. The moon guards our dreams", said in
-- normal chat next to the door (AncientFeud.onPhrase). Canary hands a message to a talkaction by its first word, so
-- this listens to messages starting with "the" (also in quotes) and always lets them through: nothing else changes.
local phrase = TalkAction("The", "the", "'The", "'the", '"The', '"the')

function phrase.onSay(player, words, param, type)
	AncientFeud.onPhrase(player, words, type)
	return false
end

phrase:separator(" ")
phrase:groupType("normal")
phrase:register()
