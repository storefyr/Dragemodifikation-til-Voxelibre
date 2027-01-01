local built = false
local area_ready = false
local sequence_started = false
local visual_entity = nil
local controller_entity = nil
local controller_object = nil
local collar_object = nil
local visual_player = nil
local DRAGON_POSITION = {x = 0, y = 80, z = 0}
local VIEW_POSITIONS = {
	side = {x = 14, y = 81.375, z = 0},
	front = {x = 0, y = 81.375, z = 14},
	threequarter = {x = 10, y = 81.375, z = 10},
	rear = {x = 0, y = 81.375, z = -14},
}
local LOOK_TARGET = {x = 0, y = 82.5, z = 0}
local PLAYER_EYE_HEIGHT = 1.625
local MOTION_ENABLED = minetest.settings:get_bool("dragemod_visual_motion") or false
local IDLE_ENABLED = minetest.settings:get_bool("dragemod_visual_idle") or false
local SADDLE_ENABLED = minetest.settings:get_bool("dragemod_visual_saddle", false)
local RIDE_FLIGHT_ENABLED = minetest.settings:get_bool("dragemod_visual_ride_flight", false)
local FLIGHT_ENABLED = minetest.settings:get_bool("dragemod_visual_flight", false) or RIDE_FLIGHT_ENABLED
local YAW_ENABLED = minetest.settings:get_bool("dragemod_visual_yaw", false)
local RIDE_ENABLED = minetest.settings:get_bool("dragemod_visual_ride", false) or RIDE_FLIGHT_ENABLED
local RIDE_CAMERA_MODE = minetest.settings:get("dragemod_visual_camera_mode") or "third"
local RIDE_LOOK_HORIZONTAL = tonumber(minetest.settings:get("dragemod_visual_look_horizontal"))
local RIDE_LOOK_VERTICAL = tonumber(minetest.settings:get("dragemod_visual_look_vertical"))
local RIDE_CAMERA_Z = tonumber(minetest.settings:get("dragemod_visual_camera_z"))
local RIDE_CAMERA_Y = tonumber(minetest.settings:get("dragemod_visual_camera_y"))
local RIDE_FOV_MULTIPLIER = tonumber(minetest.settings:get("dragemod_visual_fov_multiplier"))
local FLIGHT_FRAMES = {0, 4, 5, 6, 10, 12, 15, 16, 20}
local LIGHT_MODE = minetest.settings:get("dragemod_visual_light_mode") or "full"
local GLOW_OVERRIDE = tonumber(string.match(LIGHT_MODE, "^glow(%d+)$"))
local UNSHADED_GLOW_OVERRIDE = tonumber(string.match(LIGHT_MODE, "^unshaded(%d+)$"))
local CONTROLLER_MODE = minetest.settings:get("dragemod_visual_controller_mode") or "mesh_empty"
local MOTION_TIME_SCALE = 0.05
local MOTION_PROXY_SPEED = 2.4
local MOTION_SPEED = MOTION_PROXY_SPEED * MOTION_TIME_SCALE
local MOTION_START_Z = -1.5
local motion_active = false
local motion_time = 0
local controller_yaw = 0

local function words(value)
	local result = {}
	for word in string.gmatch(value, "%S+") do
		table.insert(result, word)
	end
	return result
end

local VIEW_NAMES = words(minetest.settings:get("dragemod_visual_views") or "side front threequarter")
local PHASE_NUMBERS = {}
for _, word in ipairs(words(minetest.settings:get("dragemod_visual_phases") or "0 16 32 48 64 80 96 112")) do
	local phase = tonumber(word)
	assert(phase and phase >= 0 and phase <= 127 and phase % 1 == 0, "Ugyldig visuel gangfase: " .. word)
	table.insert(PHASE_NUMBERS, phase)
