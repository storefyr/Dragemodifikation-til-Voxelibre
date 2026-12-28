local movement = {}

local GRAVITY = -9.81
local GROUND_PROBE = 24
local GROUND_TOLERANCE = 0.45
local WALK_SPEED = 6
local WALK_REVERSE_SPEED = 2
local WALK_ACCELERATION = 6
local SWIM_SPEED = 6
local SWIM_VERTICAL_SPEED = 3
local SWIM_ACCELERATION = 6
local FLY_SPEED = tonumber(minetest.settings:get("movement_speed_fast")) or 20
local FLY_ACCELERATION = tonumber(minetest.settings:get("movement_acceleration_fast")) or 10
local AUTONOMOUS_SPEED = 4.5
local AUTONOMOUS_SWIM_SPEED = 3
local GROUND_DRIVER_ATTACH_AT = {x = 0, y = 45, z = 0}
local FLIGHT_DRIVER_ATTACH_AT = {x = 0, y = 21.5, z = 0}
local GROUND_DRIVER_EYE_OFFSET = {x = 0, y = 20, z = 0}
local FLIGHT_DRIVER_EYE_OFFSET = {x = 0, y = 10, z = 0}

local function random_range(minimum, maximum)
	return minimum + math.random() * (maximum - minimum)
end

local function copy_velocity(object)
	local velocity = object:get_velocity()
	return vector.new(velocity.x, velocity.y, velocity.z)
end

function movement.reset_flight_timer(self)
	self._flight_timer = random_range(12, 24)
	self._turn_timer = random_range(2, 5)
end

function movement.get_ride_pose(self)
	if self._flying or self._landing or self._swimming then
		return "flight"
	end
	return "ground"
end

function movement.update_ride_offsets(self)
	local pose = movement.get_ride_pose(self)
	if self._ride_pose == pose then
		return
	end
	self._ride_pose = pose
	if pose == "flight" then
		self.driver_attach_at = FLIGHT_DRIVER_ATTACH_AT
		self.driver_eye_offset = FLIGHT_DRIVER_EYE_OFFSET
	else
		self.driver_attach_at = GROUND_DRIVER_ATTACH_AT
		self.driver_eye_offset = GROUND_DRIVER_EYE_OFFSET
	end
end

function movement.initialize(self)
	if self._dragemod_initialized then
		return
	end
	self._dragemod_initialized = true
	self._flying = false
	self._landing = false
	self._swimming = false
	self._flight_time = 0
	self._swim_time = 0
	self._flight_duration = random_range(10, 18)
	self._aux1_held = false
	self.max_speed_forward = WALK_SPEED
	self.max_speed_reverse = WALK_REVERSE_SPEED
	self.accel = WALK_ACCELERATION
	self.run_velocity = 4
	self.terrain_type = 3
	self.player_rotation = vector.zero()
	self.driver_scale = {x = 1, y = 1}
	movement.update_ride_offsets(self)
	movement.reset_flight_timer(self)
end

function movement.ground_distance(self)
	local pos = self.object:get_pos()
	if not pos then
		return nil
	end
	local start = vector.offset(pos, 0, 0.25, 0)
	local finish = vector.offset(pos, 0, -GROUND_PROBE, 0)
	for hit in minetest.raycast(start, finish, false, false) do
		if hit.type == "node" and hit.under then
			local node = minetest.get_node(hit.under)
			local definition = minetest.registered_nodes[node.name]
			if definition and definition.walkable then
				return math.max(0, pos.y - hit.under.y - 1)
			end
		end
	end
	return nil
end

function movement.has_clearance(self)
	local pos = self.object:get_pos()
	if not pos then
		return false
	end
	local start = vector.offset(pos, 0, 2, 0)
	local finish = vector.offset(pos, 0, 8, 0)
	for hit in minetest.raycast(start, finish, false, false) do
		if hit.type == "node" and hit.under then
			local node = minetest.get_node(hit.under)
			local definition = minetest.registered_nodes[node.name]
			if definition and definition.walkable then
				return false
			end
		end
	end
	return true
end

function movement.is_swimming(self)
	local pos = self.object:get_pos()
	if not pos then
		return false
	end
	local node = minetest.get_node(pos)
	return minetest.get_item_group(node.name, "water") > 0
end

function movement.update_swimming(self)
	local swimming = movement.is_swimming(self) and not self._flying and not self._landing
	if self._swimming ~= swimming then
		self._swimming = swimming
		self._ridden_vertical_speed = 0
	end
	movement.update_ride_offsets(self)
end

function movement.land(self)
	self._flying = false
	self._landing = false
	self._flight_time = 0
	self._ridden_speed = 0
	self._ridden_vertical_speed = 0
	self.fly = false
	self.state = "stand"
	self.acc = vector.zero()
	self.object:set_velocity(vector.zero())
	self.object:set_acceleration(vector.new(0, GRAVITY, 0))
	self:set_animation("stand")
	movement.update_ride_offsets(self)
	movement.reset_flight_timer(self)
