local FREQUENCY_CHANCES = {
	ingen = 0,
	fra = 0,
	["sjaelden"] = 60,
	normal = 120,
	hyppig = 240,
	overbefolket = 480,
}

local function read_population_cap(settings)
	local cap = tonumber(settings:get("dragemod_bestandloft")) or 0
	if cap ~= cap or cap < 0 or cap > 1000 then
		return 0
	end
	return math.floor(cap)
end

local function create_definition(settings, name)
	local frequency = settings:get("dragemod_fremkomst") or "normal"
	local cap = read_population_cap(settings)
	return {
		name = name,
		dimension = "overworld",
		type_of_spawning = "ground",
		min_light = 9,
		max_light = minetest.LIGHT_MAX + 1,
		chance = FREQUENCY_CHANCES[frequency] or FREQUENCY_CHANCES.normal,
		interval = 30,
		aoc = 3,
		soft_cap = cap > 0 and cap or nil,
		min_height = mcl_vars.mg_overworld_min,
		max_height = mcl_vars.mg_overworld_max,
	}
end

local function setup(mobs, settings, name)
	local definition = create_definition(settings, name)
	if definition.chance == 0 then
		return nil
	end
	mobs:spawn_setup(definition)
	return definition
end

return {
	create_definition = create_definition,
	setup = setup,
}
