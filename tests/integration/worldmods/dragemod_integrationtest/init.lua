local client_enabled = minetest.settings:get_bool("dragemod_test_client", false)
local gait = dofile(minetest.get_modpath("dragemod") .. "/gait.lua")
local movement = dofile(minetest.get_modpath("dragemod") .. "/movement.lua")
local relogin_distance = tonumber(minetest.settings:get("dragemod_test_relogin_distance")) or 0
local finished = false
local server_checked = false
local test_storage = minetest.get_mod_storage()

local function is_tail_bone(bone)
	return bone:match("^tail%d+$") ~= nil
end

local function assert_clear_weather()
	assert(mcl_weather.get_weather() == "none", "Testverdenen har ikke klart vejr")
	assert(minetest.settings:get_bool("mcl_doWeatherCycle", true) == false, "Testverdenens vejrcyklus er ikke deaktiveret")
end

local function set_rain_for_reuse()
	assert(mcl_weather.change_weather("rain", nil, "dragemod_integrationtest"), "Regn kunne ikke sættes til genbrugstesten")
	assert(mcl_weather.get_weather() == "rain", "Regnen til genbrugstesten blev ikke gemt")
end

local function check_spawn_registration()
	local spawn_path = minetest.get_modpath("dragemod") .. "/spawn.lua"
	local file = io.open(spawn_path, "r")
	if not file then
		return
	end
	file:close()
	local spawn = dofile(spawn_path)
	local definition = nil
	local mobs = {}
	function mobs:spawn_setup(candidate)
		definition = candidate
	end
	spawn.setup(mobs, minetest.settings, "dragemod:drage")
	local expected_chance = tonumber(minetest.settings:get("dragemod_test_expected_chance")) or 0
	local expected_cap = tonumber(minetest.settings:get("dragemod_test_expected_cap")) or 3
	if expected_chance == 0 then
		assert(definition == nil, "Naturlig dragefremkomst skulle være deaktiveret")
		return
	end
	assert(definition, "Den naturlige dragefremkomst mangler")
	assert(definition.chance == expected_chance, "Dragens fremkomstvægt er forkert")
	if expected_cap == 0 then
		assert(definition.soft_cap == nil, "Dragens bestandloft skulle være deaktiveret")
	else
		assert(definition.soft_cap == expected_cap, "Dragens bestandloft er forkert")
	end
end

local function finish(success, message, wait_for_player)
	if finished then
		return
	end
	if success and wait_for_player and client_enabled then
		local text = "DRAGEMOD_INTEGRATION_SERVER_OK: " .. tostring(message)
		minetest.log("action", text)
		print(text)
		return
	end
	finished = true
	local status = success and "OK" or "FEJL"
	local text = "DRAGEMOD_INTEGRATION_" .. status .. ": " .. tostring(message)
	minetest.log("action", text)
	print(text)
	minetest.request_shutdown()
end

local function make_platform(center)
	for x = center.x - 3, center.x + 3 do
		for z = center.z - 3, center.z + 3 do
			minetest.set_node({x = x, y = center.y - 1, z = z}, {name = "mcl_core:stone"})
			for y = center.y, center.y + 8 do
				minetest.set_node({x = x, y = y, z = z}, {name = "air"})
			end
		end
	end
end

local function spawn_dragon(center, staticdata)
	make_platform(center)
	local object = minetest.add_entity(center, "dragemod:drage", staticdata)
	assert(object and object:is_valid(), "Dragen kunne ikke spawnes")
	local entity = object:get_luaentity()
	assert(entity and entity.name == "dragemod:drage", "Drageentiteten mangler")
	entity.do_custom(entity, 0)
	assert(object:is_valid(), "Dragen blev inaktiv under kontrollen")
	return object, entity
end

