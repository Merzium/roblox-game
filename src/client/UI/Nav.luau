--!strict
-- Lets panels open each other without requiring init (which requires the panels). Filled by init.luau.
return {} :: {
	open: (string, { [string]: any }?) -> (),
	close: () -> (),
	toast: (string, string) -> (),
}
