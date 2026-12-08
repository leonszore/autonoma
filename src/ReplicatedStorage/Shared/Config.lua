-- AUTONOMA: Garage to Global
-- Shared configuration: world, nations, focuses, ranks, parts catalog, monetization.
-- All names are fictional.

local Config = {}

Config.GameName = "FRONTIER DOMINION" -- display name; DataStoreName below stays unchanged so saves survive
Config.Version = "0.4.0" -- bump on every release; shown in logs
Config.DataStoreName = "AUTONOMA_Player_v1"
Config.ExpoIntervalSeconds = 20 * 60
Config.SeasonLengthDays = 14
Config.StartingCredits = 1500

-- Optional real-LLM hook for ARC. Leave disabled unless you run your own proxy
-- (HttpService must be enabled in Game Settings > Security).
Config.ARC_LLM = {
	Enabled = false,
	Url = "https://your-proxy.example.com/arc", -- your own server; never put API keys in game scripts
}

---------------------------------------------------------------- World
Config.WorldSize = 12000 -- studs across
Config.OceanCenter = Vector3.new(0, 0, 0)
Config.OceanRadius = 2000
Config.SeaLevel = 0

Config.Continents = {
	{ Id = "Norvane", Biome = "Tundra", Color = Color3.fromRGB(205, 215, 225), Material = Enum.Material.Snow,
		Angle = 90, Bonus = { Stat = "Durability", Mult = 1.10 },
		Nations = { "Valkreth", "Isenmark" } },
	{ Id = "Solmara", Biome = "Plains", Color = Color3.fromRGB(110, 160, 85), Material = Enum.Material.Grass,
		Angle = 150, Bonus = { Stat = "BuildSpeed", Mult = 1.10 },
		Nations = { "Corvalia", "Brenhold" } },
	{ Id = "Kethari", Biome = "Desert", Color = Color3.fromRGB(215, 185, 130), Material = Enum.Material.Sand,
		Angle = 210, Bonus = { Stat = "Range", Mult = 1.10 },
		Nations = { "Saffrane", "Dunemar" } },
	{ Id = "Auralis", Biome = "Jungle", Color = Color3.fromRGB(60, 130, 70), Material = Enum.Material.LeafyGrass,
		Angle = 270, Bonus = { Stat = "Research", Mult = 1.10 },
		Nations = { "Verdessa", "Lumiq" } },
	{ Id = "Drakmoor", Biome = "Volcanic", Color = Color3.fromRGB(70, 60, 60), Material = Enum.Material.Basalt,
		Angle = 330, Bonus = { Stat = "ArmorCost", Mult = 0.90 },
		Nations = { "Ashgrad", "Tor Velen" } },
	{ Id = "Veyra", Biome = "Islands", Color = Color3.fromRGB(225, 210, 160), Material = Enum.Material.Sand,
		Angle = 30, Bonus = { Stat = "Stealth", Mult = 1.10 },
		Nations = { "Coralis", "Seravin" } },
}

---------------------------------------------------------------- Focuses
Config.Focuses = {
	Drones = { Display = "Drones", Icon = "rbxassetid://0", Range = "DroneCourse",
		Blurb = "Quadcopters, fixed-wing and swarms. Balance battery against payload." },
	Missiles = { Display = "Missiles & Rockets", Icon = "rbxassetid://0", Range = "MissileField",
		Blurb = "Guided missiles and launch vehicles. Thrust, guidance and stages." },
	Robots = { Display = "Ground Robots", Icon = "rbxassetid://0", Range = "RobotArena",
		Blurb = "Legged and wheeled robots. Terrain mobility and autonomy." },
	Armor = { Display = "Armor", Icon = "rbxassetid://0", Range = "ProvingGround",
		Blurb = "Tanks and uncrewed ground vehicles. Armor against speed." },
	Naval = { Display = "Naval", Icon = "rbxassetid://0", Range = "SubTrench",
		Blurb = "Submarines, surface drones and torpedoes. Depth, stealth, endurance." },
}
Config.FocusOrder = { "Drones", "Missiles", "Robots", "Armor", "Naval" }

---------------------------------------------------------------- Ranks
Config.Ranks = {
	{ Name = "Garage Tinkerer", RepNeeded = 0, Bays = 1, MaxTier = 1, Focuses = 1 },
	{ Name = "Workshop Founder", RepNeeded = 250, Bays = 2, MaxTier = 2, Focuses = 1 },
	{ Name = "Expo Exhibitor", RepNeeded = 900, Bays = 2, MaxTier = 2, Focuses = 1 },
	{ Name = "Defense Startup", RepNeeded = 2500, Bays = 3, MaxTier = 3, Focuses = 2 },
	{ Name = "Prime Contractor", RepNeeded = 6500, Bays = 4, MaxTier = 4, Focuses = 2 },
	{ Name = "National Program Lead", RepNeeded = 15000, Bays = 5, MaxTier = 5, Focuses = 3 },
	{ Name = "Global Command", RepNeeded = 35000, Bays = 6, MaxTier = 5, Focuses = 3 },
}

