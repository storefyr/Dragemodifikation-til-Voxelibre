local S = minetest.get_translator("dragemod")
local mod_path = minetest.get_modpath("dragemod")
local movement = dofile(mod_path .. "/movement.lua")
local gait = dofile(mod_path .. "/gait.lua")

local DRAGON_NAME = "dragemod:drage"
local VISUAL_NAME = "dragemod:drage_visual"
local COLLAR_NAME = "dragemod:drage_halsbaand"
local RIDE_ANCHOR_NAME = "dragemod:drage_rytter"
local RIDE_ANCHOR_OFFSET = {x = 0, y = gait.rider_offset, z = 0}
local RIDE_ANCHOR_ROTATION = {x = -90, y = 0, z = 0}
local RIDE_THIRD_PERSON_EYE_OFFSET = {x = 0, y = 0, z = -5}
local FOOD = "mcl_mobitems:beef"
local SADDLE = "mcl_mobitems:saddle"
local FLIGHT_VISUAL_OFFSET = {x = 0, y = -30, z = 0}
local GROUND_VISUAL_OFFSET = {x = 0, y = gait.ground_offset, z = 0}
local TAME_FOOD_COUNT = 4
local START_SETTING = "dragemod_startdrage"
local START_STORAGE_KEY = "start_dragon_spawned"
local START_POSITION_KEY = "start_dragon_position"
local START_ID_KEY = "start_dragon_id"
local START_NEXT_ID_KEY = "start_dragon_next_id"
local MAX_FLY_ANIMATION_SPEED = 20
local MINIMUM_MODEL_GLOW = 12
local TAIL_IDLE_AMPLITUDE = gait.tail_idle_amplitude
local TAIL_WALK_AMPLITUDE = gait.tail_walk_amplitude
local TAIL_IDLE_FREQUENCY = gait.tail_idle_frequency
local TAIL_PHASE_STEP = gait.tail_phase_step
local DRAGON_ANIMATION = {
	stand_speed = 4,
	stand_start = 0,
	stand_end = 20,
	walk_speed = 8,
	walk_start = 0,
	walk_end = 20,
	run_speed = 12,
	run_start = 0,
	run_end = 20,
	fly_speed = 18,
	fly_start = 0,
	fly_end = 20,
}
local TAIL_BONES = {
	"tail1",
	"tail2",
	"tail3",
	"tail4",
	"tail5",
	"tail6",
	"tail7",
	"tail8",
	"tail9",
	"tail10",
	"tail11",
	"tail12",
}
local GAIT_BONES = {
	"arm.upper.left",
	"arm.middle.left",
	"hand.left",
	"arm.upper.right",
	"arm.middle.right",
	"hand.right",
	"leg.upper.left",
	"leg.middle.left",
	"foot.left",
	"leg.upper.right",
	"leg.middle.right",
	"foot.right",
}
local GROUND_BONES = {
	"body",
	"neck1",
	"head",
	"tail1",
	"tail2",
	"tail3",
	"tail4",
	"tail5",
	"tail6",
	"tail7",
	"tail8",
	"tail9",
	"tail10",
	"tail11",
	"tail12",
	"wingbone1left",
	"wingbone1right",
	"wingbone2left",
	"wingbone2right",
	"arm.upper.left",
	"arm.middle.left",
	"hand.left",
	"arm.upper.right",
	"arm.middle.right",
	"hand.right",
	"leg.upper.left",
	"leg.middle.left",
	"foot.left",
	"leg.upper.right",
	"leg.middle.right",
	"foot.right",
}
local mod_storage = minetest.get_mod_storage()

local function store_start_dragon(object)
	local pos = object:get_pos()
	if pos then
		mod_storage:set_string(START_POSITION_KEY, minetest.pos_to_string(pos))
	end
	mod_storage:set_int(START_STORAGE_KEY, 1)
end

local function clear_start_dragon()
	mod_storage:set_int(START_STORAGE_KEY, 0)
	mod_storage:set_string(START_POSITION_KEY, "")
	mod_storage:set_string(START_ID_KEY, "")
end

local function next_start_dragon_id()
	local id = mod_storage:get_int(START_NEXT_ID_KEY) + 1
	mod_storage:set_int(START_NEXT_ID_KEY, id)
	return tostring(id)
end

local function claim_start_dragon(self)
	local stored_id = mod_storage:get_string(START_ID_KEY)
	local entity_id = self._start_dragon_id
	if stored_id == "" then
		entity_id = entity_id or next_start_dragon_id()
		self._start_dragon_id = entity_id
		mod_storage:set_string(START_ID_KEY, entity_id)
		return true
	end
	if entity_id == stored_id then
		return true
	end
	self._start_dragon = false
	self.object:remove()
	return false