local function execute_server_checks()
	if server_checked then
		return
	end
	server_checked = true
	local ok, err = xpcall(function()
		assert_clear_weather()
		check_spawn_registration()
		local spawn_pos = {x = 0, y = 80, z = 0}
		local object, entity = spawn_dragon(spawn_pos, minetest.serialize({can_despawn = true}))
		assert(entity.can_despawn == false, "Ældre aflastningsdata blev ikke tilsidesat")
		assert(minetest.registered_items["dragemod:drage"], "Gydeægget mangler")
		assert(minetest.registered_entities["dragemod:drage_visual"], "Modelentiteten mangler")
		local controller_properties = minetest.registered_entities["dragemod:drage"].initial_properties
		assert(controller_properties.visual == "mesh", "Styreentiteten bruger ikke mesh")
		assert(controller_properties.mesh == "dragemod_usynlig.obj", "Styreentiteten bruger ikke den usynlige rotationsmesh")
		assert(controller_properties.visual_size.z == 1, "Styreentitetens skala ændrer de vedhæftede modeller")
		assert(entity.animation and next(entity.animation) == nil, "Styreentiteten har aktive animationsdata")
		assert(minetest.registered_entities["dragemod:drage_visual"].initial_properties.visual == "mesh", "Den synlige model bruger ikke mesh")
		local expected_mesh = minetest.settings:get("dragemod_test_expected_mesh")
		local current_model = expected_mesh == "dragemod_drage.b3d"
		if expected_mesh and expected_mesh ~= "" then
			assert(minetest.registered_entities["dragemod:drage_visual"].initial_properties.mesh == expected_mesh, "Den synlige model bruger ikke dragemeshen")
		end
		local expected_texture = minetest.settings:get("dragemod_test_expected_texture")
		if expected_texture and expected_texture ~= "" then
			assert(minetest.registered_entities["dragemod:drage_visual"].initial_properties.textures[1] == expected_texture, "Den synlige model bruger ikke den rettede tekstur")
		end
		assert(minetest.registered_entities["dragemod:drage_halsbaand"], "Halsbåndsentiteten mangler")
		local sheep_definition = minetest.registered_entities["mobs_mc:sheep"]
		assert(sheep_definition and sheep_definition.can_despawn == false, "Fårs aflastning er ændret")
		assert(
			minetest.registered_entities["dragemod:drage"].can_despawn == sheep_definition.can_despawn,
			"Dragens aflastning svarer ikke til fårs"
		)
		local visual = entity._visual
		assert(visual and visual:get_pos(), "Den synlige model mangler")
		local visual_entity = visual:get_luaentity()
		assert(visual_entity and visual_entity.name == "dragemod:drage_visual", "Forkert modelentitet")
		local parent, _, position = visual:get_attach()
		assert(parent == object, "Modellen er ikke vedhæftet dragen")
		assert(math.abs(position.y - gait.ground_offset) < 0.0001, "Modellens ganghøjdeoffset er forkert")
		local visual_pos = visual:get_pos()
		minetest.set_node(visual_pos, {name = "mcl_core:stone"})
		visual_entity.on_step(visual_entity, 0)
		local visual_properties = visual:get_properties()
		assert(visual_properties.glow == minetest.LIGHT_MAX, "Modellens fulde lys mangler inde i en blok")
		assert(visual_properties.shaded == false, "Modellens skygge blev ikke deaktiveret inde i en blok")
		minetest.set_node(visual_pos, {name = "air"})
		visual_entity.on_step(visual_entity, 0)
		visual_properties = visual:get_properties()
		assert(visual_properties.glow == 12, "Modellens minimumsbelysning blev ikke genoprettet")
		assert(visual_properties.shaded == true, "Modellens almindelige skygge blev ikke genoprettet")

		object:set_pos(spawn_pos)
		object:set_velocity(vector.zero())
		entity._flying = false
		entity._landing = false
		visual_entity.on_step(visual_entity, 0)
		if current_model then
			visual_entity._walk_strength = 0
			visual_entity._tail_phase = 0
			visual_entity.on_step(visual_entity, 0.1)
			local idle_first = visual:get_bone_overrides()
			visual_entity.on_step(visual_entity, 0.4)
			local idle_second = visual:get_bone_overrides()
			local idle_moved = false
			for index = 1, 12 do
				local bone = "tail" .. index
				local first_override = idle_first[bone]
				local second_override = idle_second[bone]
				assert(first_override and second_override, "Hvilehalens knogle mangler: " .. bone)
				local base = gait.static[bone] or gait.neutral[bone]
				assert(base, "Hvilehalens grundstilling mangler: " .. bone)
				local first_angle = first_override.rotation.vec.x
				local second_angle = second_override.rotation.vec.x
				assert(math.abs(second_angle - math.rad(base.x)) <= math.rad(2.4) + 0.0001, "Hvilehalens udsving er for stort: " .. bone)
				if math.abs(second_angle - first_angle) > 0.0001 then
					idle_moved = true
				end
			end
			assert(idle_moved, "Hvilehalen bevæger sig ikke")
		end
		visual_entity._walk_phase = 0
		visual_entity._walk_strength = 1
		visual_entity._tail_phase = 0
		object:set_velocity(vector.new(0, 0, 2.5))
		for _ = 1, 5 do
			visual_entity.on_step(visual_entity, 0.1)
		end
		local ground_range, ground_speed = visual:get_animation()
		assert(ground_range.x == 0 and ground_range.y == 0, "Jordmodellens frameområde er ikke frosset")
		assert(ground_speed == 0, "Jordmodellens flyveframes afspilles stadig")
		local ground_overrides = visual:get_bone_overrides()
		local _, _, ground_position = visual:get_attach()
		assert(math.abs(ground_position.y - gait.ground_offset) < 0.0001, "Gangoffset blev ikke genaktiveret")
		assert(math.abs(visual_entity._walk_phase - 0.25) < 0.0001, "Gangfasen er forkert")
		assert(math.abs(visual_entity._walk_strength - 1) < 0.0001, "Gangstyrken er forkert")
		if current_model then
			assert(math.abs(visual_entity._tail_phase - 0.125) < 0.0001, "Halefasen følger ikke hvileanimationshastigheden")
		end
		for bone, angles in pairs(gait.keys[33]) do
			if not is_tail_bone(bone) then
				local override = ground_overrides[bone]
				assert(override, "Gangnøglens knogleoverstyring mangler: " .. bone)
				for _, axis in ipairs({"x", "y", "z"}) do
					assert(math.abs(override.rotation.vec[axis] - math.rad(angles[axis])) < 0.0001, "Gangnøglens vinkel er forkert: " .. bone)
				end
			end
		end
		if current_model then
			for index = 1, 12 do
				local bone = "tail" .. index
				local override = ground_overrides[bone]
				local base = gait.static[bone] or gait.neutral[bone]
				assert(override and base, "Ganghalens knogle mangler: " .. bone)
				local phase = visual_entity._tail_phase - (index - 1) * gait.tail_phase_step
				local expected = math.rad(base.x) + math.rad(gait.tail_amplitude) * math.sin(2 * math.pi * phase)
				assert(math.abs(override.rotation.vec.x - expected) < 0.0001, "Ganghalen bruger ikke hvileanimationen: " .. bone)
			end
		end
		for bone, angles in pairs(gait.static) do
			if not is_tail_bone(bone) then
				local override = ground_overrides[bone]
				assert(override and override.rotation.absolute == false, "Jordstillingens knogle mangler: " .. bone)
				for _, axis in ipairs({"x", "y", "z"}) do
					assert(math.abs(override.rotation.vec[axis] - math.rad(angles[axis])) < 0.0001, "Jordstillingens vinkel er forkert: " .. bone)
				end
			end
		end
		local wing_angle = ground_overrides["wingbone1left"].rotation.vec.y
		visual_entity.on_step(visual_entity, 0.1)
		ground_overrides = visual:get_bone_overrides()
		assert(math.abs(ground_overrides["wingbone1left"].rotation.vec.y - wing_angle) < 0.0001, "Vingerne bevæger sig under gang")
		object:set_velocity(vector.new(0, 0, 6))
		visual_entity.on_step(visual_entity, 0.1)
		assert(math.abs(visual_entity._walk_phase - 0.1) < 0.0001, "Gangfasen loftes ved ridningshastighed")

		entity._flying = true
		entity._current_animation = "fly"
		object:set_velocity(vector.new(0, 25, 25))
		visual_entity.on_step(visual_entity, 0.1)
		local flight_range, flight_speed = visual:get_animation()
		assert(flight_range.x == 0 and flight_range.y == 20, "Flyveframes blev ikke genoptaget")
		assert(flight_speed == 20, "Flyveanimationens hastighed er ikke loftet")
		local _, _, flight_position = visual:get_attach()
		assert(flight_position.y == -30, "Flyveoffset blev ikke genaktiveret")
		local cleared_overrides = visual:get_bone_overrides()
		local cleared_bones = {}
		for bone in pairs(gait.static) do
			cleared_bones[bone] = true
		end
		for bone in pairs(gait.neutral) do
			cleared_bones[bone] = true
		end
		for bone in pairs(cleared_bones) do
			local override = cleared_overrides[bone]
			assert(override, "Knogleposten mangler efter flyveovergangen: " .. bone)
			assert(override.rotation.vec.x == 0 and override.rotation.vec.y == 0 and override.rotation.vec.z == 0, "Knoglerotationen blev ikke nulstillet: " .. bone)
			assert(override.position.vec.x == 0 and override.position.vec.y == 0 and override.position.vec.z == 0, "Knoglepositionen blev ikke nulstillet: " .. bone)
			assert(override.scale.vec.x == 1 and override.scale.vec.y == 1 and override.scale.vec.z == 1, "Knogleskalaen blev ikke nulstillet: " .. bone)
		end

		minetest.set_node(spawn_pos, {name = "mcl_core:water_source"})
		object:set_pos(spawn_pos)
		object:set_velocity(vector.zero())
		entity.tamed = true
		entity._flying = false
		entity._landing = false
		entity._swimming = false
		local swim_skip = entity.do_custom(entity, 0.1)
		assert(swim_skip == false, "Svømning blev ikke overtaget af dragens bevægelseskode")
		assert(entity._swimming == true, "Dragen registrerede ikke vand")
		visual_entity.on_step(visual_entity, 0.1)
		local swim_range = visual:get_animation()
		assert(swim_range.x == 0 and swim_range.y == 20, "Svømmeframes blev ikke afspillet")
		local _, _, swim_position = visual:get_attach()
		assert(swim_position.y == -30, "Svømmeoffset er forkert")
		minetest.set_node(spawn_pos, {name = "air"})
		entity.do_custom(entity, 0.1)
		assert(entity._swimming == false, "Dragen forblev i svømmetilstand på land")
		visual_entity.on_step(visual_entity, 0.1)
		local _, _, landed_position = visual:get_attach()
		assert(math.abs(landed_position.y - gait.ground_offset) < 0.0001, "Gangoffset blev ikke genoprettet efter svømning")

		object:set_pos(spawn_pos)
		object:set_velocity(vector.zero())
		object:set_acceleration(vector.zero())
		entity.tamed = false
		entity.state = "stand"
		entity._flying = false
		entity._landing = false
		entity._flight_timer = 0
		entity.fly = false

		local previous_random = math.random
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
		local flight_ok, flight_err = xpcall(function()
			local skip = entity.do_custom(entity, 0.1)
			assert(skip == false, "Let blev ikke overtaget af dragens bevægelseskode")
			assert(entity._flying == true, "Dragen lettede ikke")
			assert(entity.fly == true, "Flyvetilstand blev ikke aktiveret")
		end, debug.traceback)
		math.random = previous_random
		assert(flight_ok, flight_err)

		object:set_pos(spawn_pos)
		object:set_velocity(vector.new(0, -2, 0))
		entity._flying = false
		entity._landing = true
		entity._flight_time = 1
		entity.fly = true
		local skip = entity.do_custom(entity, 0.1)
		assert(skip == false, "Landing blev ikke behandlet")
		assert(entity._landing == false, "Dragen landede ikke")
		assert(entity.fly == false, "Flyvetilstand blev ikke deaktiveret")

		local controls = {up = true, jump = true}
		local fake_player = {}
		function fake_player:get_player_control()
			return controls
		end
		function fake_player:get_look_horizontal()
			return 0
		end
		entity.driver = fake_player
		entity._flying = false
		entity._landing = false
		controls.up = true
		controls.jump = false
		for _ = 1, 40 do
			entity.check_death_and_slow_mob(entity)
			entity.do_custom(entity, 0.1)
		end
		local velocity = object:get_velocity()
		assert(math.abs(velocity.z - 6) < 0.001, "Dragens gangfart blev dæmpet af væsenmotoren")
		entity._flying = true
		controls.jump = true
		for _ = 1, 40 do
			entity.check_death_and_slow_mob(entity)
			entity.do_custom(entity, 0.1)
		end
		local fast_speed = tonumber(minetest.settings:get("movement_speed_fast"))
		velocity = object:get_velocity()
		assert(math.abs(velocity.z - fast_speed) < 0.001, "Dragens flyvehastighed svarer ikke til spillerens")
		assert(math.abs(velocity.y - fast_speed) < 0.001, "Dragens opstigning svarer ikke til spillerens")
		controls.up = false
		controls.jump = false
		for _ = 1, 40 do
			entity.check_death_and_slow_mob(entity)
			entity.do_custom(entity, 0.1)
		end
		velocity = object:get_velocity()
		assert(math.abs(velocity.z) < 0.001, "Dragen bremsede ikke horisontalt")
		assert(math.abs(velocity.y) < 0.001, "Dragen bremsede ikke vertikalt")
		entity.driver = nil
		entity._flying = false
		entity.fly = false
		if not client_enabled then
			set_rain_for_reuse()
		end
		finish(true, "opstart, gydeæg, model, let, landing, flyvehastighed og klart vejr", true)
	end, debug.traceback)
	if not ok then
		finish(false, err)
	end