---------------------------------------------------------------- Stats
-- Every design is scored on these. 0-100 scale after normalising.
Config.Stats = { "Speed", "Range", "Stealth", "Durability", "Autonomy", "Payload" }

---------------------------------------------------------------- Parts catalog
-- Slots every design needs, in assembly order.
Config.Slots = { "Chassis", "Propulsion", "Power", "Sensor", "Brain", "Payload" }

-- Part stats are additive. Cost in credits, Build in seconds.
-- Focus = which focus can use it ("Any" = all).
Config.Parts = {
	-- Chassis
	{ Id = "frame_carbon", Slot = "Chassis", Tier = 1, Focus = "Drones", Name = "Carbon Quad Frame",
		Stats = { Speed = 12, Durability = 6, Stealth = 6, Range = 4 }, Cost = 300, Build = 20, Shape = "Frame" },
	{ Id = "frame_wing", Slot = "Chassis", Tier = 2, Focus = "Drones", Name = "Glide Wing Airframe",
		Stats = { Speed = 16, Range = 14, Stealth = 8 }, Cost = 900, Build = 35, Shape = "Wing" },
	{ Id = "body_missile", Slot = "Chassis", Tier = 1, Focus = "Missiles", Name = "Slim Airframe Tube",
		Stats = { Speed = 18, Durability = 4 }, Cost = 350, Build = 20, Shape = "Tube" },
	{ Id = "body_twostage", Slot = "Chassis", Tier = 3, Focus = "Missiles", Name = "Two-Stage Body",
		Stats = { Speed = 24, Range = 22 }, Cost = 2400, Build = 60, Shape = "Tube" },
	{ Id = "chassis_wheeled", Slot = "Chassis", Tier = 1, Focus = "Robots", Name = "Six-Wheel Rover Base",
		Stats = { Speed = 10, Durability = 12, Autonomy = 2 }, Cost = 300, Build = 20, Shape = "Rover" },
	{ Id = "chassis_legged", Slot = "Chassis", Tier = 2, Focus = "Robots", Name = "Quadruped Leg Kit",
		Stats = { Speed = 12, Durability = 10, Autonomy = 6 }, Cost = 1100, Build = 40, Shape = "Legged" },
	{ Id = "hull_light", Slot = "Chassis", Tier = 1, Focus = "Armor", Name = "Light Tracked Hull",
		Stats = { Speed = 8, Durability = 18 }, Cost = 400, Build = 25, Shape = "Hull" },
	{ Id = "hull_heavy", Slot = "Chassis", Tier = 3, Focus = "Armor", Name = "Composite Heavy Hull",
		Stats = { Speed = 4, Durability = 34 }, Cost = 2600, Build = 70, Shape = "Hull" },
	{ Id = "chassis_titan", Slot = "Chassis", Tier = 3, Focus = "Robots", Name = "Titan Walker Frame",
		Stats = { Speed = 8, Durability = 24, Autonomy = 6 }, Cost = 2500, Build = 60, Shape = "Legged" },
	{ Id = "hull_raider", Slot = "Chassis", Tier = 2, Focus = "Armor", Name = "Raider Hull",
		Stats = { Speed = 14, Durability = 20 }, Cost = 1200, Build = 40, Shape = "Hull" },
	{ Id = "hull_longsub", Slot = "Chassis", Tier = 3, Focus = "Naval", Name = "Long-Endurance Sub Hull",
		Stats = { Stealth = 18, Range = 16, Durability = 10 }, Cost = 2600, Build = 65, Shape = "Sub" },
	{ Id = "hull_sub", Slot = "Chassis", Tier = 1, Focus = "Naval", Name = "Mini Sub Hull",
		Stats = { Stealth = 14, Durability = 10, Range = 4 }, Cost = 400, Build = 25, Shape = "Sub" },
	{ Id = "hull_usv", Slot = "Chassis", Tier = 2, Focus = "Naval", Name = "Surface Drone Hull",
		Stats = { Speed = 16, Range = 10 }, Cost = 1000, Build = 40, Shape = "Boat" },

	-- Propulsion
	{ Id = "prop_rotor", Slot = "Propulsion", Tier = 1, Focus = "Drones", Name = "Quad Rotors",
		Stats = { Speed = 10, Stealth = -2 }, Cost = 200, Build = 10, Shape = "Rotor" },
	{ Id = "prop_ducted", Slot = "Propulsion", Tier = 2, Focus = "Drones", Name = "Quiet Ducted Fans",
		Stats = { Speed = 12, Stealth = 8 }, Cost = 800, Build = 25, Shape = "Rotor" },
	{ Id = "prop_solid", Slot = "Propulsion", Tier = 1, Focus = "Missiles", Name = "Solid Rocket Motor",
		Stats = { Speed = 20, Range = 8 }, Cost = 300, Build = 15, Shape = "Nozzle" },
	{ Id = "prop_turbojet", Slot = "Propulsion", Tier = 3, Focus = "Missiles", Name = "Micro Turbojet",
		Stats = { Speed = 18, Range = 26 }, Cost = 2200, Build = 45, Shape = "Nozzle" },
	{ Id = "prop_wheels", Slot = "Propulsion", Tier = 1, Focus = "Robots", Name = "Hub Motors",
		Stats = { Speed = 10 }, Cost = 200, Build = 10, Shape = "Wheels" },
	{ Id = "prop_tracks", Slot = "Propulsion", Tier = 1, Focus = "Armor", Name = "Rubber Tracks",
		Stats = { Speed = 8, Durability = 4 }, Cost = 250, Build = 12, Shape = "Tracks" },
	{ Id = "prop_turbine", Slot = "Propulsion", Tier = 3, Focus = "Armor", Name = "Gas Turbine Drive",
		Stats = { Speed = 22, Durability = 2 }, Cost = 2200, Build = 45, Shape = "Tracks" },
	{ Id = "prop_pumpjet", Slot = "Propulsion", Tier = 1, Focus = "Naval", Name = "Pump-Jet",
		Stats = { Speed = 8, Stealth = 10 }, Cost = 300, Build = 15, Shape = "Nozzle" },
	{ Id = "prop_hydro", Slot = "Propulsion", Tier = 3, Focus = "Naval", Name = "Hydrofoil Drive",
		Stats = { Speed = 22, Range = 8 }, Cost = 2300, Build = 50, Shape = "Nozzle" },

	-- Power (Any)
	{ Id = "pwr_lipo", Slot = "Power", Tier = 1, Focus = "Any", Name = "Li-Po Pack",
		Stats = { Range = 10 }, Cost = 150, Build = 8, Shape = "Battery" },
	{ Id = "pwr_solidstate", Slot = "Power", Tier = 2, Focus = "Any", Name = "Solid-State Cell",
		Stats = { Range = 18, Durability = 2 }, Cost = 700, Build = 20, Shape = "Battery" },
	{ Id = "pwr_hybrid", Slot = "Power", Tier = 3, Focus = "Any", Name = "Hybrid Generator",
		Stats = { Range = 26, Stealth = -4, Payload = 6 }, Cost = 1800, Build = 35, Shape = "Battery" },
	{ Id = "pwr_fusionlite", Slot = "Power", Tier = 5, Focus = "Any", Name = "Compact Fusion Core (fictional)",
		Stats = { Range = 50, Payload = 12 }, Cost = 12000, Build = 120, Shape = "Battery" },

	-- Sensor (Any)
	{ Id = "sns_cam", Slot = "Sensor", Tier = 1, Focus = "Any", Name = "Day Camera",
		Stats = { Autonomy = 6 }, Cost = 120, Build = 6, Shape = "Sensor" },
	{ Id = "sns_thermal", Slot = "Sensor", Tier = 2, Focus = "Any", Name = "Thermal Imager",
		Stats = { Autonomy = 10, Stealth = 2 }, Cost = 600, Build = 15, Shape = "Sensor" },
	{ Id = "sns_lidar", Slot = "Sensor", Tier = 3, Focus = "Any", Name = "Lidar Array",
		Stats = { Autonomy = 16 }, Cost = 1500, Build = 30, Shape = "Sensor" },
	{ Id = "sns_sonar", Slot = "Sensor", Tier = 2, Focus = "Naval", Name = "Passive Sonar",
		Stats = { Autonomy = 12, Stealth = 6 }, Cost = 700, Build = 18, Shape = "Sensor" },
	{ Id = "sns_fusion", Slot = "Sensor", Tier = 4, Focus = "Any", Name = "Sensor Fusion Pod",
		Stats = { Autonomy = 24, Range = 6 }, Cost = 4500, Build = 60, Shape = "Sensor" },

	-- Brain / autonomy chip (Any)
	{ Id = "brn_basic", Slot = "Brain", Tier = 1, Focus = "Any", Name = "Waypoint Chip",
		Stats = { Autonomy = 8 }, Cost = 150, Build = 8, Shape = "Chip" },
	{ Id = "brn_vision", Slot = "Brain", Tier = 2, Focus = "Any", Name = "Vision Nav Chip",
		Stats = { Autonomy = 16 }, Cost = 900, Build = 20, Shape = "Chip" },
	{ Id = "brn_swarm", Slot = "Brain", Tier = 3, Focus = "Any", Name = "Swarm Mind Chip",
		Stats = { Autonomy = 24, Payload = 4 }, Cost = 2500, Build = 40, Shape = "Chip" },
	{ Id = "brn_arcx", Slot = "Brain", Tier = 5, Focus = "Any", Name = "ARC-X Core",
		Stats = { Autonomy = 40, Speed = 6 }, Cost = 11000, Build = 110, Shape = "Chip" },

	-- Payload (Any; stylised game items, no real specs)
	{ Id = "pl_recon", Slot = "Payload", Tier = 1, Focus = "Any", Name = "Recon Pod",
		Stats = { Payload = 6, Stealth = 4 }, Cost = 150, Build = 8, Shape = "Pod" },
	{ Id = "pl_cargo", Slot = "Payload", Tier = 1, Focus = "Any", Name = "Cargo Clamp",
		Stats = { Payload = 10, Speed = -2 }, Cost = 150, Build = 8, Shape = "Pod" },
	{ Id = "pl_plating", Slot = "Payload", Tier = 1, Focus = "Any", Name = "Bolt-On Plating",
		Stats = { Durability = 6, Payload = 2, Speed = -1 }, Cost = 200, Build = 10, Shape = "Pod" },
	{ Id = "pl_composite", Slot = "Payload", Tier = 2, Focus = "Any", Name = "Composite Plating Kit",
		Stats = { Durability = 14, Payload = 2, Speed = -2 }, Cost = 900, Build = 22, Shape = "Pod" },
	{ Id = "pl_anechoic", Slot = "Payload", Tier = 2, Focus = "Naval", Name = "Anechoic Coating",
		Stats = { Stealth = 14, Durability = 4 }, Cost = 850, Build = 20, Shape = "Pod" },
	{ Id = "pl_jammer", Slot = "Payload", Tier = 2, Focus = "Any", Name = "Signal Jammer",
		Stats = { Payload = 12, Stealth = 6 }, Cost = 800, Build = 20, Shape = "Pod" },
	{ Id = "pl_strike", Slot = "Payload", Tier = 2, Focus = "Any", Name = "Strike Module",
		Stats = { Payload = 20, Stealth = -4 }, Cost = 900, Build = 20, Shape = "Pod" },
	{ Id = "pl_heavy", Slot = "Payload", Tier = 4, Focus = "Any", Name = "Heavy Strike Module",
		Stats = { Payload = 34, Speed = -4 }, Cost = 4200, Build = 60, Shape = "Pod" },
}

