-- dps_jail settings. All of it lives on the server. A player's game is never sent these places
-- and is never asked about them.

Config = {
    -- The longest sentence one call can give, in minutes. A longer one is cut to this.
    maxMinutes = 240,

    -- Cash a prisoner is given on the way in, for the canteen.
    pocketMoney = 80,

    -- Take everything a prisoner is carrying on the way in, and give it back on release.
    takeItems = true,

    -- Where a prisoner is put: one of these, picked in turn. Outdoors in the yard, so no
    -- interior has to be loaded. A plain list, so it can be moved or added to later when
    -- prisons are placed in game.
    cells = {
        vec4(1765.67, 2565.91, 44.56, 1.5),
        vec4(1693.33, 2569.51, 44.55, 180.0),
    },

    -- Where a released prisoner is put: outside the front gate.
    release = vec4(1848.13, 2586.05, 44.67, 269.5),

    -- The middle of the prison, and how far from it a prisoner may be, in metres. A prisoner
    -- found further out is put back. The server measures this itself.
    centre = vec3(1693.33, 2569.51, 44.55),
    radius = 230.0,

    -- How often the server checks where prisoners are, in seconds.
    fenceEvery = 5,
}