end

local function find_start_dragons(player)
	local objects = {}
	for _, object in ipairs(minetest.get_objects_inside_radius(player:get_pos(), 80)) do
		local entity = object:get_luaentity()
		if entity and entity._start_dragon then
			table.insert(objects, object)
		end
	end
	return objects
end

local function find_start_dragon(player)
	for _, object in ipairs(find_start_dragons(player)) do
		local entity = object:get_luaentity()
		if entity._visual and entity._visual:get_pos() then
			return object, entity
		end
	end
	return nil, nil
end

local function execute_visual_click_check(player, player_name)
	local player_pos = player:get_pos()
	local regression_center = {
		x = math.floor(player_pos.x) + 20,
		y = math.floor(player_pos.y),
		z = math.floor(player_pos.z) + 20,
	}
	local regression_object, regression_entity = spawn_dragon(regression_center)
	regression_entity.tamed = true
	regression_entity.owner = player_name
	regression_entity._saddle = true
	regression_object:set_yaw(0)
	player:set_wielded_item(ItemStack(""))
	local visual_pos = regression_entity._visual:get_pos()
	local wing_target = {x = visual_pos.x - 3, y = visual_pos.y + 4.5, z = visual_pos.z}
	local ray = minetest.raycast(
		{x = wing_target.x, y = wing_target.y, z = wing_target.z + 12},
		wing_target,
		true,
		false
	)
	local hit = nil
	for pointed in ray do
		if pointed.type == "object" then
			hit = pointed.ref
			break
		end
	end
	assert(hit == regression_entity._visual, "Vingepunktet ramte ikke den synlige dragemodel")
	regression_entity._visual:right_click(player)
	assert(regression_entity.driver == player, "Højreklik på den synlige model monterede ikke spilleren")
	regression_entity._visual:right_click(player)
	assert(regression_entity.driver == nil, "Højreklik på den synlige model afmonterede ikke spilleren")
	assert(player:get_attach() == nil, "Spilleren er stadig vedhæftet efter afstigning fra modellen")
	regression_object:remove()
