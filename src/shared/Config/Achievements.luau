--!strict
-- Tiered achievements over lifetime stats. Each tier pays `gems` once.
return {
	{ id = "a_pick", stat = "picked", tiers = { 25, 250, 2500 }, gems = { 5, 15, 50 } },
	{ id = "a_level", stat = "leveled", tiers = { 25, 250, 1500 }, gems = { 5, 15, 50 } },
	{ id = "a_rare", stat = "rares", tiers = { 1, 30, 300 }, gems = { 5, 20, 60 } },
	{ id = "a_codex", stat = "discovered", tiers = { 6, 18, 36 }, gems = { 10, 40, 150 } },
	{ id = "a_tame", stat = "tamed", tiers = { 5, 60, 400 }, gems = { 5, 20, 60 } },
	{ id = "a_chest", stat = "chests", tiers = { 10, 100, 600 }, gems = { 5, 20, 60 } },
	{ id = "a_trial", stat = "trials", tiers = { 3, 30, 150 }, gems = { 5, 20, 60 } },
	{ id = "a_fragment", stat = "fragments", tiers = { 5, 14, 23 }, gems = { 10, 30, 80 } }, -- 23 = all of them
	{ id = "a_task", stat = "tasks", tiers = { 10, 100, 800 }, gems = { 5, 20, 60 } },
	{ id = "a_steal", stat = "stolen", tiers = { 1, 10, 50 }, gems = { 5, 15, 40 } },
	{ id = "a_defend", stat = "defended", tiers = { 1, 10, 50 }, gems = { 5, 15, 40 } },
	{ id = "a_event", stat = "eventPoints", tiers = { 10, 100, 1000 }, gems = { 5, 20, 60 } },
	{ id = "a_kudos", stat = "kudosReceived", tiers = { 5, 50, 250 }, gems = { 5, 20, 60 } },
	{ id = "a_rebirth", stat = "rebirths", tiers = { 1, 3, 10 }, gems = { 25, 75, 250 } },
}
