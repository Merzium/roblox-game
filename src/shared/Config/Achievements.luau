--!strict
-- Tiered achievements over lifetime stats. Each tier pays `gems` once.
return {
	{ id = "a_gather", stat = "gathered", tiers = { 50, 500, 5000 }, gems = { 5, 15, 50 } },
	{ id = "a_grow", stat = "adults", tiers = { 1, 15, 75 }, gems = { 5, 15, 50 } },
	{ id = "a_evolve", stat = "evolved", tiers = { 1, 10, 50 }, gems = { 5, 20, 60 } },
	{ id = "a_codex", stat = "discovered", tiers = { 5, 25, 80 }, gems = { 10, 30, 100 } },
	{ id = "a_steal", stat = "stolen", tiers = { 1, 10, 50 }, gems = { 5, 15, 40 } },
	{ id = "a_defend", stat = "defended", tiers = { 1, 10, 50 }, gems = { 5, 15, 40 } },
	{ id = "a_event", stat = "eventPoints", tiers = { 10, 100, 1000 }, gems = { 5, 20, 60 } },
	{ id = "a_kudos", stat = "kudosReceived", tiers = { 5, 50, 250 }, gems = { 5, 20, 60 } },
	{ id = "a_runes", stat = "runes", tiers = { 3 }, gems = { 40 } },
}
