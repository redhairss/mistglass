-- Lists the places in Wayfarer's own walkthroughs, for make_marks.py. usage: luajit walkthrough_places.lua <wayfarer/cdata/fuller.lua> <.../walkthroughs.lua> > places.tsv
local function look(t)
    for k, v in pairs(t) do
        if type(v) == 'table' and type(v.steps) == 'table' and type(k) == 'string' then
            for _, s in ipairs(v.steps) do if type(s) == 'table' and s.at then local a = s.at; print(table.concat({ k, v.name or '', a[1], a[2], a[3], a[4] or 0, a[5] or '???' }, '\t')) end end
        elseif type(v) == 'table' then look(v) end
    end
end
for i = 1, #arg do look(dofile(arg[i])) end
