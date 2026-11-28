Config = {}

Config.Framework = 'auto'

Config.GroupMap = {
    mod = 'mod', moderator = 'mod',
    admin = 'admin',
    superadmin = 'owner', god = 'owner', owner = 'owner',
}

Config.Locale = 'en'
Config.Debug = false

Config.Commands = {
    duty = 'aduty',
    menu = 'admin',
    noclip = 'noclip',
    eye = 'eye',
}

Config.Keys = {
    Mapper = 'keyboard',
    Binds = {
        duty      = '',
        menu      = '',
        noclip    = '',
        eye       = '',
        invisible = '',
        godmode   = '',
        names     = '',
        hidetag   = '',
        blips     = '',
        superjump = '',
        fastrun   = '',
        stamina   = '',
    },
}

Config.Admins = {
    ['ip:127.0.0.1'] = 'owner',

}
Config.UseAce = true
Config.AcePrefix = 'bs_adminduty.rank.'

Config.Ranks = {
    mod   = { level = 1, label = 'Moderator', color = '#34d399' },
    admin = { level = 2, label = 'Admin',     color = '#60a5fa' },
    owner = { level = 3, label = 'Owner',     color = '#fde047' },
}

Config.Hierarchy = true

Config.AutoDutyOffOnGroupChange = true

Config.TagName = 'player'

Config.Nametag = {
    Enabled = true,
    Distance = 28.0,
    Offset = 1.12,
    LineSpacing = 0.14,
    ScaleDistance = 8.0,
    ShowSelf = true,
    Font = 4,
    Scale = 0.5,
    MinScale = 0.55,
    Outline = true,
    WallCheck = false,

    Lines = function(info)
        return {
            { text = info.label:upper(), color = info.color, scale = 1.0 },
            { text = info.name, color = { 255, 255, 255 }, scale = 0.9 },
        }
    end,

    Logo = {
        Enabled = true,
        File = 'html/img/logo.png',
        Size = 0.24,
        Gap = 0.03,
        Height = 0.0,
        Alpha = 255,
        Spin = { Enabled = false, Speed = 120.0, Mode = 'flip' },
        Bounce = { Enabled = false, Height = 0.06, Speed = 1.5 },
    },

    Render = nil,
}

Config.PermCategories = { 'general', 'self', 'player', 'vehicle', 'npc', 'world', 'economy', 'system' }

