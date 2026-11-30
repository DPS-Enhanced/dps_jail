-- dps_jail, client side.
--
-- Almost nothing happens here on purpose. The server keeps the sentence, moves the prisoner and
-- measures the fence. This file only fades the screen while the server moves you, so the jump
-- is not seen.

RegisterNetEvent('dps_jail:client:fade', function()
    if GetInvokingResource() then return end

    DoScreenFadeOut(500)
    Wait(1800)
    DoScreenFadeIn(700)
end)