end
local COLLAR_SCALE_VALUES = {}
local COLLAR_SCALE_SEEN = {}
for _, word in ipairs(words(minetest.settings:get("dragemod_visual_collar_scales") or "")) do
	local scale = tonumber(word)
	assert(scale and scale > 0, "Ugyldig halsbåndsskala: " .. word)
	assert(not COLLAR_SCALE_SEEN[scale], "Halsbåndsskalaer må ikke gentages: " .. word)
	COLLAR_SCALE_SEEN[scale] = true
	table.insert(COLLAR_SCALE_VALUES, scale)
end
assert(#COLLAR_SCALE_VALUES <= 4, "Halsbåndsserien tillader højst fire skalaer")
local WING_PAIR = minetest.settings:get("dragemod_visual_wing_pair") or ""
local WING_CANDIDATES = {
	A = {first = {-2.83532, -5.71907, 114.70081}, second = {85.71068, -153.30936, 154.03973}},
	B = {first = {103.31920, 165.95838, 102.37245}, second = {-161.13435, -142.17581, 41.05886}},
	C = {first = {-59.65056, 29.28398, -76.72062}, second = {89.75625, 88.94553, -94.59124}},
	D = {first = {-84.35256, 8.36327, -74.77486}, second = {-174.63569, -159.76028, -4.23706}},
	E = {first = {-69.22317, 9.41200, -24.01258}, second = {180.15165, 144.18388, -20.95465}},
}
local DIAGNOSTIC_ROTATIONS = {}
if WING_PAIR ~= "" then
	local first, second = string.match(WING_PAIR, "^([A-E])/([A-E])$")
	assert(first and second, "dragemod_visual_wing_pair skal have formen A/E")
	for side, sign in pairs({left = 1, right = -1}) do
		for kind, letter in pairs({first = first, second = second}) do
			local angles = WING_CANDIDATES[letter][kind]
			local bone = "wingbone" .. (kind == "first" and "1" or "2") .. side
			DIAGNOSTIC_ROTATIONS[bone] = {
				x = math.rad(angles[1]),
				y = math.rad(angles[2] * sign),
				z = math.rad(angles[3] * sign),
			}
		end
	end
end

local function reset_controller()
	if not controller_object or not controller_object:get_pos() then
		return
	end
	controller_object:set_pos(DRAGON_POSITION)
	controller_object:set_velocity(vector.zero())
	controller_object:set_acceleration(vector.zero())
	controller_object:set_yaw(controller_yaw)
	if controller_entity then
		controller_entity.state = "stand"
		controller_entity._flying = false
		controller_entity._landing = false
		controller_entity._swimming = false
		controller_entity.fly = false
		controller_entity.acc = vector.zero()
	end
end

local function reset_player(player, view, target)
	if not player or not player:get_pos() then
		return
	end
	if RIDE_ENABLED and controller_entity and controller_entity.driver == player then
		return
	end
	target = target or LOOK_TARGET
	local player_position = VIEW_POSITIONS[view or "side"]
	player:set_pos(player_position)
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
	local dx = target.x - player_position.x
	local dy = target.y - player_position.y - PLAYER_EYE_HEIGHT
	local dz = target.z - player_position.z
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
	if CONTROLLER_MODE == "mesh" then
		object:set_properties({
			visual = "mesh",
			mesh = "dragemod_drage.b3d",
			visual_size = {x = 1, y = 1},
			textures = {"dragemod_usynlig.png"},
			use_texture_alpha = true,
		})
	elseif CONTROLLER_MODE == "mesh_empty" then
		object:set_properties({
			visual = "mesh",
			mesh = "dragemod_usynlig.obj",
			visual_size = {x = 1, y = 1, z = 1},
			textures = {"dragemod_usynlig.png"},
			use_texture_alpha = true,
		})
	elseif CONTROLLER_MODE == "hidden" then
		object:set_properties({is_visible = false})
	elseif CONTROLLER_MODE == "sprite" then
		object:set_properties({
			visual = "sprite",
			visual_size = {x = 1, y = 1},
			textures = {"dragemod_usynlig.png"},
			use_texture_alpha = true,
		})
	end
	local entity = object:get_luaentity()
	controller_entity = entity
	entity.tamed = true
	entity._saddle = SADDLE_ENABLED
	entity._flight_timer = 1000
	entity.state = "stand"
	entity.do_custom(entity, 0)
	collar_object = entity._collar
	local collar_entity = collar_object:get_luaentity()
	minetest.registered_entities["dragemod:drage_halsbaand"].on_step(collar_entity, 0)
	local saddle_marker = string.format(
		"DRAGEMOD_VISUAL_SADDLE enabled=%s texture=%s",
		tostring(SADDLE_ENABLED),
		collar_object:get_properties().textures[1]
	)
	minetest.log("action", saddle_marker)
	print(saddle_marker)
	object:set_velocity(vector.zero())
	object:set_acceleration(vector.zero())
	assert(entity._visual and entity._visual:get_pos(), "Den synlige model mangler")
	visual_entity = entity._visual:get_luaentity()
	local original_on_step = visual_entity.on_step
	local function apply_diagnostic_wings(self)
		if not self._ground_pose then
			return
		end
		for bone, angles in pairs(DIAGNOSTIC_ROTATIONS) do
			self.object:set_bone_override(bone, {
				rotation = {
					vec = vector.new(angles.x, angles.y, angles.z),
					interpolation = 0.12,
					absolute = false,
				},
			})
		end
	end
	visual_entity.on_step = function(self, dtime)
		local result
		if motion_active then
			local real_object = controller_entity.object
			controller_entity.object = {
				get_velocity = function()
					return vector.new(0, 0, MOTION_PROXY_SPEED)
				end,
			}
			local ok, step_result = pcall(original_on_step, self, dtime * MOTION_TIME_SCALE)
			controller_entity.object = real_object
			if not ok then
				error(step_result)
			end
			result = step_result
		elseif self._visual_freeze_phase ~= nil then
			self._walk_phase = self._visual_freeze_phase
			self._walk_strength = self._visual_freeze_strength
			self._tail_phase = self._visual_freeze_phase
			result = original_on_step(self, 0)
		else
			result = original_on_step(self, dtime)
		end
		apply_diagnostic_wings(self)
		if LIGHT_MODE == "full" then
			self.object:set_properties({glow = minetest.LIGHT_MAX, shaded = false})
		elseif LIGHT_MODE == "unshaded" then
			self.object:set_properties({glow = 0, shaded = false})
		elseif GLOW_OVERRIDE then
			self.object:set_properties({glow = GLOW_OVERRIDE, shaded = true})
		elseif UNSHADED_GLOW_OVERRIDE then
			self.object:set_properties({glow = UNSHADED_GLOW_OVERRIDE, shaded = false})
		elseif LIGHT_MODE == "glow" then
			self.object:set_properties({glow = minetest.LIGHT_MAX, shaded = true})
		end
		return result
	end
	entity.do_custom = function(self, dtime)
		if FLIGHT_ENABLED then
			reset_controller()
			self._flying = true
			self._current_animation = "fly"
			self.fly = true
			return false
		end
		if motion_active then
			motion_time = motion_time + dtime
			reset_controller()
			controller_object:set_pos({
				x = DRAGON_POSITION.x,
				y = DRAGON_POSITION.y,
				z = MOTION_START_Z + MOTION_SPEED * motion_time,
			})
			return false
		end
		reset_controller()
		return false
	end
	reset_controller()
end

local function prepare_ride(player)
	local entity = controller_entity
	assert(entity and controller_object, "Ridescenen mangler styreentiteten")
	if entity.driver and entity.driver ~= player then
		error("Ridescenen har allerede en anden rytter")
	end
	if entity.driver ~= player then
		entity.tamed = true
		entity.owner = player:get_player_name()
		entity._saddle = true
		player:set_wielded_item(ItemStack(""))
		controller_object:right_click(player)
		assert(entity.driver == player, "Spilleren kunne ikke montere dragen")
	end
	player:set_camera({mode = RIDE_CAMERA_MODE})
	if RIDE_CAMERA_Y or RIDE_CAMERA_Z then
		local first, back = player:get_eye_offset()
		local offset = {
			x = 0,
			y = RIDE_CAMERA_Y or back.y,
			z = RIDE_CAMERA_Z or back.z,
		}
		player:set_eye_offset(first, offset, offset)
	end
	if RIDE_FOV_MULTIPLIER then
		player:set_fov(RIDE_FOV_MULTIPLIER, true, 0)
	end
	player:set_look_horizontal(RIDE_LOOK_HORIZONTAL or math.pi / 2)
	player:set_look_vertical(RIDE_LOOK_VERTICAL or -0.12)
end

local function emit_ride_marker(player_name)
	assert(visual_player and controller_object and visual_entity, "Ridescenen er ikke klar")
	local first, back, front = visual_player:get_eye_offset()
	local camera = visual_player:get_camera()
	local fov, fov_multiplier, fov_transition = visual_player:get_fov()
	local marker = string.format(
		"DRAGEMOD_RIDE_READY spiller=%s controller=%s visual=%s first=%s back=%s front=%s camera=%s fov=%.3f fov_multiplier=%s fov_transition=%.3f",
		minetest.pos_to_string(visual_player:get_pos()),
		minetest.pos_to_string(controller_object:get_pos()),
		minetest.pos_to_string(visual_entity.object:get_pos()),
		minetest.pos_to_string(first),
		minetest.pos_to_string(back),
		minetest.pos_to_string(front),
		camera.mode,
		fov,
		tostring(fov_multiplier),
		fov_transition
	)
	minetest.log("action", marker)
	print(marker)
	minetest.chat_send_player(player_name, marker)
end

local function set_pose(player_name, phase, strength, marker, view, details)
	if not visual_entity then
		return false, "Scenen er ikke klar"
	end
	assert(controller_object and controller_object:get_pos(), "Controllerentiteten er ikke aktiv")
	assert(visual_entity.object:get_pos(), "Den synlige model er ikke aktiv")
	reset_controller()
	reset_player(visual_player, view)
	visual_entity._visual_freeze_phase = phase
	visual_entity._visual_freeze_strength = strength
	visual_entity._pose_timer = 0.08
	visual_entity.on_step(visual_entity, 0)
	if IDLE_ENABLED then
		details = (details or "") .. string.format(" hvile_styrke=%.3f", strength)
	end
	local player_position = visual_player and visual_player:get_pos()
	local controller_position = controller_object and controller_object:get_pos()
	local visual_position = visual_entity.object:get_pos()
	local position_marker = string.format(
		"%s spiller=%s controller=%s visual=%s%s",
		marker,
		player_position and minetest.pos_to_string(player_position) or "mangler",
		controller_position and minetest.pos_to_string(controller_position) or "mangler",
		visual_position and minetest.pos_to_string(visual_position) or "mangler",
		details or ""
	)
	minetest.log("action", position_marker)
	print(position_marker)
	minetest.chat_send_player(player_name, marker)
	return true
end

minetest.register_chatcommand("phase", {
	params = "<0-127>",
	description = "Frys dragegangen i en bestemt nøglefase",
	func = function(player_name, param)
		local index = tonumber(param)
		if not index or index < 0 or index > 127 or index % 1 ~= 0 then
			return false, "Brug et heltal fra 0 til 127"
		end
		return set_pose(player_name, index / 128, 1, "DRAGEMOD_VISUAL_PHASE_" .. index)
	end,
})

minetest.register_chatcommand("neutral", {
	description = "Frys dragen i den validerede neutralstilling",
	func = function(player_name)
		return set_pose(player_name, 0, 0, "DRAGEMOD_VISUAL_NEUTRAL")
	end,
})

local function pose_marker(view, suffix)
	if view == "side" then
		return "DRAGEMOD_VISUAL_" .. suffix
	end
	return "DRAGEMOD_VISUAL_" .. string.upper(view) .. "_" .. suffix
end

local function schedule_pose(player_name, view, phase, strength, suffix, delay)
	minetest.after(delay, function()
		set_pose(player_name, phase, strength, pose_marker(view, suffix), view)
	end)
end

local function schedule_view(player_name, view, start_delay)
	schedule_pose(player_name, view, 0, 0, "NEUTRAL", start_delay)
	local strength = IDLE_ENABLED and 0 or 1
	for index, phase in ipairs(PHASE_NUMBERS) do
		schedule_pose(player_name, view, phase / 128, strength, "PHASE_" .. phase, start_delay + index * 5)
	end
end

local function set_collar_scale(player_name, index, scale)
	assert(collar_object and collar_object:get_pos(), "Halsbåndet er ikke aktivt")
	assert(visual_entity and visual_entity.object:get_pos(), "Den synlige model er ikke aktiv")
	collar_object:set_properties({visual_size = {x = scale, y = scale, z = scale}})
	local own = collar_object:get_properties().visual_size
	local parent = visual_entity.object:get_properties().visual_size
	local parent_z = parent.z or parent.x
	assert(own.x == own.y and own.x == own.z, "Halsbåndets skalakser er ikke ens")
	assert(parent.x == parent.y and parent.x == parent_z, "Dragemodellens skalakser er ikke ens")
	local details = string.format(
		" egen=%.3f parent=%.3f effektiv=%.3f",
		own.x,
		parent.x,
		own.x * parent.x
	)
	local view = VIEW_NAMES[1]
	assert(view and #VIEW_NAMES == 1, "Halsbåndsserien kræver præcist ét kamera")
	return set_pose(player_name, 0, 0, "DRAGEMOD_VISUAL_COLLAR_" .. index, view, details)
end

local function schedule_collar_scale(player_name, index, scale, delay)
	minetest.after(delay, function()
		set_collar_scale(player_name, index, scale)
	end)
end

local function set_flight_frame(player_name, view, frame)
	if not visual_entity then
		return false, "Scenen er ikke klar"
	end
	assert(controller_object and controller_object:get_pos(), "Controllerentiteten er ikke aktiv")
	assert(visual_entity.object:get_pos(), "Den synlige model er ikke aktiv")
	reset_controller()
	controller_entity._flying = true
	controller_entity._current_animation = "fly"
	controller_entity.fly = true
	reset_player(visual_player, view, {x = 0, y = 81.5, z = 0})
	visual_entity._visual_freeze_phase = nil
	visual_entity.on_step(visual_entity, 0)
	visual_entity.object:set_animation({x = frame, y = frame}, 0, 0, false)
	local range, speed = visual_entity.object:get_animation()
	local marker = string.format("DRAGEMOD_FLIGHT_%s_FRAME_%02d", string.upper(view), frame)
	local player_position = visual_player and visual_player:get_pos()
	local controller_position = controller_object and controller_object:get_pos()
	local visual_position = visual_entity.object:get_pos()
	local position_marker = string.format(
		"%s spiller=%s controller=%s visual=%s range=%d,%d speed=%.3f",
		marker,
		player_position and minetest.pos_to_string(player_position) or "mangler",
		controller_position and minetest.pos_to_string(controller_position) or "mangler",
		visual_position and minetest.pos_to_string(visual_position) or "mangler",
		range.x,
		range.y,
		speed
	)
	minetest.log("action", position_marker)
	print(position_marker)
	minetest.chat_send_player(player_name, marker)
	return true
end

local function schedule_flight_frame(player_name, view, frame, delay)
	minetest.after(delay, function()
		set_flight_frame(player_name, view, frame)
	end)
end

local function schedule_flight_view(player_name, view, start_delay)
	for index, frame in ipairs(FLIGHT_FRAMES) do
		schedule_flight_frame(player_name, view, frame, start_delay + (index - 1) * 5)
	end
end

local function set_controller_yaw(player_name, degrees)
	assert(visual_entity and controller_object and visual_player, "Yawscenen er ikke klar")
	assert(controller_object:get_pos(), "Controllerentiteten er ikke aktiv")
	assert(visual_entity.object:get_pos(), "Den synlige model er ikke aktiv")
	controller_yaw = math.rad(degrees)
	reset_controller()
	reset_player(visual_player, "side")
	visual_entity._visual_freeze_phase = 0
	visual_entity._visual_freeze_strength = 0
	visual_entity._pose_timer = 0.08
	visual_entity.on_step(visual_entity, 0)
	local marker = string.format(
		"DRAGEMOD_VISUAL_YAW_%03d spiller=%s controller=%s visual=%s controller_yaw=%.6f visual_yaw=%.6f",
		degrees,
		minetest.pos_to_string(visual_player:get_pos()),
		minetest.pos_to_string(controller_object:get_pos()),
		minetest.pos_to_string(visual_entity.object:get_pos()),
		controller_object:get_yaw(),
		visual_entity.object:get_yaw()
	)
	minetest.log("action", marker)
	print(marker)
	minetest.chat_send_player(player_name, marker)
end

local function schedule_controller_yaw(player_name, degrees, delay)
	minetest.after(delay, function()
		set_controller_yaw(player_name, degrees)
	end)
end

local function emit_motion_frame(index)
	local player_position = visual_player and visual_player:get_pos()
	local controller_position = controller_object and controller_object:get_pos()
	local visual_position = visual_entity.object:get_pos()
	local marker = string.format(
		"DRAGEMOD_MOTION_FRAME_%02d spiller=%s controller=%s visual=%s time=%.3f phase=%.6f",
		index,
		player_position and minetest.pos_to_string(player_position) or "mangler",
		controller_position and minetest.pos_to_string(controller_position) or "mangler",
		visual_position and minetest.pos_to_string(visual_position) or "mangler",
		motion_time,
		visual_entity._walk_phase or 0
	)
	minetest.log("action", marker)
	print(marker)
end

local function schedule_motion_frame(index, delay)
	minetest.after(delay, function()
		emit_motion_frame(index)
	end)
end

local function start_motion_sequence()
	minetest.after(5, function()
		reset_controller()
		reset_player(visual_player, "side")
		controller_object:set_pos({
			x = DRAGON_POSITION.x,
			y = DRAGON_POSITION.y,
			z = MOTION_START_Z,
		})
		motion_time = 0
		visual_entity._walk_phase = 0
		visual_entity._walk_strength = 1
		visual_entity._pose_timer = 0.08
		motion_active = true
	end)
	schedule_motion_frame(0, 6)
	for index = 1, 8 do
		schedule_motion_frame(index, 6 + index * 3)
	end
end

local function start_visual_sequence(player_name)
	if #COLLAR_SCALE_VALUES > 0 then
		for index, scale in ipairs(COLLAR_SCALE_VALUES) do
			schedule_collar_scale(player_name, index, scale, 5 + (index - 1) * 5)
		end
		return
	end
	if YAW_ENABLED then
		for index, degrees in ipairs({0, 90, 180, 270}) do
			schedule_controller_yaw(player_name, degrees, 5 + (index - 1) * 5)
		end
		return
	end
	if RIDE_FLIGHT_ENABLED then
		minetest.after(5, function()
			emit_ride_marker(player_name)
		end)
		for index, frame in ipairs(FLIGHT_FRAMES) do
			schedule_flight_frame(player_name, "ride", frame, 5 + (index - 1) * 5)
		end
		return
	end
	if RIDE_ENABLED then
		minetest.after(5, function()
			emit_ride_marker(player_name)
		end)
		return
	end
	if FLIGHT_ENABLED then
		for index, view in ipairs({"side", "front", "threequarter"}) do
			schedule_flight_view(player_name, view, 5 + (index - 1) * 45)
		end
		return
	end
	if MOTION_ENABLED then
		start_motion_sequence()
		return
	end
	local view_duration = (#PHASE_NUMBERS + 1) * 5
	for index, view in ipairs(VIEW_NAMES) do
		assert(VIEW_POSITIONS[view], "Ukendt visuelt kamera: " .. view)
		schedule_view(player_name, view, 5 + (index - 1) * view_duration)
	end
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
	if RIDE_ENABLED then
		prepare_ride(player)
	else
		reset_player(player)
	end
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