end

local function remove_collar(self)
	if self._collar and self._collar:get_pos() then
		self._collar:remove()
	end
	self._collar = nil
end

local function remove_visual(self)
	remove_collar(self)
	if self._visual and self._visual:get_pos() then
		self._visual:remove()
	end
	self._visual = nil
end

local function visual_offset_for(mob)
	if mob._flying or mob._landing or mob._swimming then
		return FLIGHT_VISUAL_OFFSET
	end
	return GROUND_VISUAL_OFFSET
end

local function attach_visual(self, object)
	local offset = visual_offset_for(self)
	object:set_attach(self.object, "", offset, vector.zero())
	local entity = object:get_luaentity()
	entity._dragon = self
	entity._visual_offset = offset
	self._visual = object
end

local function ensure_visual(self)
	if self._visual and self._visual:get_pos() then
		return
	end
	if self.object.get_children then
		local children = self.object:get_children() or {}
		for _, object in ipairs(children) do
			local entity = object:get_luaentity()
			if entity and entity.name == VISUAL_NAME then
				attach_visual(self, object)
				return
			end
		end
	end
	local pos = self.object:get_pos()
	if not pos then
		return
	end
	local object = minetest.add_entity(pos, VISUAL_NAME)
	if object then
		attach_visual(self, object)
	end
end

local function rotate_bone(self, bone, x, y, z)
	local previous = self._bone_rotations and self._bone_rotations[bone]
	if previous and math.abs(previous.x - x) < 0.0001
		and math.abs(previous.y - y) < 0.0001
		and math.abs(previous.z - z) < 0.0001 then
		return
	end
	self._bone_rotations = self._bone_rotations or {}
	self._bone_rotations[bone] = vector.new(x, y, z)
	self.object:set_bone_override(bone, {
		rotation = {
			vec = vector.new(x, y, z),
			interpolation = 0.12,
			absolute = false,
		},
	})
end

local function rotate_bone_degrees(self, bone, angles)
	rotate_bone(self, bone, math.rad(angles.x), math.rad(angles.y), math.rad(angles.z))
end

local function blended_gait_angles(neutral, first, second, fraction, strength)
	local result = {}
	for _, axis in ipairs({"x", "y", "z"}) do
		local angle = first[axis] + (second[axis] - first[axis]) * fraction
		result[axis] = neutral[axis] + (angle - neutral[axis]) * strength
	end
	return result
end

local function update_tail_pose(self)
	local amplitude = TAIL_IDLE_AMPLITUDE + (
		TAIL_WALK_AMPLITUDE - TAIL_IDLE_AMPLITUDE
	) * self._walk_strength
	for index, bone in ipairs(TAIL_BONES) do
		local base = gait.static[bone] or gait.neutral[bone]
		local phase = self._tail_phase - (index - 1) * TAIL_PHASE_STEP
		local wave = amplitude * math.sin(2 * math.pi * phase)
		rotate_bone_degrees(self, bone, {
			x = base.x + wave,
			y = base.y,
			z = base.z,
		})
	end
end

local function clear_ground_pose(self)
	if not self._ground_pose then
		return
	end
	for _, bone in ipairs(GROUND_BONES) do
		self.object:set_bone_override(bone, nil)
	end
	self._bone_rotations = nil
	self._ground_pose = false
	self._animation_name = nil
end

local function update_ground_pose(self, mob, dtime)
	if not self._ground_pose then
		self.object:set_animation({x = 0, y = 0}, 0, 0, false)
		self._animation_name = "ground"
		self._ground_pose = true
		self._walk_phase = 0
		self._walk_strength = 0
		self._tail_phase = 0
		self._pose_timer = 0.08
	end
	local velocity = mob.object:get_velocity()
	local speed = math.sqrt(velocity.x * velocity.x + velocity.z * velocity.z)
	local target_strength = math.min(1, speed / 2.4)
	local strength_difference = target_strength - self._walk_strength
	self._walk_strength = self._walk_strength + math.max(
		-dtime * 6,
		math.min(dtime * 6, strength_difference)
	)
	local frequency = 0
	if speed > 0.05 and self._walk_strength > 0 then
		frequency = speed * gait.stance_fraction / (gait.stride_blocks * self._walk_strength)
		self._walk_phase = (self._walk_phase + dtime * frequency) % 1
	end
	local tail_frequency = frequency > 0 and frequency or TAIL_IDLE_FREQUENCY
	self._tail_phase = (self._tail_phase + dtime * tail_frequency) % 1
	self._pose_timer = (self._pose_timer or 0) + dtime
	local update_interval = 0.08
	if frequency > 0 then
		update_interval = math.max(0.04, math.min(0.08, 0.25 / frequency))
	end
	if self._pose_timer < update_interval then
		return
	end
	self._pose_timer = 0
	for bone, angles in pairs(gait.static) do
		rotate_bone_degrees(self, bone, angles)
	end
	local key_count = #gait.keys
	local phase = self._walk_phase * key_count
	local first_index = math.floor(phase) % key_count + 1
	local second_index = first_index % key_count + 1
	local fraction = phase - math.floor(phase)
	local first = gait.keys[first_index]
	local second = gait.keys[second_index]
	for _, bone in ipairs(GAIT_BONES) do
		local angles = blended_gait_angles(
			gait.neutral[bone], first[bone], second[bone], fraction, self._walk_strength
		)
		rotate_bone_degrees(self, bone, angles)
	end
	update_tail_pose(self)