end

local function execute_player_checks(player, attempts)
	attempts = attempts or 0
	local phase = test_storage:get_int("genindlogging_fase")
	if phase == 1 and attempts == 0 and relogin_distance > 0 then
		local original = minetest.string_to_pos(test_storage:get_string("genindlogging_original"))
		if original then
			local prepared, prepare_err = xpcall(function()
				local replacements = find_start_dragons(player)
				test_storage:set_int("genindlogging_erstatninger", #replacements)
				local center = {x = math.floor(original.x), y = math.floor(original.y), z = math.floor(original.z)}
				make_platform(center)
				player:set_pos({x = original.x, y = center.y, z = original.z})
			end, debug.traceback)
			if not prepared then
				finish(false, prepare_err)
				return
			end
			minetest.after(1, function()
				execute_player_checks(player, 1)
			end)
			return
		end
	end
	local start_objects = find_start_dragons(player)
	local start_object, start_entity = find_start_dragon(player)
	if (#start_objects == 0 or not start_object) and attempts < 20 then
		minetest.after(0.5, function()
			execute_player_checks(player, attempts + 1)
		end)
		return
	end
	local ok, err = xpcall(function()
		local player_name = player:get_player_name()
		local current_model = minetest.settings:get("dragemod_test_expected_mesh") == "dragemod_drage.b3d"
		assert_clear_weather()
		assert(minetest.settings:get_bool("creative_mode", false), "Testverdenen er ikke i kreativtilstand")
		assert(minetest.is_creative_enabled(player_name), "Testspilleren er ikke i kreativtilstand")
		assert(start_object, "Startdragen med synlig model fremkom ikke nær spilleren")
		assert(#start_objects == 1, "Startdragen findes ikke præcis én gang nær spilleren: " .. #start_objects)
		assert(start_entity.tamed == true, "Startdragen er ikke tæmmet")
		assert(start_entity.owner == player_name, "Startdragen fik forkert ejer")
		assert(start_entity._saddle == true, "Startdragen har ingen sadel")
		assert(start_entity.persistent == true, "Startdragen er ikke blivende")
		assert(start_entity._collar, "Startdragen har intet halsbånd")
		local collar_parent, collar_bone = start_entity._collar:get_attach()
		assert(collar_parent == start_entity._visual and collar_bone == "neck1", "Startdragens halsbånd sidder forkert")
		assert(not start_entity.driver, "Startdragen har en fastlåst rytter før montering")
		assert(player:get_attach() == nil, "Spilleren er vedhæftet før montering")
		if current_model then
			local start_collar_entity = start_entity._collar:get_luaentity()
			minetest.registered_entities["dragemod:drage_halsbaand"].on_step(start_collar_entity, 0)
			assert(start_entity._collar:get_properties().textures[1] == "dragemod_sadel.png", "Startdragens sadelmarkering mangler")
			local collar_scale = start_entity._collar:get_properties().visual_size
			local visual_scale = start_entity._visual:get_properties().visual_size
			assert(collar_scale.x == 1.25 and collar_scale.y == 1.25 and collar_scale.z == 1.25, "Startdragens halsbånd har forkert egen skalering")
			assert(visual_scale.x == 3 and collar_scale.x * visual_scale.x == 3.75, "Startdragens halsbånd har forkert effektiv skalering")
			execute_visual_click_check(player, player_name)
		end
		if phase == 0 then
			start_entity._genindlogging_test_id = "bevaret-startdrage"
		elseif phase == 1 then
			assert(start_entity._genindlogging_test_id == "bevaret-startdrage", "Den oprindelige startdrage blev ikke genbrugt efter genindlogging")
			assert(type(start_entity._start_dragon_id) == "string" and start_entity._start_dragon_id ~= "", "Den migrerede startdrage mangler en entydig identitet")
		else
			error("Ukendt genindlogningsfase: " .. phase)
		end

		local player_pos = player:get_pos()
		local center = {
			x = math.floor(player_pos.x) + 3,
			y = math.floor(player_pos.y),
			z = math.floor(player_pos.z),
		}
		local object, entity = spawn_dragon(center)

		player:set_wielded_item(ItemStack("mcl_mobitems:beef 4"))
		for _ = 1, 4 do
			object:right_click(player)
		end
		assert(entity.tamed == true, "Dragen blev ikke tæmmet")
		assert(entity.owner == player_name, "Dragen fik forkert ejer")
		entity.do_custom(entity, 0)
		assert(entity._collar, "Tæmningen oprettede ikke halsbåndet")
		local tamed_collar_parent, tamed_collar_bone = entity._collar:get_attach()
		assert(tamed_collar_parent == entity._visual and tamed_collar_bone == "neck1", "Halsbåndet blev ikke vedhæftet neck1")
		if current_model then
			local collar_entity = entity._collar:get_luaentity()
			minetest.registered_entities["dragemod:drage_halsbaand"].on_step(collar_entity, 0)
			assert(entity._collar:get_properties().textures[1] == "dragemod_halsbaand.png", "Tæmmet drage uden sadel har ikke rød markering")
		end

		player:set_wielded_item(ItemStack("mcl_mobitems:saddle 1"))
		object:right_click(player)
		assert(entity._saddle == true, "Sadlen blev ikke monteret")
		if current_model then
			local collar_entity = entity._collar:get_luaentity()
			minetest.registered_entities["dragemod:drage_halsbaand"].on_step(collar_entity, 0)
			assert(entity._collar:get_properties().textures[1] == "dragemod_sadel.png", "Sadlen ændrede ikke markeringen til guld")
		end

		player:set_wielded_item(ItemStack(""))
		player:set_fov(1.2, true, 0.25)
		object:right_click(player)
		assert(entity.driver == player, "Spilleren steg ikke op")
		local fov, fov_multiplier, fov_transition = player:get_fov()
		assert(math.abs(fov - 1.2) < 0.0001 and fov_multiplier == true and math.abs(fov_transition - 0.25) < 0.0001, "Ridning ændrede spillerens FOV")
		local anchor = entity._ride_anchor
		assert(anchor, "Rytterankeret mangler")
		local anchor_parent, anchor_bone, anchor_position, anchor_rotation = anchor:get_attach()
		assert(anchor_parent == entity._visual, "Rytterankeret er ikke vedhæftet den synlige model")
		assert(anchor_bone == "body", "Rytterankeret er ikke vedhæftet bodyknoglen")
		assert(math.abs(anchor_position.y - gait.rider_offset) < 0.0001, "Rytterankerets højdeoffset er forkert")
		assert(anchor_rotation.x == -90, "Rytterankerets modrotation er forkert")
		local parent, _, position = player:get_attach()
		assert(parent == anchor, "Spilleren er ikke vedhæftet rytterankeret")
		assert(position.y == 0, "Rytterens gangoffset er forkert")
		local eye_offset, third_back, third_front = player:get_eye_offset()
		assert(eye_offset.y == 20, "Kameraets gangoffset er forkert")
		assert(third_back.z == -5 and third_front.z == -5, "Kameraets tredjepersons gangoffset er forkert")
		entity._flying = true
		entity.do_custom(entity, 0.1)
		parent, _, position = player:get_attach()
		assert(parent == anchor, "Spilleren slap rytterankeret ved let")
		assert(position.y == 0, "Rytterens flyveoffset er forkert")
		eye_offset, third_back, third_front = player:get_eye_offset()
		assert(eye_offset.y == 10, "Kameraets flyveoffset er forkert")
		assert(third_back.z == -5 and third_front.z == -5, "Kameraets tredjepersons flyveoffset er forkert")
		anchor_parent, anchor_bone, anchor_position, anchor_rotation = anchor:get_attach()
		assert(anchor_parent == entity._visual and anchor_bone == "body", "Rytterankeret slap bodyknoglen ved let")
		assert(math.abs(anchor_position.y - gait.rider_offset) < 0.0001, "Rytterankerets flyveoffset er forkert")
		assert(anchor_rotation.x == -90, "Rytterankerets flyverotation er forkert")

		object:right_click(player)
		assert(entity.driver == nil, "Spilleren steg ikke ned")
		assert(player:get_attach() == nil, "Spilleren er stadig vedhæftet")
		eye_offset, third_back, third_front = player:get_eye_offset()
		assert(eye_offset.y == 0, "Kameraoffset blev ikke nulstillet ved afstigning")
		assert(third_back.z == 0 and third_front.z == 0, "Tredjepersonsoffset blev ikke nulstillet ved afstigning")
		fov, fov_multiplier, fov_transition = player:get_fov()
		assert(math.abs(fov - 1.2) < 0.0001 and fov_multiplier == true and math.abs(fov_transition - 0.25) < 0.0001, "Spillerens FOV blev ikke bevaret ved afstigning")
		player:set_fov(0)
		object:remove()
		if phase == 1 then
			local start_pos = start_object:get_pos()
			local ground_center = {x = math.floor(start_pos.x), y = math.floor(start_pos.y), z = math.floor(start_pos.z)}
			make_platform(ground_center)
			start_object:set_pos({x = start_pos.x, y = ground_center.y + 0.01, z = start_pos.z})
			start_object:set_velocity(vector.zero())
			local ground = movement.ground_distance(start_entity)
			assert(ground and ground <= 0.45, "Den genindlæste startdrage står ikke på fast grund før montering")
			player:set_wielded_item(ItemStack(""))
			player:set_fov(1.2, true, 0.25)
			start_object:right_click(player)
			assert(start_entity.driver == player, "Den genindlæste startdrage kunne ikke monteres")
			local start_anchor = start_entity._ride_anchor
			assert(start_anchor, "Den genindlæste startdrages rytteranker mangler")
			local start_parent, start_bone, start_position, start_rotation = start_anchor:get_attach()
			assert(start_parent == start_entity._visual, "Det genindlæste rytteranker er ikke vedhæftet den synlige model")
			assert(start_bone == "body", "Det genindlæste rytteranker er ikke vedhæftet bodyknoglen")
			assert(math.abs(start_position.y - gait.rider_offset) < 0.0001, "Det genindlæste rytterankers højdeoffset er forkert")
			assert(start_rotation.x == -90, "Det genindlæste rytterankers modrotation er forkert")
			local anchor_count = 0
			for _, object in ipairs(minetest.get_objects_inside_radius(player:get_pos(), 80)) do
				local anchor_entity = object:get_luaentity()
				if anchor_entity and anchor_entity.name == "dragemod:drage_rytter" then
					local parent = object:get_attach()
					if parent == start_entity._visual then
						anchor_count = anchor_count + 1
					end
				end
			end
			assert(anchor_count == 1, "Den genindlæste model har ikke præcis ét rytteranker: " .. anchor_count)
			local rider_parent, _, rider_position = player:get_attach()
			assert(rider_parent == start_anchor, "Spilleren er ikke vedhæftet det genindlæste rytteranker")
			assert(rider_position.y == 0, "Rytterens offset efter genindlogging er forkert")
			local start_eye, start_back, start_front = player:get_eye_offset()
			assert(start_eye.y == 20, "Kameraets gangoffset efter genindlogging er forkert: øje=" .. tostring(start_eye.y) .. ", pose=" .. tostring(start_entity._ride_pose) .. ", drageoffset=" .. tostring(start_entity.driver_eye_offset and start_entity.driver_eye_offset.y) .. ", flyver=" .. tostring(start_entity._flying) .. ", lander=" .. tostring(start_entity._landing) .. ", svømmer=" .. tostring(start_entity._swimming))
			assert(start_back.z == -5 and start_front.z == -5, "Tredjepersonsoffset efter genindlogging er forkert")
			local start_fov, start_multiplier, start_transition = player:get_fov()
			assert(math.abs(start_fov - 1.2) < 0.0001 and start_multiplier == true and math.abs(start_transition - 0.25) < 0.0001, "Montering efter genindlogging ændrede FOV")
			start_object:right_click(player)
			assert(start_entity.driver == nil, "Spilleren steg ikke ned fra den genindlæste startdrage")
			assert(player:get_attach() == nil, "Spilleren er stadig vedhæftet efter genindlogging og afstigning")
			start_eye, start_back, start_front = player:get_eye_offset()
			assert(start_eye.y == 0 and start_back.z == 0 and start_front.z == 0, "Kameraoffset blev ikke nulstillet efter genindlogging og afstigning")
			start_fov, start_multiplier, start_transition = player:get_fov()
			assert(math.abs(start_fov - 1.2) < 0.0001 and start_multiplier == true and math.abs(start_transition - 0.25) < 0.0001, "FOV blev ikke bevaret efter genindlogging og afstigning")
			player:set_fov(0)
			test_storage:set_int("genindlogging_fase", 2)
		else
			test_storage:set_int("genindlogging_fase", 1)
		end
		local remaining = find_start_dragons(player)
		assert(#remaining == 1 and remaining[1] == start_object, "Startdragen blev dubleret eller udskiftet under testen")
		if phase == 1 then
			local replacements = test_storage:get_int("genindlogging_erstatninger")
			assert(replacements == 0, "Genindlogging spawnede " .. replacements .. " erstatning(er), efter at originalen var genfundet og monteret")
		end
		if phase == 0 then
			local original = start_object:get_pos()
			local ground_center = {x = math.floor(original.x), y = math.floor(original.y), z = math.floor(original.z)}
			make_platform(ground_center)
			start_object:set_pos({x = original.x, y = ground_center.y + 0.01, z = original.z})
			start_object:set_velocity(vector.zero())
			start_object:set_acceleration(vector.zero())
			start_entity.do_custom = function()
				return true
			end
			original = start_object:get_pos()
			test_storage:set_string("genindlogging_original", minetest.pos_to_string(original))
			if relogin_distance > 0 then
				local distant = {x = math.floor(original.x) + relogin_distance, y = math.floor(original.y) + 10, z = math.floor(original.z) + relogin_distance}
				make_platform(distant)
				player:set_pos({x = distant.x + 0.5, y = distant.y, z = distant.z + 0.5})
			end
		end
		mcl_gamemode.set_gamemode(player, "survival")
		assert(not minetest.is_creative_enabled(player_name), "Overlevelsestilstanden til genbrugstesten blev ikke gemt")
		set_rain_for_reuse()
		finish(true, "opstart, startdrage, model, let, landing, tæmning, sadel, rytteranker, ridning, afstigning, genindlogging, kreativ genbrug og klart vejr")
	end, debug.traceback)
	if not ok then
		finish(false, err)
	end
end

minetest.register_on_mods_loaded(function()
	minetest.after(2, function()
		local ok, err = xpcall(function()
			minetest.emerge_area(
				{x = -4, y = 70, z = -4},
				{x = 4, y = 90, z = 4},
				execute_server_checks
			)
		end, debug.traceback)
		if not ok then
			finish(false, err)
		end
	end)
end)

minetest.register_on_joinplayer(function(player)
	if not client_enabled then
		return
	end
	local delay = test_storage:get_int("genindlogging_fase") == 1 and relogin_distance > 0 and 6 or 2
	minetest.after(delay, function()
		execute_player_checks(player)
	end)
end)