Config.Permissions = {

    { id = 'duty',               cat = 'general', min = 'mod' },
    { id = 'menu',               cat = 'general', min = 'mod' },
    { id = 'eye.admin',          cat = 'general', min = 'mod' },

    { id = 'self.noclip',        cat = 'self',    min = 'mod' },
    { id = 'self.invisible',     cat = 'self',    min = 'mod' },
    { id = 'self.blips',         cat = 'self',    min = 'mod' },
    { id = 'self.names',         cat = 'self',    min = 'mod' },
    { id = 'self.hidetag',       cat = 'self',    min = 'mod' },
    { id = 'self.teleport',      cat = 'self',    min = 'mod' },
    { id = 'self.godmode',       cat = 'self',    min = 'admin' },
    { id = 'self.superjump',     cat = 'self',    min = 'admin' },
    { id = 'self.fastrun',       cat = 'self',    min = 'admin' },
    { id = 'self.stamina',       cat = 'self',    min = 'admin' },

    { id = 'player.spectate',    cat = 'player',  min = 'mod' },
    { id = 'player.goto',        cat = 'player',  min = 'mod' },
    { id = 'player.message',     cat = 'player',  min = 'mod' },
    { id = 'player.heal',        cat = 'player',  min = 'mod' },
    { id = 'player.armor',       cat = 'player',  min = 'mod' },
    { id = 'player.bring',       cat = 'player',  min = 'mod' },
    { id = 'player.return',      cat = 'player',  min = 'mod' },
    { id = 'player.freeze',      cat = 'player',  min = 'mod' },
    { id = 'player.quicktp',     cat = 'player',  min = 'mod' },
    { id = 'player.jail',        cat = 'player',  min = 'mod' },
    { id = 'player.inventory',   cat = 'player',  min = 'mod' },
    { id = 'player.history',     cat = 'player',  min = 'mod' },
    { id = 'player.identifiers', cat = 'player',  min = 'mod' },
    { id = 'player.bucket',      cat = 'player',  min = 'mod' },
    { id = 'player.kill',        cat = 'player',  min = 'admin' },
    { id = 'player.kick',        cat = 'player',  min = 'admin' },
    { id = 'player.ban',         cat = 'player',  min = 'admin' },
    { id = 'player.giveitem',    cat = 'player',  min = 'admin' },
    { id = 'player.setgroup',    cat = 'player',  min = 'owner' },

    { id = 'vehicle.spawn',      cat = 'vehicle', min = 'admin' },
    { id = 'vehicle.repair',     cat = 'vehicle', min = 'admin' },
    { id = 'vehicle.fuel',       cat = 'vehicle', min = 'admin' },
    { id = 'npc.heal',           cat = 'npc',     min = 'mod' },
    { id = 'npc.freeze',         cat = 'npc',     min = 'mod' },
    { id = 'npc.goto',           cat = 'npc',     min = 'mod' },
    { id = 'npc.bring',          cat = 'npc',     min = 'mod' },
    { id = 'npc.kill',           cat = 'npc',     min = 'admin' },
    { id = 'npc.delete',         cat = 'npc',     min = 'admin' },
    { id = 'vehicle.delete',     cat = 'vehicle', min = 'admin' },
    { id = 'vehicle.search',     cat = 'vehicle', min = 'admin' },
    { id = 'vehicle.getin',      cat = 'vehicle', min = 'mod' },
    { id = 'vehicle.tuning',     cat = 'vehicle', min = 'owner' },

    { id = 'world.clearveh',     cat = 'world',   min = 'admin' },
    { id = 'world.announce',     cat = 'world',   min = 'admin' },
    { id = 'world.reviveall',    cat = 'world',   min = 'admin' },

    { id = 'eco.money',          cat = 'economy', min = 'admin' },
    { id = 'player.setjob',      cat = 'economy', min = 'admin' },

    { id = 'dutytime.all',       cat = 'system',  min = 'owner' },
    { id = 'logs.view',          cat = 'system',  min = 'mod' },
    { id = 'perms.manage',       cat = 'system',  min = 'owner' },
}

Config.Features = {
    noclip    = { icon = 'plane' },
    invisible = { icon = 'ghost' },
    godmode   = { icon = 'shield' },
    names     = { icon = 'tag' },
    hidetag   = { icon = 'tag' },
    blips     = { icon = 'radar' },
    superjump = { icon = 'jump' },
    fastrun   = { icon = 'bolt' },
    stamina   = { icon = 'heart' },
}

Config.AutoFeatures = { 'godmode' }

Config.Noclip = {
    Speed = 1.0,
    MinSpeed = 0.1,
    MaxSpeed = 12.0,
    Step = 0.25,
    FastMultiplier = 4.0,
    SlowMultiplier = 0.25,
    AutoInvisible = true,
}

Config.Names = {
    Distance = 120.0,
    ShowHealth = false,
    RosterInterval = 3000,
}

Config.Blips = { Interval = 1500, Sprite = 1, Scale = 0.75 }
Config.FastRunMultiplier = 1.49

Config.MaxMoney = 5000000
Config.MaxItemCount = 1000
Config.MaxClearRadius = 150.0
Config.MaxAnnounceLength = 200
Config.ActionCooldown = 250

Config.Ban = {
    BuiltIn = false,
    Durations = {
        { label = '1 hour',  value = '1h' }, { label = '1 day',  value = '1d' }, { label = '7 days', value = '7d' },
        { label = '30 days', value = '30d' }, { label = 'Permanent',    value = 'perm' },
    },
}