end

local function update_frame_animation(self, mob, animation_name)
	clear_ground_pose(self)
	local animations = DRAGON_ANIMATION
	local first = animations[animation_name .. "_start"] or animations.stand_start
	local last = animations[animation_name .. "_end"] or animations.stand_end
	if not first or not last then
		return
	end
	local speed = 15
	if mob.get_animation_speed then
		speed = mob:get_animation_speed(animation_name) or speed
	else
		speed = animations[animation_name .. "_speed"] or speed
	end
	if animation_name == "fly" then
		speed = math.min(speed, MAX_FLY_ANIMATION_SPEED)
	end
	if self._animation_name ~= animation_name then
		self.object:set_animation(
			{x = first, y = last},
			speed,
			0,
			animations[animation_name .. "_loop"] ~= false
		)
		self._animation_name = animation_name
	end
	self.object:set_animation_frame_speed(speed)
end

minetest.register_entity(VISUAL_NAME, {
	initial_properties = {
		physical = false,
		collide_with_objects = false,
		pointable = true,
		static_save = false,
		visual = "mesh",
		mesh = "dragemod_drage.b3d",
		visual_size = {x = 3, y = 3},
		textures = {"dragemod_drage.png"},
		use_texture_alpha = true,
		collisionbox = {0, 0, 0, 0, 0, 0},
		selectionbox = {-7.406, 0.693, -9.231, 7.406, 6.967, 6.933, rotate = true},
	},
	on_rightclick = function(self, clicker)
		local parent = self.object:get_attach()
		local dragon = parent and parent:get_luaentity()
		if dragon and dragon.name == DRAGON_NAME then
			parent:right_click(clicker)
		end
	end,
	on_step = function(self, dtime)
		local parent = self.object:get_attach()
		if not parent then
			self.object:remove()
			return
		end
		local mob = parent:get_luaentity()
		if not mob or mob.name ~= DRAGON_NAME then
			self.object:remove()
			return
		end
		local offset = visual_offset_for(mob)
		if self._visual_offset ~= offset then
			self.object:set_attach(parent, "", offset, vector.zero())
			self._visual_offset = offset
		end
		self._dragon = mob
		mob._visual = self.object
		local pos = self.object:get_pos()
		local node = pos and minetest.get_node(pos) or {name = "air"}
		local definition = minetest.registered_nodes[node.name]
		local clipped = definition ~= nil and definition.walkable == true
		if self._light_clipped ~= clipped then
			self._light_clipped = clipped
			self.object:set_properties({
				glow = clipped and minetest.LIGHT_MAX or MINIMUM_MODEL_GLOW,
				shaded = not clipped,
			})
		end
		if not mob._flying and not mob._landing and not mob._swimming then
			update_ground_pose(self, mob, dtime or 0)
			return
		end
		local animation_name = mob._swimming and "fly" or (mob._current_animation or "stand")
		update_frame_animation(self, mob, animation_name)
	end,
})