end

function movement.set_flight(self, enabled)
	movement.initialize(self)
	local ground = movement.ground_distance(self)
	local grounded = ground ~= nil and ground <= GROUND_TOLERANCE
	if enabled then
		self._flying = true
		self._landing = false
		self._swimming = false
		self._flight_time = 0
		self._flight_duration = random_range(10, 18)
		self.fly = true
		local velocity = copy_velocity(self.object)
		if grounded then
			velocity.y = math.max(velocity.y, 3.5)
		end
		self.object:set_velocity(velocity)
		self.object:set_acceleration(vector.zero())
		self:set_animation("fly")
	elseif grounded then
		movement.land(self)
	else
		self._flying = false
		self._landing = true
		self.fly = true
		self.object:set_acceleration(vector.zero())
		self:set_animation("fly")
	end
	movement.update_ride_offsets(self)
end

local function approach(current, target, maximum_difference)
	if current < target then
		return math.min(current + maximum_difference, target)
	end
	return math.max(current - maximum_difference, target)
end

local function drive_flight(self, dtime)
	local controls = self.driver:get_player_control()
	local velocity = copy_velocity(self.object)
	local yaw = self.driver:get_look_horizontal() - (self.rotate or 0)
	local speed = self._ridden_speed
	if speed == nil then
		speed = velocity.x * -math.sin(yaw) + velocity.z * math.cos(yaw)
	end
	local target_speed = 0
	if controls.up then
		target_speed = FLY_SPEED
	elseif controls.down then
		target_speed = -FLY_SPEED
	end
	speed = approach(speed, target_speed, FLY_ACCELERATION * dtime)
	self._ridden_speed = speed

	local vertical_speed = self._ridden_vertical_speed
	if vertical_speed == nil then
		vertical_speed = velocity.y
	end
	local target_vertical_speed = 0
	if controls.jump and not controls.sneak then
		target_vertical_speed = FLY_SPEED
	elseif controls.sneak and not controls.jump then
		target_vertical_speed = -FLY_SPEED
	end
	vertical_speed = approach(vertical_speed, target_vertical_speed, FLY_ACCELERATION * dtime)
	self._ridden_vertical_speed = vertical_speed
	velocity.y = vertical_speed

	self:set_yaw(yaw, 2)
	velocity.x = -math.sin(yaw) * speed
	velocity.z = math.cos(yaw) * speed
	self.object:set_velocity(velocity)
	self.object:set_acceleration(vector.zero())
	self:set_animation(speed == 0 and velocity.y == 0 and "stand" or "fly")
end

local function drive_ground(self, dtime, swimming)
	local controls = self.driver:get_player_control()
	local velocity = copy_velocity(self.object)
	local yaw = self.driver:get_look_horizontal() - (self.rotate or 0)
	local speed = self._ridden_speed
	if speed == nil then
		speed = velocity.x * -math.sin(yaw) + velocity.z * math.cos(yaw)
	end
	local forward_speed = swimming and SWIM_SPEED or WALK_SPEED
	local reverse_speed = swimming and SWIM_SPEED or WALK_REVERSE_SPEED
	local acceleration = swimming and SWIM_ACCELERATION or WALK_ACCELERATION
	local target_speed = 0
	if controls.up then
		target_speed = forward_speed
	elseif controls.down then
		target_speed = -reverse_speed
	end
	speed = approach(speed, target_speed, acceleration * dtime)
	self._ridden_speed = speed
	self:set_yaw(yaw, 2)
	velocity.x = -math.sin(yaw) * speed
	velocity.z = math.cos(yaw) * speed

	if swimming then
		local vertical_speed = self._ridden_vertical_speed or velocity.y
		local target_vertical_speed = 0
		if controls.jump and not controls.sneak then
			target_vertical_speed = SWIM_VERTICAL_SPEED
		elseif controls.sneak and not controls.jump then
			target_vertical_speed = -SWIM_VERTICAL_SPEED
		end
		vertical_speed = approach(vertical_speed, target_vertical_speed, acceleration * dtime)
		self._ridden_vertical_speed = vertical_speed
		velocity.y = vertical_speed
		self.object:set_acceleration(vector.zero())
		self:set_animation("fly")
	else
		if controls.jump then
			local ground = movement.ground_distance(self)
			if ground ~= nil and ground <= GROUND_TOLERANCE and velocity.y <= 0 then
				velocity.y = self.jump_height or 6
			end
		end
		self.object:set_acceleration(vector.new(0, GRAVITY, 0))
		self:set_animation(speed == 0 and "stand" or "walk")
	end
	self.object:set_velocity(velocity)
end

