local built = false
local area_ready = false
local sequence_started = false
local visual_entity = nil
local controller_entity = nil
local controller_object = nil
local visual_player = nil
local DRAGON_POSITION = {x = 0, y = 80, z = 0}
local PLAYER_POSITION = {x = 14, y = 81.375, z = 0}
local LOOK_TARGET = {x = 0, y = 82.5, z = 0}
local PLAYER_EYE_HEIGHT = 1.625

local function reset_controller()
	if not controller_object or not controller_object:get_pos() then
		return
	end
	controller_object:set_pos(DRAGON_POSITION)
	controller_object:set_velocity(vector.zero())
	controller_object:set_acceleration(vector.zero())
	controller_object:set_yaw(0)
	if controller_entity then
		controller_entity.state = "stand"
		controller_entity._flying = false
		controller_entity._landing = false
		controller_entity._swimming = false
		controller_entity.fly = false
		controller_entity.acc = vector.zero()
	end
end

local function reset_player(player)
	if not player or not player:get_pos() then
		return
	end
	player:set_pos(PLAYER_POSITION)
	player:set_physics_override({gravity = 0})
	player:hud_set_flags({
		hotbar = false,
		crosshair = false,
		health = false,
		air = false,
		breath = false,
		minimap = false,
		minimap_radar = false,
		basic_debug = false,
		chat = false,
		wielditem = false,
	})
	local dx = LOOK_TARGET.x - PLAYER_POSITION.x
	local dy = LOOK_TARGET.y - PLAYER_POSITION.y - PLAYER_EYE_HEIGHT
	local dz = LOOK_TARGET.z - PLAYER_POSITION.z
	player:set_look_horizontal(math.atan2(-dx, dz))
	player:set_look_vertical(math.atan2(dy, math.sqrt(dx * dx + dz * dz)))
end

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
	local object = minetest.add_entity(DRAGON_POSITION, "dragemod:drage")
	assert(object and object:is_valid(), "Dragen kunne ikke spawnes")
	controller_object = object
	local entity = object:get_luaentity()
	controller_entity = entity
	entity.tamed = true
	entity._flight_timer = 1000
	entity.state = "stand"
	entity.do_custom(entity, 0)
	object:set_velocity(vector.zero())
	object:set_acceleration(vector.zero())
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
	entity.do_custom = function(self)
		reset_controller()
		return false
	end
	reset_controller()
end

local function set_pose(player_name, phase, strength, marker)
	if not visual_entity then
		return false, "Scenen er ikke klar"
	end
	assert(controller_object and controller_object:get_pos(), "Controllerentiteten er ikke aktiv")
	assert(visual_entity.object:get_pos(), "Den synlige model er ikke aktiv")
	reset_controller()
	reset_player(visual_player)
	visual_entity._visual_freeze_phase = phase
	visual_entity._visual_freeze_strength = strength
	visual_entity._pose_timer = 0.08
	visual_entity.on_step(visual_entity, 0)
	local player_position = visual_player and visual_player:get_pos()
	local controller_position = controller_object and controller_object:get_pos()
	local visual_position = visual_entity.object:get_pos()
	local position_marker = string.format(
		"%s spiller=%s controller=%s visual=%s",
		marker,
		player_position and minetest.pos_to_string(player_position) or "mangler",
		controller_position and minetest.pos_to_string(controller_position) or "mangler",
		visual_position and minetest.pos_to_string(visual_position) or "mangler"
	)
	minetest.log("action", position_marker)
	print(position_marker)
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
	visual_player = player
	reset_player(player)
	if not area_ready and attempts < 40 then
		minetest.after(0.5, function()
			prepare_player(player, attempts + 1)
		end)
		return
	end
	assert(area_ready, "Det visuelle område blev ikke indlæst")
	if not built then
		build_scene()
	end
	assert(visual_entity, "Den visuelle scene blev ikke klar")
	assert(controller_object and controller_object:get_pos(), "Controllerentiteten er ikke aktiv")
	assert(visual_entity.object:get_pos(), "Den synlige model er ikke aktiv")
	reset_controller()
	reset_player(player)
	minetest.set_timeofday(0.5)
	local marker = "DRAGEMOD_VISUAL_READY"
	minetest.log("action", marker)
	print(marker)
	if not sequence_started then
		sequence_started = true
		start_visual_sequence(player:get_player_name())
	end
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
				area_ready = true
				local marker = "DRAGEMOD_VISUAL_SERVER_READY"
				minetest.log("action", marker)
				print(marker)
				if visual_player then
					prepare_player(visual_player)
				end
			end
		)
	end)
end)

minetest.register_on_joinplayer(function(player)
	minetest.after(3, function()
		prepare_player(player)
	end)
end)