minetest.register_entity(COLLAR_NAME, {
	initial_properties = {
		physical = false,
		collide_with_objects = false,
		pointable = false,
		static_save = false,
		visual = "mesh",
		mesh = "dragemod_halsbaand.obj",
		visual_size = {x = 1.25, y = 1.25, z = 1.25},
		textures = {"dragemod_halsbaand.png"},
		backface_culling = false,
		glow = 0,
		shaded = true,
		collisionbox = {0, 0, 0, 0, 0, 0},
		selectionbox = {0, 0, 0, 0, 0, 0},
	},
	on_step = function(self)
		local parent = self.object:get_attach()
		if not parent then
			self.object:remove()
			return
		end
		local visual = parent:get_luaentity()
		local dragon = self._dragon or (visual and visual._dragon)
		if not dragon or not dragon.tamed or dragon._visual ~= parent then
			self.object:remove()
			return
		end
		self._dragon = dragon
		local texture = dragon._saddle and "dragemod_sadel.png" or "dragemod_halsbaand.png"
		if self._texture ~= texture then
			self._texture = texture
			self.object:set_properties({textures = {texture}})
		end
		local properties = parent:get_properties()
		if self._glow ~= properties.glow or self._shaded ~= properties.shaded then
			self._glow = properties.glow
			self._shaded = properties.shaded
			self.object:set_properties({glow = properties.glow, shaded = properties.shaded})
		end
	end,
})

local function attach_collar(self, object)
	object:set_attach(self._visual, "neck1", vector.zero(), vector.zero())
	object:get_luaentity()._dragon = self
	self._collar = object
end

local function ensure_collar(self)
	if not self.tamed or not self._visual then
		remove_collar(self)
		return
	end
	if self._collar and self._collar:get_pos() then
		local parent = self._collar:get_attach()
		if parent ~= self._visual then
			attach_collar(self, self._collar)
		end
		return
	end
	if self._visual.get_children then
		local children = self._visual:get_children() or {}
		for _, object in ipairs(children) do
			local entity = object:get_luaentity()
			if entity and entity.name == COLLAR_NAME then
				attach_collar(self, object)
				return
			end
		end
	end
	local pos = self.object:get_pos()
	if not pos then
		return
	end
	local object = minetest.add_entity(pos, COLLAR_NAME)
	if object then
		attach_collar(self, object)
	end
end

local function set_ride_eye_offset(player, first_person)
	player:set_eye_offset(
		first_person,
		RIDE_THIRD_PERSON_EYE_OFFSET,
		RIDE_THIRD_PERSON_EYE_OFFSET
	)
end

local function configure_ride_anchor(self, object)
	local entity = object:get_luaentity()
	if entity._configured_ride_pose == self._ride_pose then
		return entity
	end
	entity._configured_ride_pose = self._ride_pose
	entity._dragon = self
	entity.player_rotation = vector.zero()
	entity.driver_attach_at = vector.zero()
	entity.driver_eye_offset = self.driver_eye_offset
	entity.driver_scale = {x = 1, y = 1}
	if entity.driver then
		entity.driver:set_attach(object, "", entity.driver_attach_at, entity.player_rotation)
		set_ride_eye_offset(entity.driver, entity.driver_eye_offset)
	end
	return entity
end

local function attach_ride_anchor(self, object)
	ensure_visual(self)
	if not self._visual then
		return nil
	end
	local entity = object:get_luaentity()
	local parent, bone = object:get_attach()
	if parent ~= self._visual or bone ~= "body" then
		object:set_attach(self._visual, "body", RIDE_ANCHOR_OFFSET, RIDE_ANCHOR_ROTATION)
		entity._configured_ride_pose = nil
	end
	entity._dragon = self
	self._ride_anchor = object
	return object
end

local function ensure_ride_anchor(self, create)
	if self._ride_anchor and self._ride_anchor:get_pos() then
		local object = attach_ride_anchor(self, self._ride_anchor)
		if object then
			configure_ride_anchor(self, object)
		end
		return object
	end
	self._ride_anchor = nil
	for _, parent in ipairs({self.object, self._visual}) do
		if parent and parent.get_children then
			local children = parent:get_children() or {}
			for _, object in ipairs(children) do
				local entity = object:get_luaentity()
				if entity and entity.name == RIDE_ANCHOR_NAME then
					local attached = attach_ride_anchor(self, object)
					if attached then
						configure_ride_anchor(self, attached)
					end
					return attached
				end
			end
		end
	end
	if create == false then
		return nil
	end
	local pos = self.object:get_pos()
	if not pos then
		return nil
	end
	local object = minetest.add_entity(pos, RIDE_ANCHOR_NAME)
	if not object then
		return nil
	end
	local attached = attach_ride_anchor(self, object)
	if not attached then
		object:remove()
		return nil
	end
	configure_ride_anchor(self, attached)
	return attached
end

local function remove_ride_anchor(self)
	if self._ride_anchor and self._ride_anchor:get_pos() then
		self._ride_anchor:remove()
	end
	self._ride_anchor = nil
end

