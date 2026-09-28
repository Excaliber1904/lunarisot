return {
	icons = { "Category_Tickets.png" },
	parent = "Tournament",
	name = "Tickets",
	rookgaard = true,
	offers = {
		{
			icons = { "Tournament_Restricted.png" },
			name = "Restricted Tournament Ticket",
			price = 500,
			-- TibiaOT: the offer has no type (Canary has no tournaments), so buying it always failed with
			-- "This offer is unavailable" while the store showed it as buyable. Show it greyed out instead.
			disabled = true,
			disabledReason = "Tournaments are not available on this server.",
		},
	},
}
