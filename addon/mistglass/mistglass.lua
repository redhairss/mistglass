-- Mistglass: a textured blue glass interface for FFXI on VanaCore. GPL-3.0, see README.md.
addon.name    = 'mistglass'
addon.author  = 'Mistglass contributors'
addon.version = '0.13.0'
addon.desc    = 'A textured blue glass interface: party, target, status icons, minimap, chat, menus, cast and XP bars.'

if rawget(_G, 'vana') == nil then
    print('Mistglass needs VanaCore.')
    return
end
-- (kept in its own file: this one stays an Ashita-type addon, which is what gives it picture drawing)
require('common')
require('mist.main')