minetest.register_entity(RIDE_ANCHOR_NAME, {
	initial_properties = {
		physical = false,
		visual = "sprite",
		visual_size = {x = 0.01, y = 0.01},
		textures = {"dragemod_usynlig.png"},
		use_texture_alpha = true,
		pointable = false,
		collide_with_objects = false,
		static_save = false,
		collisionbox = {0, 0, 0, 0, 0, 0},
		selectionbox = {0, 0, 0, 0, 0, 0},
	},
	on_step = function(self)
		local parent = self.object:get_attach()
		if not parent then
			self.object:remove()
			return
		end
		local parent_entity = parent:get_luaentity()
		local dragon = nil
		if parent_entity and parent_entity.name == DRAGON_NAME then
			dragon = parent_entity
		elseif parent_entity and parent_entity.name == VISUAL_NAME then
			dragon = parent_entity._dragon
		end
		if not dragon or dragon.name ~= DRAGON_NAME then
			self.object:remove()
			return
		end
		self._dragon = dragon
	end,
	on_detach_child = function(self, child)
		self.driver = nil
		local dragon = self._dragon
		if dragon and dragon.driver == child then
			dragon.driver = nil
			if dragon._flying then
				movement.set_flight(dragon, false)
			end
		end
	end,
	on_detach = function(self)
		local dragon = self._dragon
		if dragon and dragon._ride_anchor == self.object then
			dragon._ride_anchor = nil
		end
	end,
})

local function take_item(player, item)
	if not minetest.is_creative_enabled(player:get_player_name()) then
		item:take_item()
		player:set_wielded_item(item)
	end
end

local function send_message(player, message)
	minetest.chat_send_player(player:get_player_name(), message)
end

local function feed_dragon(self, player, item)
	take_item(player, item)
	local maximum = self.initial_properties.hp_max
	self.health = math.min(maximum, (self.health or maximum) + 4)
	if self.tamed then
		return
	end
	self._tame_progress = (self._tame_progress or 0) + 1
	if self._tame_progress >= TAME_FOOD_COUNT then
		self.tamed = true
		self.owner = player:get_player_name()
		self._tame_progress = nil
		send_message(player, S("Dragen er nu tæmmet og tilhører @1.", player:get_player_name()))
	else
		send_message(player, S("Dragen er mere rolig. Fodringer: @1/4", self._tame_progress))
	end
end

local function on_rightclick(self, clicker)
	if not clicker or not clicker:is_player() then
		return
	end
	if self.driver == clicker then
		mcl_mobs.detach(clicker, {x = 1, y = 0, z = 1})
		return
	end
	local player_name = clicker:get_player_name()
	if minetest.is_protected(self.object:get_pos(), player_name) then
		return
	end
	local item = clicker:get_wielded_item()
	local item_name = item:get_name()
	if item_name == FOOD and (not self.tamed or self.owner == player_name) then
		if not self.tamed or (self.health or 0) < self.initial_properties.hp_max then
			feed_dragon(self, clicker, item)
		else
			send_message(clicker, S("Dragen er ved fuldt helbred."))
		end
		return
	end
	if not self.tamed then
		send_message(clicker, S("Giv dragen råt oksekød for at tæmme den."))
		return
	end
	if self.owner ~= player_name then
		send_message(clicker, S("Kun dragens ejer kan ride den."))
		return
	end
	if not self._saddle and item_name == SADDLE then
		self._saddle = true
		take_item(clicker, item)
		send_message(clicker, S("Sadlen er lagt på dragen."))
		return
	end
	if self.driver then
		send_message(clicker, S("Dragen bærer allerede en rytter."))
		return
	end
	if not self._saddle then
		send_message(clicker, S("En sadel kræves for ridning."))
		return
	end
	movement.initialize(self)
	self._aux1_held = false
	self._rmb_held = true
	local ground = movement.ground_distance(self)
	if not self._flying and (ground == nil or ground > 0.45) then
		movement.set_flight(self, true)
	end
	movement.update_ride_offsets(self)
	local anchor = ensure_ride_anchor(self)
	local anchor_entity = anchor and anchor:get_luaentity()
	if not anchor_entity then
		return
	end
	mcl_mobs.attach(anchor_entity, clicker)
	set_ride_eye_offset(clicker, anchor_entity.driver_eye_offset)
	self.driver = clicker
	clicker:set_look_horizontal(self.object:get_yaw())
	send_message(clicker, S("Ridning: brug bevægelsestasterne, mus, hop, snig og specialtasten for flyvning."))
end

local function on_detach_child(self, child)
	local entity = child:get_luaentity()
	if child == self._visual or (entity and entity.name == VISUAL_NAME) then
		self._visual = nil
		self._collar = nil
		return true
	end
	if child == self._ride_anchor or (entity and entity.name == RIDE_ANCHOR_NAME) then
		self._ride_anchor = nil
		return true
	end
	self._aux1_held = false
	if self._flying then
		movement.set_flight(self, false)
	end
	return false
