local built = false
local visual_entity = nil

local function build_scene()
	if built then
		return
	end
	built = true
	for x = -30, 30 do
		for z = -30, 30 do
			for y = 80, 90 do
				minetest.set_node({x = x, y = y, z = z}, {name = "air"})
			end
		end
	end
	for x = -15, 15 do
		for z = -15, 15 do
			minetest.set_node({x = x, y = 79, z = z}, {name = "mcl_core:stone"})
		end
	end
	minetest.set_timeofday(0.5)
	local object = minetest.add_entity({x = 0, y = 80, z = 0}, "dragemod:drage")
	assert(object and object:is_valid(), "Dragen kunne ikke spawnes")
	local entity = object:get_luaentity()
	entity.tamed = true
	entity._flight_timer = 1000
	entity.state = "stand"
	entity.do_custom(entity, 0)
	object:set_velocity(vector.zero())
	assert(entity._visual and entity._visual:get_pos(), "Den synlige model mangler")
	visual_entity = entity._visual:get_luaentity()
	local original_on_step = visual_entity.on_step
	visual_entity.on_step = function(self, dtime)
		if self._visual_freeze_phase ~= nil then
			self._walk_phase = self._visual_freeze_phase
			self._walk_strength = self._visual_freeze_strength
			self._pose_timer = 0.08
			return original_on_step(self, 0)
		end
		return original_on_step(self, dtime)
	end
	local marker = "DRAGEMOD_VISUAL_SERVER_READY"
	minetest.log("action", marker)
	print(marker)
end

local function set_pose(player_name, phase, strength, marker)
	if not visual_entity then
		return false, "Scenen er ikke klar"
	end
	visual_entity._visual_freeze_phase = phase
	visual_entity._visual_freeze_strength = strength
	visual_entity._pose_timer = 0.08
	visual_entity.on_step(visual_entity, 0)
	minetest.log("action", marker)
	print(marker)
	minetest.chat_send_player(player_name, marker)
	return true
end

minetest.register_chatcommand("phase", {
	params = "<0-31>",
	description = "Frys dragegangen i en bestemt nøglefase",
	func = function(player_name, param)
		local index = tonumber(param)
		if not index or index < 0 or index > 31 or index % 1 ~= 0 then
			return false, "Brug et heltal fra 0 til 31"
		end
		return set_pose(player_name, index / 32, 1, "DRAGEMOD_VISUAL_PHASE_" .. index)
	end,
})

minetest.register_chatcommand("neutral", {
	description = "Frys dragen i den validerede neutralstilling",
	func = function(player_name)
		return set_pose(player_name, 0, 0, "DRAGEMOD_VISUAL_NEUTRAL")
	end,
})

local function schedule_phase(player_name, phase, delay)
	minetest.after(delay, function()
		set_pose(player_name, phase / 32, 1, "DRAGEMOD_VISUAL_PHASE_" .. phase)
	end)
end

local function start_visual_sequence(player_name)
	minetest.after(5, function()
		set_pose(player_name, 0, 0, "DRAGEMOD_VISUAL_NEUTRAL")
		for index, phase in ipairs({0, 4, 8, 12, 16, 20, 24, 28}) do
			schedule_phase(player_name, phase, index * 5)
		end
	end)
end

local function prepare_player(player, attempts)
	attempts = attempts or 0
	if not visual_entity and attempts < 20 then
		minetest.after(0.5, function()
			prepare_player(player, attempts + 1)
		end)
		return
	end
	assert(visual_entity, "Den visuelle scene blev ikke klar")
	local position = {x = 25, y = 84, z = 0}
	player:set_pos(position)
	player:set_physics_override({gravity = 0})
	local dx = -position.x
	local dy = 83 - position.y
	local dz = -position.z
	player:set_look_horizontal(math.atan2(-dx, dz))
	player:set_look_vertical(math.atan2(dy, math.sqrt(dx * dx + dz * dz)))
	minetest.set_timeofday(0.5)
	local marker = "DRAGEMOD_VISUAL_READY"
	minetest.log("action", marker)
	print(marker)
	start_visual_sequence(player:get_player_name())
end

minetest.register_on_mods_loaded(function()
	minetest.after(2, function()
		minetest.emerge_area(
			{x = -30, y = 75, z = -30},
			{x = 30, y = 92, z = 30},
			function(_, _, calls_remaining)
				if calls_remaining and calls_remaining > 0 then
					return
				end
				build_scene()
			end
		)
	end)
end)

minetest.register_on_joinplayer(function(player)
	minetest.after(3, function()
		prepare_player(player)
	end)
end)