function movement.update_ridden(self, dtime)
	movement.initialize(self)
	movement.update_swimming(self)
	local player = self.driver
	local controls = player:get_player_control()
	local aux1 = controls.aux1 and true or false
	local event = nil
	if aux1 and not self._aux1_held then
		if self._flying then
			movement.set_flight(self, false)
			event = self._landing and "landing" or "walk"
		elseif self._landing then
			movement.set_flight(self, true)
			event = "takeoff"
		else
			movement.set_flight(self, true)
			event = "takeoff"
		end
	end
	self._aux1_held = aux1

	local can_fly = self._flying or self._landing
	self.max_speed_forward = can_fly and FLY_SPEED or (self._swimming and SWIM_SPEED or WALK_SPEED)
	self.max_speed_reverse = can_fly and FLY_SPEED or (self._swimming and SWIM_SPEED or WALK_REVERSE_SPEED)
	self.acc = vector.zero()
	if can_fly then
		drive_flight(self, dtime)
	else
		drive_ground(self, dtime, self._swimming)
	end

	if self._landing then
		local velocity = copy_velocity(self.object)
		if not controls.jump then
			velocity.y = math.max(-3, velocity.y - 8 * dtime)
		end
		local ground = movement.ground_distance(self)
		if ground ~= nil and ground <= GROUND_TOLERANCE and velocity.y <= 0 then
			movement.land(self)
			event = "landed"
		else
			self.fly = true
			self.object:set_velocity(velocity)
			self.object:set_acceleration(vector.zero())
		end
	elseif self._flying then
		self.fly = true
		self.object:set_acceleration(vector.zero())
	else
		self.fly = false
	end
	movement.update_ride_offsets(self)
	return false, event
end

local function update_autonomous_flight(self, dtime)
	self.fly = true
	self.state = "walk"
	self.acc = vector.zero()
	self._flight_time = self._flight_time + dtime
	local ground = movement.ground_distance(self)
	if not self._landing and self._flight_time >= self._flight_duration and ground ~= nil then
		self._landing = true
	end

	local velocity = copy_velocity(self.object)
	local speed = AUTONOMOUS_SPEED
	if self._landing then
		speed = 1.2
		velocity.y = ground == nil and -1.5 or -2.5
		if ground ~= nil and ground <= GROUND_TOLERANCE and self._flight_time > 0.5 then
			movement.land(self)
			return
		end
	elseif self._flight_time < 1.5 then
		velocity.y = 2.5
	elseif ground ~= nil then
		if ground < 4 then
			velocity.y = 2
		elseif ground > 9 then
			velocity.y = -1.5
		else
			velocity.y = math.sin(self._flight_time * 2) * 0.35
		end
	else
		velocity.y = 0
	end

	if not self._landing then
		self._turn_timer = self._turn_timer - dtime
		if self._turn_timer <= 0 then
			self:turn_by((math.random() - 0.5) * 0.8, 4)
			self._turn_timer = random_range(2, 5)
		end
	end

	local yaw = (self.object:get_yaw() or 0) + (self.rotate or 0)
	velocity.x = -math.sin(yaw) * speed
	velocity.z = math.cos(yaw) * speed
	self.object:set_velocity(velocity)
	self.object:set_acceleration(vector.zero())
	self:set_animation("fly")
end

local function update_autonomous_swim(self, dtime)
	self.fly = false
	self.state = "walk"
	self.acc = vector.zero()
	self._swim_time = self._swim_time + dtime
	self._turn_timer = self._turn_timer - dtime
	if self._turn_timer <= 0 then
		self:turn_by((math.random() - 0.5) * 0.8, 4)
		self._turn_timer = random_range(2, 5)
	end
	local yaw = (self.object:get_yaw() or 0) + (self.rotate or 0)
	local velocity = copy_velocity(self.object)
	velocity.x = -math.sin(yaw) * AUTONOMOUS_SWIM_SPEED
	velocity.z = math.cos(yaw) * AUTONOMOUS_SWIM_SPEED
	velocity.y = math.sin(self._swim_time * 1.5) * 0.35
	self.object:set_velocity(velocity)
	self.object:set_acceleration(vector.zero())
	self:set_animation("fly")
end

function movement.update(self, dtime)
	movement.initialize(self)
	if self.driver then
		return movement.update_ridden(self, dtime)
	end
	movement.update_swimming(self)
	if self._flying or self._landing then
		update_autonomous_flight(self, dtime)
		return false
	end
	if self._swimming then
		update_autonomous_swim(self, dtime)
		return false
	end

	self.fly = false
	if not self.tamed and (self.state == "stand" or self.state == "walk") then
		self._flight_timer = self._flight_timer - dtime
		if self._flight_timer <= 0 then
			if movement.has_clearance(self) and math.random(1, 3) ~= 1 then
				movement.set_flight(self, true)
				return false
			end
			self._flight_timer = 5
		end
	end
	return true
end

return movement