end

local function on_die(self, pos)
	if self.driver then
		mcl_mobs.detach(self.driver, {x = 1, y = 0, z = 1})
	end
	if self._saddle then
		minetest.add_item(pos, SADDLE)
	end
	remove_ride_anchor(self)
	remove_visual(self)
end

local function do_custom(self, dtime)
	ensure_visual(self)
	ensure_collar(self)
	if self._start_dragon then
		self._start_position_timer = (self._start_position_timer or 0) + dtime
		if self._start_position_timer >= 5 then
			self._start_position_timer = 0
			store_start_dragon(self.object)
		end
	end
	local player = self.driver
	local rmb_held = player and player:get_player_control().RMB and true or false
	if player and rmb_held and not self._rmb_held and player:get_wielded_item():get_name() == "" then
		self._rmb_held = true
		mcl_mobs.detach(player, {x = 1, y = 0, z = 1})
		return true
	end
	self._rmb_held = rmb_held
	local skip, event = movement.update(self, dtime)
	if self._ride_anchor or self.driver then
		ensure_ride_anchor(self, false)
	end
	if event and self.driver then
		if event == "takeoff" then
			send_message(self.driver, S("Flyvning slået til. Brug specialtasten for at lande."))
		elseif event == "landing" then
			send_message(self.driver, S("Landing påbegyndt. Brug specialtasten for at flyve igen."))
		elseif event == "landed" then
			send_message(self.driver, S("Dragen landede."))
		elseif event == "walk" then
			send_message(self.driver, S("Gang slået til."))
		end
	end
	return skip
end

mcl_mobs.register_mob(DRAGON_NAME, {
	description = S("Drage"),
	type = "animal",
	spawn_class = "passive",
	spawn_in_group = 1,
	spawn_in_group_min = 1,
	can_despawn = false,
	passive = true,
	physical = true,
	visual = "mesh",
	mesh = "dragemod_usynlig.obj",
	visual_size = {x = 1, y = 1, z = 1},
	textures = {"dragemod_usynlig.png"},
	use_texture_alpha = true,
	initial_properties = {
		hp_min = 40,
		hp_max = 40,
		breath_max = 20,
		collisionbox = {-1.5, 0, -1.5, 1.5, 2, 1.5},
		selectionbox = {-1.5, 0, -1.5, 1.5, 2, 1.5},
		stepheight = 1.1,
	},
	walk_velocity = 2.4,
	run_velocity = 4,
	walk_chance = 35,
	view_range = 24,
	follow = {FOOD},
	fear_height = 4,
	fly = false,
	fly_in = {
		"air",
		"ignore",
		"mcl_core:water_source",
		"mcl_core:water_flowing",
		"mcl_core:lava_source",
		"mcl_core:lava_flowing",
	},
	jump = true,
	jump_height = 6,
	stepheight = 1.1,
	fall_damage = 0,
	water_damage = 0,
	lava_damage = 4,
	fire_damage = 0,
	armor = 150,
	xp_min = 5,
	xp_max = 12,
	makes_footstep_sound = true,
	sounds = {
		random = "mobs_mc_ender_dragon_attack",
		damage = "mobs_mc_ender_dragon_attack",
		death = "mobs_mc_ender_dragon_attack",
		distance = 24,
	},
	drops = {
		{name = FOOD, chance = 1, min = 1, max = 3, looting = "common"},
		{name = "mcl_mobitems:leather", chance = 1, min = 0, max = 2, looting = "common"},
		{name = "mcl_mobitems:bone", chance = 1, min = 1, max = 2, looting = "common"},
	},
	on_spawn = function(self)
		movement.initialize(self)
		return true
	end,
	after_activate = function(self)
		if self._start_dragon and not claim_start_dragon(self) then
			return
		end
		movement.initialize(self)
		self.can_despawn = false
		if self._start_dragon then
			self.persistent = true
			store_start_dragon(self.object)
		end
		ensure_visual(self)
		ensure_ride_anchor(self, false)
		ensure_collar(self)
	end,
	do_custom = do_custom,
	on_rightclick = on_rightclick,
	detach_child = on_detach_child,
	on_die = on_die,
	on_corpse_remove = function(self)
		remove_ride_anchor(self)
		remove_visual(self)
	end,
})

