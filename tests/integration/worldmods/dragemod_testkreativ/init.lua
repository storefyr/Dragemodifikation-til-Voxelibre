minetest.register_on_joinplayer(function(player)
	local player_name = player:get_player_name()
	minetest.after(0, function()
		local joined_player = minetest.get_player_by_name(player_name)
		if joined_player then
			mcl_gamemode.set_gamemode(joined_player, "creative")
		end
	end)
end)
