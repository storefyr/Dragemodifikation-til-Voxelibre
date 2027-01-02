local DRAGON_NAME = "dragemod:drage"
local VISUAL_NAME = "dragemod:drage_visual"
local COLLAR_NAME = "dragemod:drage_halsbaand"
local RIDE_ANCHOR_NAME = "dragemod:drage_rytter"
local FOOD = "mcl_mobitems:beef"
local SADDLE = "mcl_mobitems:saddle"

vector = {}

function vector.new(x, y, z)
	if type(x) == "table" then
		return {x = x.x, y = x.y, z = x.z}
	end
	return {x = x or 0, y = y or 0, z = z or 0}
end

function vector.zero()
	return vector.new(0, 0, 0)
end

function vector.offset(pos, x, y, z)
	return vector.new(pos.x + x, pos.y + y, pos.z + z)
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, item in pairs(value) do
		result[key] = copy(item)
	end
	return result
end

local function new_object(pos)
	local object = {
		pos = vector.new(pos),
		velocity = vector.zero(),
		acceleration = vector.zero(),
		children = {},
		properties = {},
		bone_overrides = {},
		yaw = 0,
		controls = {},
		attach_calls = 0,
		eye_offset_calls = 0,
		fov_calls = 0,
		fov = 0,
		fov_is_multiplier = false,
		fov_transition = 0,
	}