minetest.registered_entities[DRAGON_NAME].get_animation_speed = function(self, animation_name)
	animation_name = animation_name or self._current_animation
	local speed = animation_name and DRAGON_ANIMATION[animation_name .. "_speed"]
		or DRAGON_ANIMATION.speed_normal
		or 15
	if self.frame_speed_multiplier then
		speed = speed * self.frame_speed_multiplier
	end
	if animation_name == "walk" or animation_name == "run" or animation_name == "fly" then
		local velocity = self.object:get_velocity()
		local horizontal_speed = math.sqrt(velocity.x * velocity.x + velocity.z * velocity.z)
		if horizontal_speed > 0.05 then
			speed = speed * (horizontal_speed / math.max(1, self.run_velocity or 1))
		end
	end
	return speed
end

minetest.registered_entities[DRAGON_NAME].set_animation = function(self, animation_name)
	if not animation_name or (self.state ~= "die" and self.anim_locked) then
		return
	end
	if self.state == "die" and animation_name ~= "die" and animation_name ~= "stand" then
		return
	end
	if self.fly and self:flight_check() and animation_name == "walk" then
		animation_name = "fly"
	end
	self._current_animation = animation_name
end

minetest.registered_entities[DRAGON_NAME].flight_check = function(self)
	return self.fly == true
end

minetest.registered_entities[DRAGON_NAME].on_deactivate = function(self, removal)
	if not self._start_dragon then
		return
	end
	local stored_id = mod_storage:get_string(START_ID_KEY)
	if stored_id ~= "" and self._start_dragon_id ~= stored_id then
		return
	end
	if removal then
		clear_start_dragon()
	else
		store_start_dragon(self.object)
	end
end

mcl_mobs:spawn_setup({
	name = DRAGON_NAME,
	dimension = "overworld",
	type_of_spawning = "ground",
	min_light = 9,
	max_light = minetest.LIGHT_MAX + 1,
	chance = 120,
	interval = 30,
	aoc = 3,
	min_height = mcl_vars.mg_overworld_min,
	max_height = mcl_vars.mg_overworld_max,
})

local start_dragon_pending = false

local function distance_squared(first, second)
	local dx = first.x - second.x
	local dy = first.y - second.y
	local dz = first.z - second.z
	return dx * dx + dy * dy + dz * dz
end

local function usable_start_ground(pos)
	local node = minetest.get_node(pos)
	local definition = minetest.registered_nodes[node.name]
	return definition ~= nil
		and definition.walkable ~= false
		and (definition.liquidtype == nil or definition.liquidtype == "none")
		and (definition.damage_per_second or 0) == 0
end

local function has_start_room(ground)
	for x = -1, 1 do
		for z = -1, 1 do
			for y = 1, 2 do
				local pos = {x = ground.x + x, y = ground.y + y, z = ground.z + z}
				local node = minetest.get_node(pos)
				local definition = minetest.registered_nodes[node.name]
				if node.name == "ignore"
					or not definition
					or definition.walkable ~= false
					or (definition.liquidtype and definition.liquidtype ~= "none") then
					return false
				end
			end
		end
	end
	return true
end

local function find_start_position(player_pos)
	local center = {
		x = math.floor(player_pos.x + 0.5),
		y = math.floor(player_pos.y),
		z = math.floor(player_pos.z + 0.5),
	}
	local minimum = {x = center.x - 8, y = center.y - 24, z = center.z - 8}
	local maximum = {x = center.x + 8, y = center.y + 8, z = center.z + 8}
	local grounds = minetest.find_nodes_in_area_under_air(minimum, maximum, {"group:solid"}) or {}
	table.sort(grounds, function(first, second)
		return distance_squared(first, player_pos) < distance_squared(second, player_pos)
	end)
	local fallback_ground = nil
	for _, ground in ipairs(grounds) do
		local spawn_pos = {x = ground.x + 0.5, y = ground.y + 1.01, z = ground.z + 0.5}
		local dx = spawn_pos.x - player_pos.x
		local dz = spawn_pos.z - player_pos.z
		if dx * dx + dz * dz >= 4 and usable_start_ground(ground) then
			fallback_ground = fallback_ground or ground
			if has_start_room(ground) then
				return spawn_pos
			end
		end
	end
	return nil, fallback_ground
end

local function make_start_platform(player_pos, ground)
	local center = ground and {x = ground.x, y = ground.y + 1, z = ground.z} or {
		x = math.floor(player_pos.x + 0.5) + 3,
		y = math.floor(player_pos.y),
		z = math.floor(player_pos.z + 0.5),
	}
	for x = -1, 1 do
		for z = -1, 1 do
			minetest.set_node(
				{x = center.x + x, y = center.y - 1, z = center.z + z},
				{name = "mcl_core:stone"}
			)
			for y = 0, 2 do
				minetest.set_node({x = center.x + x, y = center.y + y, z = center.z + z}, {name = "air"})
			end
		end
	end
	return {x = center.x + 0.5, y = center.y + 0.01, z = center.z + 0.5}