Config.TargetEye = {
    Enabled = true,
    PlayersEnabled = false,
    MaxDistance = 24.0,
    AimRadius = 0.5,
    ScanInterval = 150,
    ServerInterval = 1000,
    LostGrace = 350,
    WallCheck = true,
    Crosshair = true,
    VehicleEnabled = true,
    VehicleDistance = 22.0,
    NpcEnabled = true,
    NpcDistance = 22.0,
    QuickKey = 'G',

    PlayerFields = { 'id', 'rank', 'health' },
    AdminFields  = { 'id', 'name', 'health', 'armor', 'group', 'job' },
}

Config.Discord = {
    Enabled = true,
    CacheSeconds = 3600,
}

Config.QuickTP = {
    AllowCoords = true,
    Categories = {
        { id = 'city',     label = 'City',     icon = 'nav' },
        { id = 'services', label = 'Services', icon = 'shield' },
        { id = 'outskirts', label = 'Outskirts', icon = 'globe' },
    },
    Places = {
        { id = 'plaza',      cat = 'city',      label = 'Main Plaza',     coords = { x = 217.7286,  y = -810.3483,  z = 30.6897, h = 65.7130 } },
        { id = 'pier',       cat = 'city',      label = 'Del Perro Pier', coords = { x = -1850.0,   y = -1240.0,    z = 13.0,    h = 0.0 } },
        { id = 'hospital',   cat = 'services',  label = 'Hospital',       coords = { x = 290.8209,  y = -562.6523,  z = 43.2590, h = 159.4576 } },
        { id = 'dealership', cat = 'services',  label = 'Car Dealer',     coords = { x = -66.1517,  y = -1094.0104, z = 26.5004, h = 253.7802 } },
        { id = 'driving',    cat = 'services',  label = 'Driving School', coords = { x = 233.7063,  y = -1388.0300, z = 30.5525, h = 182.4138 } },
        { id = 'jobcenter',  cat = 'services',  label = 'Job Center',     coords = { x = -218.7127, y = -907.1110,  z = 31.2194, h = 110.2220 } },
        { id = 'airport',    cat = 'outskirts', label = 'Airport',        coords = { x = -1037.0,   y = -2737.0,    z = 20.17,   h = 330.0 } },
        { id = 'sandy',      cat = 'outskirts', label = 'Sandy Shores',   coords = { x = 1961.0,    y = 3740.0,     z = 32.34,   h = 300.0 } },
        { id = 'paleto',     cat = 'outskirts', label = 'Paleto Bay',     coords = { x = -273.7482, y = 6067.0449,  z = 31.4646,  h = 56.1626 } },
        { id = 'chiliad',    cat = 'outskirts', label = 'Mount Chiliad',  coords = { x = 501.8923,  y = 5604.3140,  z = 797.9031, h = 135.5708 } },
    },
}

Config.Logs = {
    Console = false,
    Store = true,
    Discord = true,
    Username = 'BS Admin Duty',
    MaxEntries = 2500,
    KeepInMemory = 150,
    RetentionDays = 0,
}

Config.Sessions = {
    MaxPerAdmin = 400,
}

Config.LogCategories = {
    duty       = { order = 1,  color = 0x34d399 },
    feature    = { order = 2,  color = 0x38bdf8 },
    teleport   = { order = 3,  color = 0x22d3ee },
    monitor    = { order = 4,  color = 0xa78bfa },
    player     = { order = 5,  color = 0xfbbf24 },
    moderation = { order = 6,  color = 0xfb7185 },
    economy    = { order = 7,  color = 0xfde047 },
    vehicle    = { order = 8,  color = 0xc084fc },
    world      = { order = 9,  color = 0x2dd4bf },
    perms      = { order = 10, color = 0xf472b6 },
    security   = { order = 11, color = 0xef4444 },
    system     = { order = 12, color = 0x9ca3af },
}