function object:get_pos()
		if self.removed then
			return nil
		end
		return vector.new(self.pos)
	end

	function object:set_pos(pos)
		self.pos = vector.new(pos)
	end

	function object:get_velocity()
		return vector.new(self.velocity)
	end

	function object:set_velocity(velocity)
		self.velocity = vector.new(velocity)
	end

	function object:get_acceleration()
		return vector.new(self.acceleration)
	end

	function object:set_acceleration(acceleration)
		self.acceleration = vector.new(acceleration)
	end

	function object:add_velocity(velocity)
		self.velocity.x = self.velocity.x + velocity.x
		self.velocity.y = self.velocity.y + velocity.y
		self.velocity.z = self.velocity.z + velocity.z
	end

	function object:get_yaw()
		return self.yaw
	end

	function object:set_yaw(yaw)
		self.yaw = yaw
	end

	function object:set_properties(properties)
		for key, value in pairs(properties) do
			self.properties[key] = value
		end
	end

	function object:get_properties()
		return self.properties
	end

	function object:set_animation(range, speed, blend, loop)
		self.animation_range = copy(range)
		self.animation_speed = speed
		self.animation_blend = blend
		self.animation_loop = loop
	end

	function object:set_animation_frame_speed(speed)
		self.animation_speed = speed
	end

	function object:set_bone_override(bone, override)
		self.bone_overrides[bone] = copy(override)
	end

	function object:get_bone_override(bone)
		return copy(self.bone_overrides[bone] or {})
	end

	function object:set_attach(parent, bone, offset, rotation)
		self.attach_calls = self.attach_calls + 1
		if self.attached_to and self.attached_to ~= parent then
			for index, child in ipairs(self.attached_to.children) do
				if child == self then
					table.remove(self.attached_to.children, index)
					break
				end
			end
		end
		local found = false
		for _, child in ipairs(parent.children) do
			if child == self then
				found = true
				break
			end
		end
		if not found then
			parent.children[#parent.children + 1] = self
		end
		self.attached_to = parent
		self.attach_bone = bone
		self.attach_offset = copy(offset)
		self.attach_rotation = copy(rotation)
	end

	function object:get_attach()
		return self.attached_to, self.attach_bone, self.attach_offset, self.attach_rotation
	end

	function object:get_children()
		if #self.children == 0 then
			return nil
		end
		return self.children
	end

	function object:set_detach()
		local parent = self.attached_to
		if not parent then
			return
		end
		for index, child in ipairs(parent.children) do
			if child == self then
				table.remove(parent.children, index)
				break
			end
		end
		self.attached_to = nil
		local entity = parent:get_luaentity()
		if entity and entity.on_detach_child then
			entity.on_detach_child(entity, self)
		end
		if entity and entity.detach_child then
			entity.detach_child(entity, self)
		end
		if entity and entity.driver == self then
			entity.driver = nil
		end
	end

	function object:get_luaentity()
		return self.luaentity
	end

	function object:remove()
		if self.removed then
			return
		end
		if self.attached_to then
			self:set_detach()
		end
		if self.luaentity and self.luaentity.on_deactivate then
			self.luaentity.on_deactivate(self.luaentity, true)
		end
		self.removed = true
	end

	function object:is_player()
		return self.player == true
	end

	function object:get_player_name()
		return self.player_name or ""
	end

	function object:get_player_control()
		return self.controls
	end

	function object:get_look_horizontal()
		return self.look_horizontal or 0
	end

	function object:set_look_horizontal(yaw)
		self.look_horizontal = yaw
	end

	function object:get_wielded_item()
		return self.wielded
	end

	function object:set_wielded_item(item)
		self.wielded = item
	end

	function object:set_eye_offset(first, third_back, third_front)
		self.eye_offset_calls = self.eye_offset_calls + 1
		self.eye_offset = copy(first)
		self.eye_offset_third = copy(third_back)
		self.eye_offset_third_front = copy(third_front or third_back)
	end

	function object:set_fov(value, is_multiplier, transition_time)
		self.fov_calls = self.fov_calls + 1
		self.fov = value
		self.fov_is_multiplier = is_multiplier or false
		self.fov_transition = transition_time or 0
	end

	function object:get_fov()
		return self.fov, self.fov_is_multiplier, self.fov_transition
	end

	return object
end

local ground_y = 63
local ceiling_y = nil
local water_y = nil
local creative = false
local messages = {}
local drops = {}
local drive_can_fly = nil
local mob_definition = nil
local spawn_definition = nil
local egg_definition = nil
local mod_storage_data = {}
local start_dragon_enabled = true
local start_grounds = {}
local start_spawn_fails = false
local spawn_calls = {}
local start_objects = {}
local forceload_calls = {}
local forceload_free_calls = {}
local forceload_result = true
local emerge_action = nil
local node_changes = {}
local join_player_callback = nil
local logs = {}

minetest = {
	LIGHT_MAX = 14,
	EMERGE_CANCELLED = 1,
	EMERGE_ERRORED = 2,
	registered_entities = {},
	registered_nodes = {
		air = {walkable = false},
		ignore = {walkable = false},
		["mcl_core:stone"] = {walkable = true},
		["mcl_core:water_source"] = {walkable = false, liquidtype = "source", groups = {water = 1}},
	},
	settings = {},
}

function minetest.settings:get_bool(name, default)
	if name == "dragemod_startdrage" and start_dragon_enabled ~= nil then
		return start_dragon_enabled
	end
	return default
end

function minetest.settings:get(name)
	if name == "movement_speed_fast" then
		return "25"
	end
	if name == "movement_acceleration_fast" then
		return "10"
	end
	return nil
end

local mod_storage = {}

function mod_storage:get_int(name)
	return mod_storage_data[name] or 0
end

function mod_storage:set_int(name, value)
	mod_storage_data[name] = value
end

function mod_storage:get_string(name)
	return mod_storage_data[name] or ""
end

function mod_storage:set_string(name, value)
	mod_storage_data[name] = value
end

function minetest.pos_to_string(pos)
	return string.format("%f,%f,%f", pos.x, pos.y, pos.z)
end

function minetest.string_to_pos(text)
	if not text or text == "" then
		return nil
	end
	local x, y, z = text:match("^([^,]+),([^,]+),([^,]+)$")
	if not x then
		return nil
	end
	return {x = tonumber(x), y = tonumber(y), z = tonumber(z)}
end

function minetest.get_mod_storage()
	return mod_storage
end

function minetest.register_on_joinplayer(callback)
	join_player_callback = callback
end

function minetest.forceload_block(pos, transient)
	forceload_calls[#forceload_calls + 1] = {pos = copy(pos), transient = transient}
	return forceload_result
end

function minetest.forceload_free_block(pos, transient)
	forceload_free_calls[#forceload_free_calls + 1] = {pos = copy(pos), transient = transient}
end

function minetest.after(_, callback)
	callback()
end

function minetest.emerge_area(_, _, callback)
	callback(nil, emerge_action, 0)
end

function minetest.get_objects_inside_radius(center, radius)
	local objects = {}
	for _, object in ipairs(start_objects) do
		local pos = object:get_pos()
		if not object.removed and pos then
			local dx = pos.x - center.x
			local dy = pos.y - center.y
			local dz = pos.z - center.z
			if dx * dx + dy * dy + dz * dz <= radius * radius then
				objects[#objects + 1] = object
			end
		end
	end
	return objects
end

function minetest.find_nodes_in_area_under_air(_, _, nodenames)
	if not nodenames or nodenames[1] ~= "group:solid" then
		return {}
	end
	return copy(start_grounds)
end

function minetest.set_node(pos, node)
	node_changes[#node_changes + 1] = {pos = copy(pos), name = node.name}
end

function minetest.log(_, message)
	logs[#logs + 1] = message
end

function minetest.get_translator()
	return function(text, ...)
		local arguments = {...}
		return (text:gsub("@1", tostring(arguments[1] or "")))
	end
end

function minetest.get_modpath(name)
	if name == "dragemod" then
		return "."
	end
	return nil
end

function minetest.register_entity(name, definition)
	minetest.registered_entities[name] = definition
end

function minetest.get_node(pos)
	if water_y and pos.y == water_y then
		return {name = "mcl_core:water_source"}
	end
	if ground_y and pos.y == ground_y then
		return {name = "mcl_core:stone"}
	end
	if ceiling_y and pos.y == ceiling_y then
		return {name = "mcl_core:stone"}
	end
	return {name = "air"}
end

function minetest.get_item_group(name, group)
	local definition = minetest.registered_nodes[name]
	return definition and definition.groups and definition.groups[group] or 0
end

function minetest.raycast(start, finish)
	local returned = false
	return function()
		if returned then
			return nil
		end
		returned = true
		if finish.y < start.y and ground_y and ground_y <= start.y and ground_y >= finish.y then
			return {type = "node", under = {x = start.x, y = ground_y, z = start.z}}
		end
		if finish.y > start.y and ceiling_y and ceiling_y >= start.y and ceiling_y <= finish.y then
			return {type = "node", under = {x = start.x, y = ceiling_y, z = start.z}}
		end
		return nil
	end
end

function minetest.add_entity(pos, name)
	local object = new_object(pos)
	local definition = minetest.registered_entities[name]
	local entity = {name = name, object = object}
	setmetatable(entity, {__index = definition})
	object.luaentity = entity
	if definition and definition.initial_properties then
		object:set_properties(definition.initial_properties)
	end
	return object
end

function minetest.add_item(pos, name)
	drops[#drops + 1] = {pos = copy(pos), name = name}
end

function minetest.chat_send_player(name, message)
	messages[#messages + 1] = {name = name, message = message}
end

function minetest.is_creative_enabled()
	return creative
end

function minetest.is_protected()
	return false
end

mcl_player = {player_attached = {}}
mobs_mc = {water_level = 20}
mcl_vars = {mg_overworld_min = -64, mg_overworld_max = 256}
mcl_mobs = {}

function mcl_mobs.register_mob(name, definition)
	mob_definition = definition
	minetest.registered_entities[name] = definition
end

function mcl_mobs:spawn_setup(definition)
	spawn_definition = definition
end

function mcl_mobs.register_egg(name, description, background, overlay, addegg, no_creative)
	egg_definition = {
		name = name,
		description = description,
		background = background,
		overlay = overlay,
		addegg = addegg,
		no_creative = no_creative,
	}
end

function mcl_mobs.spawn(pos, name, options)
	local call = {pos = copy(pos), name = name, options = copy(options)}
	spawn_calls[#spawn_calls + 1] = call
	if start_spawn_fails then
		return false
	end
	local object = new_object(pos)
	local entity = {
		name = name,
		object = object,
		initial_properties = mob_definition.initial_properties,
	}
	setmetatable(entity, {__index = mob_definition})
	object.luaentity = entity
	start_objects[#start_objects + 1] = object
	call.object = object
	call.entity = entity
	return object
end

function mcl_mobs.attach(entity, player)
	entity.driver = player
	player:set_attach(entity.object, "", entity.driver_attach_at, entity.player_rotation or vector.zero())
	player:set_eye_offset(entity.driver_eye_offset or vector.zero(), vector.zero())
	mcl_player.player_attached[player:get_player_name()] = true
end

function mcl_mobs.detach(player)
	local parent = player:get_attach()
	if parent then
		local entity = parent:get_luaentity()
		if entity and entity.driver == player then
			entity.driver = nil
		end
	end
	player:set_detach()
	player:set_eye_offset(vector.zero(), vector.zero())
	mcl_player.player_attached[player:get_player_name()] = false
	player:add_velocity(vector.new(0, 2, 0))
end

function mcl_mobs.drive(entity, moving_animation, stand_animation, can_fly, dtime)
	drive_can_fly = can_fly
	local controls = entity.driver:get_player_control()
	local velocity = entity.object:get_velocity()
	local speed = math.sqrt(velocity.x * velocity.x + velocity.z * velocity.z)
	if controls.up then
		speed = math.min(entity.max_speed_forward, speed + entity.accel * dtime)
	elseif controls.down then
		speed = math.max(-entity.max_speed_reverse, speed - entity.accel * dtime)
	else
		speed = math.max(0, speed - entity.accel * dtime)
	end
	local yaw = entity.driver:get_look_horizontal()
	entity:set_yaw(yaw - (entity.rotate or 0), 2)
	velocity.x = -math.sin(yaw) * speed
	velocity.z = math.cos(yaw) * speed
	if can_fly then
		if controls.jump then
			velocity.y = 4
		elseif controls.sneak then
			velocity.y = -4
		else
			velocity.y = velocity.y * 0.8
		end
		entity.object:set_acceleration(vector.zero())
	else
		if controls.jump and entity.object:get_pos().y <= ground_y + 1 then
			velocity.y = 6
		end
		entity.object:set_acceleration(vector.new(0, -9.81, 0))
	end
	entity.object:set_velocity(velocity)
	entity:set_animation(math.abs(speed) > 0.01 and moving_animation or stand_animation)
end

math.random = function(minimum, maximum)
	if minimum == nil then
		return 0.5
	end
	if minimum == 1 and maximum == 3 then
		return 2
	end
	if maximum == nil then
		return minimum
	end
	return minimum
end

local movement = dofile("movement.lua")
local gait = dofile("gait.lua")
dofile("init.lua")
local spawn_settings = dofile("spawn.lua")

local function make_item(name, count)
	local stack = {name = name, count = count or 1}

	function stack:get_name()
		return self.count > 0 and self.name or ""
	end

	function stack:take_item()
		self.count = self.count - 1
	end

	function stack:is_empty()
		return self.count <= 0
	end

	return stack
end

local function make_player(name, wielded)
	local player = new_object({x = 0, y = 64, z = 0})
	player.player = true
	player.player_name = name
	player.wielded = wielded or make_item("", 0)
	player.controls = {
		up = false,
		down = false,
		jump = false,
		sneak = false,
		aux1 = false,
	}
	return player
end

local function make_dragon()
	local object = new_object({x = 0, y = 64, z = 0})
	local entity = {
		name = DRAGON_NAME,
		object = object,
		initial_properties = mob_definition.initial_properties,
		health = mob_definition.initial_properties.hp_max,
		state = "stand",
		rotate = 0,
		owner = "",
		tamed = false,
	}

	function entity:set_yaw(yaw)
		self.object:set_yaw(yaw)
	end

	function entity:turn_by(angle)
		self.object:set_yaw(self.object:get_yaw() + angle)
	end

	setmetatable(entity, {__index = mob_definition})
	object.luaentity = entity
	mob_definition.on_spawn(entity)
	return entity
end

local function assert_equal(actual, expected)
	if actual ~= expected then
		error("Forventede " .. tostring(expected) .. ", fik " .. tostring(actual), 2)
	end
end

local function assert_near(actual, expected)
	if math.abs(actual - expected) > 0.0001 then
		error("Forventede " .. tostring(expected) .. ", fik " .. tostring(actual), 2)
	end
end

local function is_tail_bone(bone)
	return bone:match("^tail%d+$") ~= nil
end

local function assert_bone_angles(overrides, bone, angles)
	local override = overrides[bone]
	assert_equal(override ~= nil, true)
	for _, axis in ipairs({"x", "y", "z"}) do
		assert_near(override.rotation.vec[axis], math.rad(angles[axis]))
	end
end

local function assert_gait_pose(overrides, phase, strength)
	local key_count = #gait.keys
	local scaled_phase = phase * key_count
	local first_index = math.floor(scaled_phase) % key_count + 1
	local second_index = first_index % key_count + 1
	local fraction = scaled_phase - math.floor(scaled_phase)
	for bone, neutral in pairs(gait.neutral) do
		if not is_tail_bone(bone) then
			local first = gait.keys[first_index][bone]
			local second = gait.keys[second_index][bone]
			local expected = {}
			for _, axis in ipairs({"x", "y", "z"}) do
				local angle = first[axis] + (second[axis] - first[axis]) * fraction
				expected[axis] = neutral[axis] + (angle - neutral[axis]) * strength
			end
			assert_bone_angles(overrides, bone, expected)
		end
	end
	for bone, angles in pairs(gait.static) do
		if not is_tail_bone(bone) then
			assert_bone_angles(overrides, bone, angles)
		end
	end
end

local function assert_neutral_pose(overrides)
	for bone, angles in pairs(gait.neutral) do
		if not is_tail_bone(bone) then
			assert_bone_angles(overrides, bone, angles)
		end
	end
	for bone, angles in pairs(gait.static) do
		if not is_tail_bone(bone) then
			assert_bone_angles(overrides, bone, angles)
		end
	end
end

local function settings_with(values)
	return {
		get = function(_, name)
			return values[name]
		end,
	}
end

local passed = 0
local failed = 0

local function test(name, callback)
	ground_y = 63
	ceiling_y = nil
	water_y = nil
	creative = false
	messages = {}
	drops = {}
	drive_can_fly = nil
	mod_storage_data = {}
	start_dragon_enabled = true
	start_grounds = {}
	start_spawn_fails = false
	spawn_calls = {}
	start_objects = {}
	forceload_calls = {}
	forceload_free_calls = {}
	forceload_result = true
	emerge_action = nil
	node_changes = {}
	logs = {}
	local ok, err = xpcall(callback, debug.traceback)
	if ok then
		passed = passed + 1
		print("ok - " .. name)
	else
		failed = failed + 1
		print("not ok - " .. name .. "\n" .. err)
	end
end

test("registrerer drage, model og gydeæg", function()
	assert_equal(mob_definition.type, "animal")
	assert_equal(mob_definition.spawn_class, "passive")
	assert_equal(mob_definition.fall_damage, 0)
	assert_equal(mob_definition.visual, "mesh")
	assert_equal(mob_definition.mesh, "dragemod_usynlig.obj")
	assert_equal(mob_definition.visual_size.z, 1)
	assert_equal(mob_definition.animation, nil)
	assert_equal(type(mob_definition.get_animation_speed), "function")
	assert_equal(minetest.registered_entities[VISUAL_NAME] ~= nil, true)
	assert_equal(minetest.registered_entities[VISUAL_NAME].initial_properties.visual, "mesh")
	assert_equal(egg_definition.name, DRAGON_NAME)
	assert_equal(spawn_definition.name, DRAGON_NAME)
	assert_equal(type(join_player_callback), "function")
end)

test("naturlig fremkomst følger får i alle oververdensbiomer", function()
	assert_equal(spawn_definition.biomes, nil)
	assert_equal(spawn_definition.day_toggle, nil)
	assert_equal(spawn_definition.dimension, "overworld")
	assert_equal(spawn_definition.min_light, 9)
	assert_equal(spawn_definition.max_light, minetest.LIGHT_MAX + 1)
	assert_equal(spawn_definition.chance, 120)
	assert_equal(spawn_definition.interval, 30)
	assert_equal(spawn_definition.aoc, 3)
	assert_equal(spawn_definition.soft_cap, nil)
	assert_equal(spawn_definition.min_height, mcl_vars.mg_overworld_min)
	assert_equal(spawn_definition.max_height, mcl_vars.mg_overworld_max)
	assert_equal(mob_definition.can_despawn, false)
end)

test("fremkomstmenuens værdier og standardværdi", function()
	local cases = {
		{value = "ingen", chance = 0},
		{value = "fra", chance = 0},
		{value = "sjaelden", chance = 60},
		{value = "normal", chance = 120},
		{value = "hyppig", chance = 240},
		{value = "overbefolket", chance = 480},
		{value = "ukendt", chance = 120},
	}
	for _, case in ipairs(cases) do
		local definition = spawn_settings.create_definition(
			settings_with({dragemod_fremkomst = case.value}),
			DRAGON_NAME
		)
		assert_equal(definition.chance, case.chance)
	end
end)

test("bestandloftets grænser og validering", function()
	local function cap(value)
		local definition = spawn_settings.create_definition(
			settings_with({dragemod_bestandloft = value}),
			DRAGON_NAME
		)
		return definition.soft_cap
	end
	assert_equal(cap("5"), 5)
	assert_equal(cap("0"), nil)
	assert_equal(cap("2.9"), 2)
	assert_equal(cap("-1"), nil)
	assert_equal(cap("1001"), nil)
	assert_equal(cap("ugyldig"), nil)
end)

test("ingen registrerer ingen naturlig fremkomst", function()
	local calls = 0
	local mobs = {}
	function mobs:spawn_setup(definition)
		calls = calls + 1
	end
	local disabled = spawn_settings.setup(
		mobs,
		settings_with({dragemod_fremkomst = "ingen"}),
		DRAGON_NAME
	)
	assert_equal(disabled, nil)
	assert_equal(calls, 0)
	local enabled = spawn_settings.setup(mobs, settings_with({}), DRAGON_NAME)
	assert_equal(enabled.chance, 120)
	assert_equal(calls, 1)
end)

test("settingtypes deklarerer kun fremkomstindstillingen", function()
	local file = assert(io.open("settingtypes.txt", "r"))
	local content = file:read("*a")
	file:close()
	assert_equal(content:find("dragemod_startdrage", 1, true), nil)
	assert_equal(content:find("dragemod_bestandloft", 1, true), nil)
	assert_equal(content:find("Ingen, sjælden, normal, hyppig eller overbefolket", 1, true) ~= nil, true)
	assert_equal(content:find("enum normal ingen,sjaelden,normal,hyppig,overbefolket", 1, true) ~= nil, true)
end)

test("startdrage er deaktiveret som standard", function()
	start_dragon_enabled = nil
	start_grounds = {{x = 3, y = 63, z = 0}}
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 0)
	assert_equal(mod_storage_data.start_dragon_spawned, nil)
end)

test("første spiller får én tæmmet og sadlet startdrage", function()
	start_grounds = {{x = 0, y = 63, z = 0}, {x = 3, y = 63, z = 0}}
	join_player_callback(make_player("foerste"))
	assert_equal(#spawn_calls, 1)
	assert_equal(spawn_calls[1].name, DRAGON_NAME)
	assert_equal(spawn_calls[1].options.force, true)
	assert_equal(spawn_calls[1].pos.x, 3.5)
	assert_near(spawn_calls[1].pos.y, 64.01)
	assert_equal(spawn_calls[1].pos.z, 0.5)
	local entity = spawn_calls[1].entity
	assert_equal(entity.tamed, true)
	assert_equal(entity.owner, "foerste")
	assert_equal(entity._saddle, true)
	assert_equal(entity.persistent, true)
	assert_equal(entity._start_dragon, true)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
	assert_equal(#node_changes, 0)
	assert_equal(messages[#messages].message, "En tæmmet og sadlet startdrage er fremkommet i nærheden.")
	join_player_callback(make_player("anden"))
	assert_equal(#spawn_calls, 1)
end)

test("aktivering tilsidesætter ældre aflastningsdata", function()
	local dragon = make_dragon()
	dragon.can_despawn = true
	dragon._start_dragon = true
	dragon.persistent = false
	mob_definition.after_activate(dragon)
	assert_equal(dragon.can_despawn, false)
	assert_equal(dragon.persistent, true)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
	assert_equal(mod_storage_data.start_dragon_position ~= "", true)
end)

test("midlertidigt aflæst startdrage dubleres ikke", function()
	start_grounds = {{x = 3, y = 63, z = 0}}
	join_player_callback(make_player("spiller"))
	local entity = spawn_calls[1].entity
	mob_definition.on_deactivate(entity, false)
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 1)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
end)

test("fjernet startdrage genskabes ved næste login", function()
	start_grounds = {{x = 3, y = 63, z = 0}}
	join_player_callback(make_player("spiller"))
	local first = spawn_calls[1]
	first.object:remove()
	assert_equal(mod_storage_data.start_dragon_spawned, 0)
	assert_equal(mod_storage_data.start_dragon_position, "")
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 2)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
	assert_equal(spawn_calls[2].entity ~= first.entity, true)
end)

test("ældre verden uden startdrage får en erstatning", function()
	mod_storage_data.start_dragon_spawned = 1
	start_grounds = {{x = 3, y = 63, z = 0}}
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 1)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
	assert_equal(mod_storage_data.start_dragon_position ~= "", true)
end)

test("ældre positionsdata uden identitet erstattes ikke", function()
	mod_storage_data.start_dragon_spawned = 1
	mod_storage_data.start_dragon_position = "3.5,64.01,0.5"
	mod_storage_data.start_dragon_id = ""
	start_grounds = {{x = 3, y = 63, z = 0}}
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 0)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
	assert_equal(mod_storage_data.start_dragon_position, "3.5,64.01,0.5")
	assert_equal(mod_storage_data.start_dragon_id, "")
	assert_equal(#forceload_free_calls, 1)
end)

test("ældre verden med startdrage dubleres ikke", function()
	local object = mcl_mobs.spawn({x = 3.5, y = 64.01, z = 0.5}, DRAGON_NAME, {force = true})
	object:get_luaentity()._start_dragon = true
	mod_storage_data.start_dragon_spawned = 1
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 1)
	assert_equal(mod_storage_data.start_dragon_position ~= "", true)
end)

test("login aktiverer og frigiver den gemte startdrageblok", function()
	local position = {x = 100.5, y = 64.01, z = 100.5}
	local object = mcl_mobs.spawn(position, DRAGON_NAME, {force = true})
	local entity = object:get_luaentity()
	entity._start_dragon = true
	entity._start_dragon_id = "7"
	mod_storage_data.start_dragon_spawned = 1
	mod_storage_data.start_dragon_position = minetest.pos_to_string(position)
	mod_storage_data.start_dragon_id = "7"
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 1)
	assert_equal(#forceload_calls, 1)
	assert_equal(forceload_calls[1].pos.x, position.x)
	assert_equal(forceload_calls[1].pos.y, position.y)
	assert_equal(forceload_calls[1].pos.z, position.z)
	assert_equal(forceload_calls[1].transient, true)
	assert_equal(#forceload_free_calls, 1)
	assert_equal(forceload_free_calls[1].transient, true)
end)

test("emerge-fejl erstatter ikke startdragen og kan prøves igen", function()
	mod_storage_data.start_dragon_spawned = 1
	mod_storage_data.start_dragon_position = "3.5,64.01,0.5"
	mod_storage_data.start_dragon_id = "7"
	start_grounds = {{x = 3, y = 63, z = 0}}
	emerge_action = minetest.EMERGE_ERRORED
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 0)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
	assert_equal(mod_storage_data.start_dragon_id, "7")
	assert_equal(#forceload_free_calls, 1)
	emerge_action = nil
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 0)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
	assert_equal(mod_storage_data.start_dragon_id, "7")
	assert_equal(#forceload_calls, 2)
end)

test("en startdracedublet fjernes uden at rydde originalen", function()
	local original = make_dragon()
	original._start_dragon = true
	mob_definition.after_activate(original)
	local stored_id = mod_storage_data.start_dragon_id
	assert_equal(stored_id ~= "", true)
	local duplicate = make_dragon()
	duplicate._start_dragon = true
	mob_definition.after_activate(duplicate)
	assert_equal(duplicate._start_dragon, false)
	assert_equal(duplicate.object.removed, true)
	assert_equal(mod_storage_data.start_dragon_id, stored_id)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
	assert_equal(original.object.removed ~= true, true)
end)

test("startdrage kan deaktiveres", function()
	start_dragon_enabled = false
	start_grounds = {{x = 3, y = 63, z = 0}}
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 0)
	assert_equal(mod_storage_data.start_dragon_spawned, nil)
end)

test("mislykket startdrage kan prøves igen ved næste login", function()
	start_grounds = {{x = 3, y = 63, z = 0}}
	start_spawn_fails = true
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 1)
	assert_equal(mod_storage_data.start_dragon_spawned, nil)
	start_spawn_fails = false
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 2)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
end)

test("startdrage rydder en lille platform når naturlig plads er blokeret", function()
	start_grounds = {{x = 3, y = 63, z = 0}}
	ceiling_y = 64
	join_player_callback(make_player("spiller"))
	assert_equal(#spawn_calls, 1)
	assert_equal(#node_changes, 36)
	assert_equal(node_changes[1].name, "mcl_core:stone")
	assert_equal(node_changes[2].name, "air")
	assert_equal(spawn_calls[1].pos.x, 3.5)
	assert_near(spawn_calls[1].pos.y, 64.01)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
end)

test("startdrage bygger en platform når fast grund mangler", function()
	local player = make_player("spiller")
	player:set_pos({x = 10, y = 70, z = 10})
	join_player_callback(player)
	assert_equal(#spawn_calls, 1)
	assert_equal(#node_changes, 36)
	assert_equal(spawn_calls[1].pos.x, 13.5)
	assert_near(spawn_calls[1].pos.y, 70.01)
	assert_equal(spawn_calls[1].pos.z, 10.5)
	assert_equal(mod_storage_data.start_dragon_spawned, 1)
end)

test("initialiserer gang og ridningsparametre", function()
	local dragon = make_dragon()
	assert_equal(dragon._flying, false)
	assert_equal(dragon._landing, false)
	assert_equal(dragon.max_speed_forward, 6)
	assert_equal(dragon._ride_pose, "ground")
	assert_equal(dragon.driver_eye_offset.y, 20)
	assert_equal(dragon.driver_scale.x, 1)
	assert_near(movement.ground_distance(dragon), 0)
end)

test("letter, overgår til landing og lander på fast grund", function()
	local dragon = make_dragon()
	movement.set_flight(dragon, true)
	assert_equal(dragon._flying, true)
	assert_equal(dragon.fly, true)
	assert_near(dragon.object:get_velocity().y, 3.5)
	dragon.object.pos.y = 70
	movement.set_flight(dragon, false)
	assert_equal(dragon._flying, false)
	assert_equal(dragon._landing, true)
	assert_equal(dragon.fly, true)
	dragon.object.pos.y = 64
	dragon._flight_time = 1
	dragon.object:set_velocity(vector.new(0, -2, 0))
	local skip = movement.update(dragon, 0.1)
	assert_equal(skip, false)
	assert_equal(dragon._landing, false)
	assert_equal(dragon.fly, false)
	assert_equal(dragon.state, "stand")
end)

test("ridning skifter flyvning med specialtasten og lander kontrolleret", function()
	local dragon = make_dragon()
	local player = make_player("rytter")
	dragon.driver = player
	player.controls.aux1 = true
	local skip, event = movement.update_ridden(dragon, 0.1)
	assert_equal(skip, false)
	assert_equal(event, "takeoff")
	assert_equal(dragon._flying, true)
	assert_equal(dragon.max_speed_forward, 25)
	assert_equal(dragon.max_speed_reverse, 25)
	player.controls.aux1 = false
	movement.update_ridden(dragon, 0.1)
	dragon.object.pos.y = 70
	player.controls.aux1 = true
	_, event = movement.update_ridden(dragon, 0.1)
	assert_equal(event, "landing")
	assert_equal(dragon._landing, true)
	player.controls.aux1 = false
	dragon.object.pos.y = 64
	dragon.object:set_velocity(vector.new(0, -1, 0))
	_, event = movement.update_ridden(dragon, 0.1)
	assert_equal(event, "landed")
	assert_equal(dragon._landing, false)
	assert_equal(dragon.fly, false)
end)

test("rytterflyvning bevarer spillets hurtige hastighed efter væsenmotorens dæmpning", function()
	local dragon = make_dragon()
	local player = make_player("rytter")
	dragon.driver = player
	dragon._flying = true
	local function step()
		local velocity = dragon.object:get_velocity()
		dragon.object:set_velocity(vector.new(velocity.x * 0.7, velocity.y, velocity.z * 0.7))
		movement.update_ridden(dragon, 0.1)
	end
	player.controls.up = true
	player.controls.jump = true
	for _ = 1, 25 do
		step()
	end
	local velocity = dragon.object:get_velocity()
	assert_near(velocity.z, 25)
	assert_near(velocity.y, 25)
	player.controls.up = false
	player.controls.jump = false
	for _ = 1, 25 do
		step()
	end
	velocity = dragon.object:get_velocity()
	assert_near(velocity.z, 0)
	assert_near(velocity.y, 0)
end)

test("specialtasten afbryder en igangværende landing", function()
	local dragon = make_dragon()
	local player = make_player("rytter")
	dragon.driver = player
	dragon.object.pos.y = 70
	movement.set_flight(dragon, true)
	movement.set_flight(dragon, false)
	assert_equal(dragon._landing, true)
	player.controls.aux1 = true
	local _, event = movement.update_ridden(dragon, 0.1)
	assert_equal(event, "takeoff")
	assert_equal(dragon._flying, true)
	assert_equal(dragon._landing, false)
end)

test("vilde drager letter autonomt når timeren udløber", function()
	local dragon = make_dragon()
	dragon.tamed = false
	dragon._flight_timer = 0
	local skip = movement.update(dragon, 0.1)
	assert_equal(skip, false)
	assert_equal(dragon._flying, true)
	assert_equal(dragon.fly, true)
end)

test("tæmmede drager letter ikke autonomt uden rytter", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon._flight_timer = 0
	local skip = movement.update(dragon, 0.1)
	assert_equal(skip, true)
	assert_equal(dragon._flying, false)
end)

test("fire fodringer tæmmer dragen til spilleren", function()
	local dragon = make_dragon()
	local food = make_item(FOOD, 4)
	local player = make_player("spiller", food)
	for index = 1, 4 do
		mob_definition.on_rightclick(dragon, player)
	end
	assert_equal(food.count, 0)
	assert_equal(dragon.tamed, true)
	assert_equal(dragon.owner, "spiller")
	assert_equal(dragon._tame_progress, nil)
end)

test("ejer kan montere sadel, stige op og stige ned", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	local player = make_player("spiller", make_item(SADDLE, 1))
	mob_definition.on_rightclick(dragon, player)
	assert_equal(dragon._saddle, true)
	assert_equal(player.wielded.count, 0)
	player.wielded = make_item("", 0)
	mob_definition.on_rightclick(dragon, player)
	assert_equal(dragon.driver, player)
	local anchor = dragon._ride_anchor
	assert_equal(anchor ~= nil, true)
	assert_equal(dragon._visual ~= nil, true)
	local anchor_parent, anchor_bone, anchor_position, anchor_rotation = anchor:get_attach()
	assert_equal(anchor_parent, dragon._visual)
	assert_equal(anchor_bone, "body")
	assert_near(anchor_position.y, gait.rider_offset)
	assert_near(anchor_rotation.x, -90)
	local parent, _, position = player:get_attach()
	assert_equal(parent, anchor)
	assert_near(position.y, 0)
	assert_near(player.eye_offset.y, 20)
	assert_near(player.eye_offset_third.z, -5)
	assert_near(player.eye_offset_third_front.z, -5)
	assert_equal(anchor:get_luaentity().driver, player)
	minetest.registered_entities[RIDE_ANCHOR_NAME].on_step(anchor:get_luaentity())
	assert_equal(anchor.removed ~= true, true)
	mob_definition.on_rightclick(dragon, player)
	assert_equal(dragon.driver, nil)
	assert_equal(player:get_attach(), nil)
	assert_near(player.eye_offset.y, 0)
	assert_near(player.eye_offset_third.z, 0)
	assert_near(player.eye_offset_third_front.z, 0)
	assert_equal(anchor:get_luaentity().driver, nil)
	assert_equal(dragon._ride_anchor, anchor)
	mob_definition.on_rightclick(dragon, player)
	assert_equal(dragon.driver, player)
	assert_near(player.eye_offset_third.z, -5)
	assert_near(player.eye_offset_third_front.z, -5)
end)

test("synlig model videresender ét højreklik til dragen", function()
	local definition = minetest.registered_entities[VISUAL_NAME]
	local properties = definition.initial_properties
	assert_equal(properties.pointable, true)
	assert_equal(properties.selectionbox.rotate, true)
	local expected = {-7.406, 0.693, -9.231, 7.406, 6.967, 6.933}
	for index, value in ipairs(expected) do
		assert_near(properties.selectionbox[index], value)
	end
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	dragon._saddle = true
	dragon.do_custom(dragon, 0)
	local player = make_player("spiller")
	local calls = 0
	dragon.object.right_click = function(_, clicker)
		calls = calls + 1
		mob_definition.on_rightclick(dragon, clicker)
	end
	local visual_entity = dragon._visual:get_luaentity()
	definition.on_rightclick(visual_entity, player)
	assert_equal(calls, 1)
	assert_equal(dragon.driver, player)
	definition.on_rightclick(visual_entity, player)
	assert_equal(calls, 2)
	assert_equal(dragon.driver, nil)
	assert_equal(player:get_attach(), nil)
end)

test("ridning ændrer ikke spillerens FOV", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	dragon._saddle = true
	local player = make_player("spiller")
	player:set_fov(1.2, true, 0.4)
	mob_definition.on_rightclick(dragon, player)
	assert_near(player.fov, 1.2)
	assert_equal(player.fov_is_multiplier, true)
	assert_near(player.fov_transition, 0.4)
	mob_definition.on_rightclick(dragon, player)
	assert_near(player.fov, 1.2)
	assert_equal(player.fov_is_multiplier, true)
	assert_near(player.fov_transition, 0.4)
	player:set_fov(0)
	mob_definition.on_rightclick(dragon, player)
	assert_near(player.fov, 0)
	mob_definition.on_rightclick(dragon, player)
	assert_near(player.fov, 0)
	assert_equal(player.fov_is_multiplier, false)
	assert_near(player.fov_transition, 0)
end)

test("rytteranker genvedhæftes til body uden gentagne spilleropdateringer", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	dragon._saddle = true
	local player = make_player("spiller")
	mob_definition.on_rightclick(dragon, player)
	local anchor = dragon._ride_anchor
	anchor:set_attach(dragon.object, "", {x = 0, y = 35, z = 0}, vector.zero())
	player:set_attach(anchor, "", {x = 0, y = 10, z = 0}, vector.zero())
	anchor:get_luaentity()._configured_ride_pose = dragon._ride_pose
	mob_definition.do_custom(dragon, 0.1)
	local parent, bone, offset, rotation = anchor:get_attach()
	assert_equal(parent, dragon._visual)
	assert_equal(bone, "body")
	assert_near(offset.y, gait.rider_offset)
	assert_near(rotation.x, -90)
	local player_parent, _, player_offset = player:get_attach()
	assert_equal(player_parent, anchor)
	assert_near(player_offset.y, 0)
	local player_attach_calls = player.attach_calls
	local player_eye_offset_calls = player.eye_offset_calls
	local anchor_attach_calls = anchor.attach_calls
	mob_definition.do_custom(dragon, 0.1)
	assert_equal(player.attach_calls, player_attach_calls)
	assert_equal(player.eye_offset_calls, player_eye_offset_calls)
	assert_equal(anchor.attach_calls, anchor_attach_calls)
end)

test("højreklik med tom hånd stiger af uden entitetsklik", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	dragon._saddle = true
	local player = make_player("spiller")
	player.controls.RMB = true
	mob_definition.on_rightclick(dragon, player)
	assert_equal(dragon.driver, player)
	mob_definition.do_custom(dragon, 0.1)
	assert_equal(dragon.driver, player)
	player.controls.RMB = false
	mob_definition.do_custom(dragon, 0.1)
	player.controls.RMB = true
	mob_definition.do_custom(dragon, 0.1)
	assert_equal(dragon.driver, nil)
	assert_equal(player:get_attach(), nil)
	assert_equal(dragon._ride_anchor:get_luaentity().driver, nil)
end)

test("højreklik med en genstand stiger ikke af", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	dragon._saddle = true
	local player = make_player("spiller")
	mob_definition.on_rightclick(dragon, player)
	mob_definition.do_custom(dragon, 0.1)
	player.wielded = make_item(FOOD, 1)
	player.controls.RMB = true
	mob_definition.do_custom(dragon, 0.1)
	assert_equal(dragon.driver, player)
	player.controls.RMB = false
	mob_definition.do_custom(dragon, 0.1)
	player.wielded = make_item("", 0)
	player.controls.RMB = true
	mob_definition.do_custom(dragon, 0.1)
	assert_equal(dragon.driver, nil)
end)

test("rytteranker rydder fører ved direkte afstigning", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	dragon._saddle = true
	local player = make_player("spiller")
	mob_definition.on_rightclick(dragon, player)
	local anchor = dragon._ride_anchor
	assert_equal(anchor ~= nil, true)
	player:set_detach()
	assert_equal(dragon.driver, nil)
	assert_equal(anchor:get_luaentity().driver, nil)
	assert_equal(player:get_attach(), nil)
end)

test("en anden spiller kan ikke ride ejerens drage", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "ejer"
	dragon._saddle = true
	local player = make_player("anden")
	mob_definition.on_rightclick(dragon, player)
	assert_equal(dragon.driver, nil)
	assert_equal(messages[#messages].message, "Kun dragens ejer kan ride den.")
end)

test("den synlige model følger væsenets flyveanimation", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	assert_equal(visual ~= nil, true)
	assert_equal(visual:get_attach(), dragon.object)
	assert_equal(visual.attach_offset.y, gait.ground_offset)
	dragon._flying = true
	dragon._current_animation = "fly"
	local entity = visual:get_luaentity()
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_equal(visual.attach_offset.y, -30)
	assert_equal(visual.animation_range.x, 0)
	assert_equal(visual.animation_range.y, 20)
	assert_equal(visual.animation_speed, 18)
end)

test("flyveanimationen loftes ved vandret topfart men ikke ved lavere hastighed", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local entity = visual:get_luaentity()
	dragon._flying = true
	dragon._current_animation = "fly"
	dragon.object:set_velocity(vector.new(0, 25, 25))
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_equal(visual.animation_range.x, 0)
	assert_equal(visual.animation_range.y, 20)
	assert_equal(visual.animation_speed, 20)
	dragon.object:set_velocity(vector.new(0, 0, 2))
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_near(visual.animation_speed, 9)
	dragon.object:set_velocity(vector.new(0, 25, 0))
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_equal(visual.animation_speed, 18)
end)

test("jordstilling følger målte gangnøgler og har stille vinger", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local entity = visual:get_luaentity()
	dragon._current_animation = "walk"
	dragon.object:set_velocity(vector.new(0, 0, 2.5))
	for _ = 1, 5 do
		minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	end
	assert_equal(visual.animation_range.x, 0)
	assert_equal(visual.animation_range.y, 0)
	assert_equal(visual.animation_speed, 0)
	assert_equal(visual.attach_offset.y, gait.ground_offset)
	assert_near(entity._walk_phase, 5 / 12)
	assert_near(entity._walk_strength, 1)
	assert_gait_pose(visual.bone_overrides, 5 / 12, 1)
	local wing_angle = visual.bone_overrides["wingbone2left"].rotation.vec.y
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_near(visual.bone_overrides["wingbone2left"].rotation.vec.y, wing_angle)
end)

test("halebølgen følger sin egen fase gennem hele halekæden", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local entity = visual:get_luaentity()
	dragon._current_animation = "walk"
	dragon.object:set_velocity(vector.new(0, 0, 2.5))
	for _ = 1, 5 do
		minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	end
	assert_gait_pose(visual.bone_overrides, 5 / 12, 1)
	local first = {}
	for index = 1, 12 do
		local override = visual.bone_overrides["tail" .. index]
		assert(override ~= nil, "Haleknogle mangler: " .. index)
		first[index] = override.rotation.vec.x
	end
	entity._walk_phase = 0.75
	entity._tail_phase = 0.75
	entity._pose_timer = 0.08
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0)
	assert_gait_pose(visual.bone_overrides, 0.75, 1)
	local changed = false
	for index = 1, 12 do
		local second = visual.bone_overrides["tail" .. index].rotation.vec.x
		if math.abs(second - first[index]) > 0.0001 then
			changed = true
		end
	end
	assert_equal(changed, true)
end)

test("gangfasen følger den effektive skridtlængde uden loft", function()
	local cases = {
		{speed = 0.6, expected = 0.24},
		{speed = 1.2, expected = 0.24},
		{speed = 2.4, expected = 0.24},
		{speed = 6, expected = 0.6},
	}
	for _, case in ipairs(cases) do
		local dragon = make_dragon()
		mob_definition.after_activate(dragon)
		local entity = dragon._visual:get_luaentity()
		dragon._current_animation = "stand"
		dragon.object:set_velocity(vector.zero())
		minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
		entity._walk_phase = 0
		entity._walk_strength = math.min(1, case.speed / 2.4)
		dragon._current_animation = "walk"
		dragon.object:set_velocity(vector.new(0, 0, case.speed))
		minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
		assert_near(entity._walk_phase, case.expected)
	end
end)

test("gang og neutralstilling blendes efter hastighed", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local entity = visual:get_luaentity()
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_neutral_pose(visual.bone_overrides)
	entity._walk_strength = 0.5
	dragon.object:set_velocity(vector.new(0, 0, 1.2))
	local dtime = 0.25 / (1.2 * gait.stance_fraction / (gait.stride_blocks * 0.5))
	minetest.registered_entities[VISUAL_NAME].on_step(entity, dtime)
	assert_near(entity._walk_phase, 0.25)
	assert_near(entity._walk_strength, 0.5)
	assert_gait_pose(visual.bone_overrides, 0.25, 0.5)
	dragon.object:set_velocity(vector.zero())
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_neutral_pose(visual.bone_overrides)
end)

test("overgang til flyvning rydder jordstilling og genoptager loftede flyveframes", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local entity = visual:get_luaentity()
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_equal(visual.bone_overrides["wingbone1left"] ~= nil, true)
	dragon._flying = true
	dragon._current_animation = "fly"
	dragon.object:set_velocity(vector.new(0, 25, 25))
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_equal(visual.animation_range.x, 0)
	assert_equal(visual.animation_range.y, 20)
	assert_equal(visual.animation_speed, 20)
	assert_equal(visual.attach_offset.y, -30)
	for bone, override in pairs(visual.bone_overrides) do
		assert_equal(override, nil, bone)
	end
end)

test("landing genaktiverer neutralstilling og gang efter flyvning", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local entity = visual:get_luaentity()
	dragon._flying = true
	dragon._current_animation = "fly"
	dragon.object:set_velocity(vector.new(0, 25, 25))
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	dragon._flying = false
	dragon._landing = false
	dragon._current_animation = "stand"
	dragon.object:set_velocity(vector.zero())
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	assert_equal(visual.animation_range.x, 0)
	assert_equal(visual.animation_range.y, 0)
	assert_equal(visual.animation_speed, 0)
	assert_equal(visual.attach_offset.y, gait.ground_offset)
	assert_neutral_pose(visual.bone_overrides)
	dragon.object:set_velocity(vector.new(0, 0, 2.5))
	for _ = 1, 5 do
		minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	end
	assert_near(entity._walk_phase, 5 / 12)
	assert_gait_pose(visual.bone_overrides, 5 / 12, 1)
end)

test("den synlige model beholder farver inde i blokke og genoptager minimum belysning", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local entity = visual:get_luaentity()
	visual:set_pos({x = 0, y = ground_y, z = 0})
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	local properties = visual:get_properties()
	assert_equal(properties.glow, minetest.LIGHT_MAX)
	assert_equal(properties.shaded, false)
	visual:set_pos({x = 0, y = ground_y + 1, z = 0})
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	properties = visual:get_properties()
	assert_equal(properties.glow, 12)
	assert_equal(properties.shaded, true)
end)

test("død giver sadlen som bytte og fjerner model og rytteranker", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	dragon._saddle = true
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local collar = dragon._collar
	assert_equal(collar ~= nil, true)
	local player = make_player("spiller")
	mob_definition.on_rightclick(dragon, player)
	local anchor = dragon._ride_anchor
	assert_equal(anchor ~= nil, true)
	mob_definition.on_die(dragon, dragon.object:get_pos())
	assert_equal(drops[1].name, SADDLE)
	assert_equal(visual.removed, true)
	assert_equal(dragon._visual, nil)
	assert_equal(collar.removed, true)
	assert_equal(dragon._collar, nil)
	assert_equal(anchor.removed, true)
	assert_equal(dragon._ride_anchor, nil)
	assert_equal(dragon.driver, nil)
end)

test("rytter kan gå og hoppe uden at aktivere flyvning", function()
	local dragon = make_dragon()
	local player = make_player("rytter")
	dragon.driver = player
	player.controls.up = true
	local skip = movement.update_ridden(dragon, 0.5)
	assert_equal(skip, false)
	assert_equal(dragon.fly, false)
	assert_near(dragon.object:get_velocity().z, 3)
	assert_equal(dragon.max_speed_forward, 6)
	player.controls.up = false
	player.controls.jump = true
	movement.update_ridden(dragon, 0.1)
	assert_near(dragon.object:get_velocity().y, 6)
	assert_equal(dragon.fly, false)
end)

test("vild drage overlader almindelig gang til væsenmotoren", function()
	local dragon = make_dragon()
	dragon.tamed = false
	dragon._flight_timer = 20
	local skip = movement.update(dragon, 0.1)
	assert_equal(skip, true)
	assert_equal(dragon.fly, false)
	assert_equal(dragon._flying, false)
end)

test("aktiv flyvning afbrydes ikke af vegetation", function()
	local dragon = make_dragon()
	dragon._flying = true
	dragon.fly = true
	dragon.standing_in = "mcl_core:leaves"
	assert_equal(dragon.flight_check(dragon), true)
	dragon.fly = false
	assert_equal(dragon.flight_check(dragon), false)
end)

test("ryttergang bevarer seks blokke pr. sekund efter væsenmotorens dæmpning", function()
	local dragon = make_dragon()
	local player = make_player("rytter")
	dragon.driver = player
	player.controls.up = true
	for _ = 1, 30 do
		local velocity = dragon.object:get_velocity()
		dragon.object:set_velocity(vector.new(velocity.x * 0.7, velocity.y, velocity.z * 0.7))
		movement.update_ridden(dragon, 0.1)
	end
	assert_near(dragon.object:get_velocity().z, 6)
	assert_equal(dragon._swimming, false)
end)

test("rytter og kamera følger bodyknoglen mellem gang og flyvning", function()
	local dragon = make_dragon()
	dragon.tamed = true
	dragon.owner = "spiller"
	dragon._saddle = true
	local player = make_player("spiller")
	mob_definition.on_rightclick(dragon, player)
	local anchor = dragon._ride_anchor
	local parent, _, position = player:get_attach()
	assert_equal(parent, anchor)
	assert_near(position.y, 0)
	assert_near(player.eye_offset.y, 20)
	assert_near(player.eye_offset_third.z, -5)
	assert_near(player.eye_offset_third_front.z, -5)
	dragon._flying = true
	mob_definition.do_custom(dragon, 0.1)
	parent, _, position = player:get_attach()
	assert_equal(parent, anchor)
	assert_near(position.y, 0)
	assert_near(player.eye_offset.y, 10)
	assert_near(player.eye_offset_third.z, -5)
	assert_near(player.eye_offset_third_front.z, -5)
	local anchor_parent, anchor_bone, anchor_position, anchor_rotation = anchor:get_attach()
	assert_equal(anchor_parent, dragon._visual)
	assert_equal(anchor_bone, "body")
	assert_near(anchor_position.y, gait.rider_offset)
	assert_near(anchor_rotation.x, -90)
end)

test("rytter svømmer med direkte hastighed og oprindelige frames", function()
	water_y = 64
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local visual_entity = visual:get_luaentity()
	minetest.registered_entities[VISUAL_NAME].on_step(visual_entity, 0.1)
	local player = make_player("rytter")
	dragon.driver = player
	player.controls.up = true
	player.controls.jump = true
	for _ = 1, 30 do
		local velocity = dragon.object:get_velocity()
		dragon.object:set_velocity(vector.new(velocity.x * 0.7, velocity.y, velocity.z * 0.7))
		movement.update_ridden(dragon, 0.1)
	end
	assert_equal(dragon._swimming, true)
	assert_equal(dragon.fly, false)
	assert_near(dragon.object:get_velocity().z, 6)
	assert_near(dragon.object:get_velocity().y, 3)
	assert_equal(dragon._ride_pose, "flight")
	assert_equal(dragon.driver_eye_offset.y, 10)
	minetest.registered_entities[VISUAL_NAME].on_step(visual_entity, 0.1)
	assert_equal(visual.attach_offset.y, -30)
	assert_equal(visual.animation_range.x, 0)
	assert_equal(visual.animation_range.y, 20)
	assert_equal(visual.animation_speed, 20)
	for bone, override in pairs(visual.bone_overrides) do
		assert_equal(override, nil, bone)
	end
end)

test("vild drage svømmer i stedet for at lette fra vand", function()
	water_y = 64
	local dragon = make_dragon()
	dragon._flight_timer = 0
	local skip = movement.update(dragon, 0.1)
	assert_equal(skip, false)
	assert_equal(dragon._swimming, true)
	assert_equal(dragon._flying, false)
	assert_equal(dragon.fly, false)
	assert_near(dragon.object:get_velocity().z, 3)
	assert_equal(dragon._current_animation, "fly")
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	minetest.registered_entities[VISUAL_NAME].on_step(visual:get_luaentity(), 0.1)
	assert_equal(visual.attach_offset.y, -30)
	assert_equal(visual.animation_range.x, 0)
	assert_equal(visual.animation_range.y, 20)
end)

test("tæmmet drage får et oplyst halsbånd om neck1 og mister det som vild", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	assert_equal(dragon._collar, nil)
	dragon.tamed = true
	mob_definition.do_custom(dragon, 0)
	local collar = dragon._collar
	assert_equal(collar ~= nil, true)
	local parent, bone = collar:get_attach()
	assert_equal(parent, dragon._visual)
	assert_equal(bone, "neck1")
	assert_equal(collar:get_properties().mesh, "dragemod_halsbaand.obj")
	local collar_scale = collar:get_properties().visual_size
	assert_equal(collar_scale.x, 1.25)
	assert_equal(collar_scale.y, 1.25)
	assert_equal(collar_scale.z, 1.25)
	local visual = dragon._visual
	local visual_scale = visual:get_properties().visual_size
	assert_equal(visual_scale.x, 3)
	assert_equal(collar_scale.x * visual_scale.x, 3.75)
	visual:set_pos({x = 0, y = ground_y, z = 0})
	minetest.registered_entities[VISUAL_NAME].on_step(visual:get_luaentity(), 0.1)
	local collar_entity = collar:get_luaentity()
	minetest.registered_entities[COLLAR_NAME].on_step(collar_entity)
	assert_equal(collar:get_properties().glow, minetest.LIGHT_MAX)
	assert_equal(collar:get_properties().shaded, false)
	visual:set_pos({x = 0, y = ground_y + 1, z = 0})
	minetest.registered_entities[VISUAL_NAME].on_step(visual:get_luaentity(), 0.1)
	minetest.registered_entities[COLLAR_NAME].on_step(collar_entity)
	assert_equal(collar:get_properties().glow, 12)
	assert_equal(collar:get_properties().shaded, true)
	dragon.tamed = false
	mob_definition.do_custom(dragon, 0)
	assert_equal(collar.removed, true)
	assert_equal(dragon._collar, nil)
end)

test("sadel skifter halsbåndet mellem rød og guld", function()
	local dragon = make_dragon()
	dragon.tamed = true
	mob_definition.do_custom(dragon, 0)
	local collar = dragon._collar
	assert_equal(collar ~= nil, true)
	local collar_entity = collar:get_luaentity()
	minetest.registered_entities[COLLAR_NAME].on_step(collar_entity)
	assert_equal(collar:get_properties().textures[1], "dragemod_halsbaand.png")
	dragon._saddle = true
	mob_definition.do_custom(dragon, 0)
	minetest.registered_entities[COLLAR_NAME].on_step(collar_entity)
	assert_equal(collar:get_properties().textures[1], "dragemod_sadel.png")
	dragon._saddle = false
	mob_definition.do_custom(dragon, 0)
	minetest.registered_entities[COLLAR_NAME].on_step(collar_entity)
	assert_equal(collar:get_properties().textures[1], "dragemod_halsbaand.png")
end)

test("halen bruger samme hvileanimation i hvile og gang", function()
	local dragon = make_dragon()
	mob_definition.after_activate(dragon)
	local visual = dragon._visual
	local entity = visual:get_luaentity()
	local function tail_angles()
		local result = {}
		for index = 1, 12 do
			local bone = "tail" .. index
			local override = visual.bone_overrides[bone]
			assert_equal(override ~= nil, true)
			local base = gait.static[bone] or gait.neutral[bone]
			result[index] = math.deg(override.rotation.vec.x) - base.x
		end
		return result
	end
	local function pose_at(phase, speed, strength)
		dragon.object:set_velocity(vector.new(0, 0, speed))
		entity._walk_strength = strength
		entity._tail_phase = phase
		entity._pose_timer = 0.08
		minetest.registered_entities[VISUAL_NAME].on_step(entity, 0)
		return tail_angles()
	end
	dragon.object:set_velocity(vector.zero())
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.1)
	local first = tail_angles()
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.4)
	local second = tail_angles()
	local moved = false
	for index = 1, 12 do
		assert(math.abs(second[index]) <= 2.4001, "Hvilehalens udsving er for stort")
		if math.abs(second[index] - first[index]) > 0.0001 then
			moved = true
		end
	end
	assert_equal(moved, true)
	local idle = pose_at(0.25, 0, 0)
	local walking = pose_at(0.25, 2.5, 1)
	for index = 1, 12 do
		assert_near(walking[index], idle[index])
		assert(math.abs(walking[index]) <= 2.4001, "Ganghalens udsving er for stort")
	end
	entity._walk_phase = 0
	entity._walk_strength = 1
	entity._tail_phase = 0
	dragon.object:set_velocity(vector.new(0, 0, 2.5))
	minetest.registered_entities[VISUAL_NAME].on_step(entity, 0.4)
	assert_near(entity._tail_phase, 0.1)
end)

print(string.format("%d afprøvninger bestået, %d fejlede", passed, failed))
if failed > 0 then
	error("Testkørslen fejlede")
end