end

local function spawn_start_dragon_near(player)
	if not minetest.settings:get_bool(START_SETTING, true) or start_dragon_pending then
		return
	end
	local player_pos = player:get_pos()
	if not player_pos then
		return
	end
	local player_name = player:get_player_name()
	start_dragon_pending = true
	local center = {
		x = math.floor(player_pos.x + 0.5),
		y = math.floor(player_pos.y),
		z = math.floor(player_pos.z + 0.5),
	}
	minetest.emerge_area(
		{x = center.x - 8, y = center.y - 24, z = center.z - 8},
		{x = center.x + 8, y = center.y + 8, z = center.z + 8},
		function()
			local current_pos = player:get_pos()
			if current_pos
				and minetest.settings:get_bool(START_SETTING, true)
				and mod_storage:get_int(START_STORAGE_KEY) == 0 then
				local spawn_pos, fallback_ground = find_start_position(current_pos)
				if not spawn_pos then
					spawn_pos = make_start_platform(current_pos, fallback_ground)
				end
				if spawn_pos then
					local object = mcl_mobs.spawn(spawn_pos, DRAGON_NAME, {force = true})
					local entity = object and object:get_luaentity()
					if entity then
						entity.tamed = true
						entity.owner = player_name
						entity._saddle = true
						entity.persistent = true
						entity._start_dragon_id = next_start_dragon_id()
						mod_storage:set_string(START_ID_KEY, entity._start_dragon_id)
						entity._start_dragon = true
						store_start_dragon(object)
						send_message(player, S("En tæmmet og sadlet startdrage er fremkommet i nærheden."))
						minetest.log("action", string.format(
							"[dragemod] Startdrage fremkommet for %s ved %.2f %.2f %.2f",
							player_name, spawn_pos.x, spawn_pos.y, spawn_pos.z
						))
					elseif object then
						object:remove()
					end
				end
			end
			start_dragon_pending = false
		end
	)
end

local function find_start_dragon(center, radius)
	local stored_id = mod_storage:get_string(START_ID_KEY)
	for _, object in ipairs(minetest.get_objects_inside_radius(center, radius) or {}) do
		local entity = object:get_luaentity()
		if entity and entity._start_dragon
			and (stored_id == "" or entity._start_dragon_id == stored_id) then
			return object
		end
	end
	return nil
end

local function spawn_start_dragon(player)
	if not minetest.settings:get_bool(START_SETTING, true) or start_dragon_pending then
		return
	end
	local player_pos = player:get_pos()
	if not player_pos then
		return
	end
	if mod_storage:get_int(START_STORAGE_KEY) == 0 then
		spawn_start_dragon_near(player)
		return
	end
	start_dragon_pending = true
	local stored_pos = minetest.string_to_pos(mod_storage:get_string(START_POSITION_KEY))
	local center = stored_pos or player_pos
	local radius = stored_pos and 24 or 32
	if not minetest.forceload_block(center, true) then
		start_dragon_pending = false
		return
	end
	minetest.emerge_area(center, center, function(_, action, calls_remaining)
		if calls_remaining and calls_remaining > 0 then
			return
		end
		if action and (action == minetest.EMERGE_CANCELLED or action == minetest.EMERGE_ERRORED) then
			minetest.forceload_free_block(center, true)
			start_dragon_pending = false
			return
		end
		local attempts = 0
		local function finish_search()
			attempts = attempts + 1
			local object = nil
			if minetest.settings:get_bool(START_SETTING, true) then
				object = find_start_dragon(center, radius)
			end
			if not object and attempts < 20 and minetest.settings:get_bool(START_SETTING, true) then
				minetest.after(0.1, finish_search)
				return
			end
			if object then
				store_start_dragon(object)
			end
			minetest.forceload_free_block(center, true)
			start_dragon_pending = false
			if not minetest.settings:get_bool(START_SETTING, true) or object then
				return
			end
			if mod_storage:get_string(START_ID_KEY) ~= ""
				or mod_storage:get_string(START_POSITION_KEY) ~= "" then
				return
			end
			clear_start_dragon()
			spawn_start_dragon_near(player)
		end
		minetest.after(0.1, finish_search)
	end)
end

minetest.register_on_joinplayer(spawn_start_dragon)

mcl_mobs.register_egg(DRAGON_NAME, S("Drageæg"), "#173f35", "#d7b56d", 0, false)
