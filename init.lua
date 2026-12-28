local S = minetest.get_translator("dragemod")
local mod_path = minetest.get_modpath("dragemod")
local movement = dofile(mod_path .. "/movement.lua")

local DRAGON_NAME = "dragemod:drage"
local VISUAL_NAME = "dragemod:drage_visual"
local FOOD = "mcl_mobitems:beef"
local SADDLE = "mcl_mobitems:saddle"
local VISUAL_OFFSET = {x = 0, y = -30, z = 0}
local TAME_FOOD_COUNT = 4

local function remove_visual(self)
	if self._visual and self._visual:get_pos() then
		self._visual:remove()
	end
	self._visual = nil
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
				self._visual = object
				return
			end
		end
	end
	local pos = self.object:get_pos()
	if not pos then
		return
	end
	local object = minetest.add_entity(pos, VISUAL_NAME)
	if not object then
		return
	end
	self._visual = object
	object:set_attach(self.object, "", VISUAL_OFFSET, vector.zero())
end

minetest.register_entity(VISUAL_NAME, {
	initial_properties = {
		physical = false,
		collide_with_objects = false,
		pointable = false,
		static_save = false,
		visual = "mesh",
		mesh = "mobs_mc_dragon.b3d",
		visual_size = {x = 3, y = 3},
		textures = {"mobs_mc_dragon.png"},
		use_texture_alpha = true,
		collisionbox = {0, 0, 0, 0, 0, 0},
		selectionbox = {0, 0, 0, 0, 0, 0},
	},
	on_step = function(self)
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
		mob._visual = self.object
		local animation_name = mob._current_animation or "stand"
		local animations = mob.animation or {}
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
	local ground = movement.ground_distance(self)
	if not self._flying and (ground == nil or ground > 0.45) then
		movement.set_flight(self, true)
	end
	mcl_mobs.attach(self, clicker)
	send_message(clicker, S("Ridning: brug bevægelsestasterne, mus, hop, snig og specialtasten for flyvning."))
end

local function on_detach_child(self, child)
	local entity = child:get_luaentity()
	if child == self._visual or (entity and entity.name == VISUAL_NAME) then
		self._visual = nil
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
	remove_visual(self)
end

local function do_custom(self, dtime)
	ensure_visual(self)
	local skip, event = movement.update(self, dtime)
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
	can_despawn = true,
	passive = true,
	physical = true,
	visual = "mesh",
	mesh = "mobs_mc_dragon.b3d",
	visual_size = {x = 1, y = 1},
	textures = {{"dragemod_usynlig.png"}},
	use_texture_alpha = true,
	initial_properties = {
		hp_min = 40,
		hp_max = 40,
		breath_max = 20,
		collisionbox = {-1.5, 0, -1.5, 1.5, 2, 1.5},
		selectionbox = {-1.5, 0, -1.5, 1.5, 2, 1.5},
		stepheight = 1.1,
	},
	animation = {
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
		movement.initialize(self)
		ensure_visual(self)
	end,
	do_custom = do_custom,
	on_rightclick = on_rightclick,
	detach_child = on_detach_child,
	on_die = on_die,
	on_corpse_remove = remove_visual,
})

minetest.registered_entities[DRAGON_NAME].flight_check = function(self)
	return self.fly == true
end

mcl_mobs:spawn_setup({
	name = DRAGON_NAME,
	dimension = "overworld",
	type_of_spawning = "ground",
	biomes = {
		"ExtremeHills",
		"ExtremeHills+",
		"ExtremeHillsM",
		"ExtremeHills+_snowtop",
		"IcePlainsSpikes",
	},
	min_light = 0,
	max_light = minetest.LIGHT_MAX + 1,
	chance = 1800,
	interval = 60,
	aoc = 1,
	min_height = mobs_mc.water_level + 8,
	max_height = mcl_vars.mg_overworld_max,
	day_toggle = true,
})

mcl_mobs.register_egg(DRAGON_NAME, S("Drageæg"), "#173f35", "#d7b56d", 0, false)