Config.PartsById = {}
for _, p in ipairs(Config.Parts) do
	Config.PartsById[p.Id] = p
end

---------------------------------------------------------------- Rarity from final score
Config.Rarities = {
	{ Name = "Common", Min = 0, Color = Color3.fromRGB(200, 200, 200) },
	{ Name = "Uncommon", Min = 35, Color = Color3.fromRGB(90, 220, 120) },
	{ Name = "Rare", Min = 50, Color = Color3.fromRGB(80, 160, 255) },
	{ Name = "Epic", Min = 65, Color = Color3.fromRGB(190, 90, 255) },
	{ Name = "Legendary", Min = 80, Color = Color3.fromRGB(255, 190, 40) },
}

---------------------------------------------------------------- Expo investors (fictional)
Config.Investors = {
	{ Name = "Halvorn Dynamics", Likes = { "Durability", "Payload" } },
	{ Name = "Skyline Vector", Likes = { "Speed", "Range" } },
	{ Name = "Orca Deepworks", Likes = { "Stealth", "Range" }, Focus = "Naval" },
	{ Name = "Ferrum Robotics", Likes = { "Autonomy", "Durability" } },
	{ Name = "Stratos Launch Co.", Likes = { "Speed", "Payload" }, Focus = "Missiles" },
}

---------------------------------------------------------------- Monetization
-- Replace 0 with your real IDs from the Creator Dashboard (Monetization tab).
Config.GamePasses = {
	StarterLab = { Id = 0, Price = 99 },
	PrivateRange = { Id = 0, Price = 199 },
	SecondBay = { Id = 0, Price = 249 },
	FastFab = { Id = 0, Price = 349 },
	ArcPro = { Id = 0, Price = 449 },
}
Config.Products = {
	CreditsS = { Id = 0, Price = 49, Credits = 2500 },
	CreditsM = { Id = 0, Price = 149, Credits = 9000 },
	CreditsL = { Id = 0, Price = 399, Credits = 27000 },
	CreditsXL = { Id = 0, Price = 999, Credits = 75000 },
	ExpoSpotlight = { Id = 0, Price = 25 },
	FinishBuild = { Id = 0, Price = 15 },
}

return Config
