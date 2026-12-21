-- Dev builds only (the .toc loads this file inside a do-not-package block; .pkgmeta ignores it and
-- tools/check-zip.js fails a zip that has it): /trim demo shots hides the DEMO markers for listing screenshots.
local _, ns = ...

function ns.DemoShots()
    if not ns.demo then ns.Print("start the tour first (/trim demo), then /trim demo shots."); return end
    ns.demoShots = not ns.demoShots
    ns.DemoMarkers()
    ns.Print("screenshot mode " .. (ns.demoShots and "on: DEMO markers hidden (chat keeps them)"
        or "off: DEMO markers shown") .. ".")
end
