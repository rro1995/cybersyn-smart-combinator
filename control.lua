local ENTITY_NAME = "cybersyn-smart-combinator"
local CYBERSYN_ENTITY = "cybersyn-combinator"
local GUI_NAME = "cs_smart_combinator_gui"

local DETECT_RADIUS = 1.5         -- Quadrado 3x3 com o combinador no centro (1.5 para cada lado)
local STOP_ATTACH_RADIUS = 2.5    -- Raio a partir do Cybernetic Combinator para achar a Train Stop encostada nele
local CURSOR_SCAN_RADIUS = 40
local RR_TICK_INTERVAL = 10       -- Round-robin leve: 1 combinador a cada 10 ticks (evita picos em lote)
local GUI_REFRESH_INTERVAL = 30   -- Atualiza apenas GUIs abertas a cada 0.5s
local TOPOLOGY_CACHE_TICKS = 600  -- Re-escaneia fios, baus e vagoes a cada 10s (ou imediato em eventos/GUI)
local CHEST_SAFE_FILL_RATIO = 0.90
local MAX_AUTO_TRAINS_BUFFER = 4
local DEFAULT_FALLBACK_TRAINS = 2
local FLUID_WAGON_CAPACITY = 50000 -- Factorio 2.0 / 2.1

local STATUS_COLORS = {
  ok    = {r = 0.22, g = 0.90, b = 0.35, a = 1.0}, -- Verde: pronto/operando
  busy  = {r = 0.25, g = 0.65, b = 1.00, a = 1.0}, -- Azul: trem na estacao
  warn  = {r = 1.00, g = 0.80, b = 0.15, a = 1.0}, -- Amarelo: aguardando item ou Cybersyn
  error = {r = 1.00, g = 0.22, b = 0.22, a = 1.0}, -- Vermelho: sem parada proxima
  dirty = {r = 0.95, g = 0.10, b = 0.95, a = 1.0}, -- Magenta: trem sujo!
  off   = {r = 0.46, g = 0.46, b = 0.50, a = 1.0}  -- Cinza: desligado
}

local STATUS_HEX = {
  ok    = "60,235,100",
  busy  = "90,185,255",
  warn  = "255,210,75",
  error = "255,95,95",
  dirty = "255,65,245",
  off   = "165,165,172"
}

local EMPTY_TRAIN_COLOR  = {r = 0.72, g = 0.74, b = 0.78, a = 0.85}
local REFUEL_TRAIN_COLOR = {r = 0.95, g = 0.65, b = 0.18, a = 0.85}

local ITEM_COLORS = {
  ["iron-ore"]            = {r = 0.36, g = 0.56, b = 0.74, a = 0.85},
  ["copper-ore"]          = {r = 0.92, g = 0.44, b = 0.15, a = 0.85},
  ["coal"]                = {r = 0.16, g = 0.16, b = 0.18, a = 0.90},
  ["stone"]               = {r = 0.72, g = 0.66, b = 0.50, a = 0.85},
  ["uranium-ore"]         = {r = 0.42, g = 0.92, b = 0.18, a = 0.85},
  ["wood"]                = {r = 0.55, g = 0.34, b = 0.16, a = 0.85},
  ["calcite"]             = {r = 0.90, g = 0.90, b = 0.86, a = 0.85},
  ["tungsten-ore"]        = {r = 0.45, g = 0.38, b = 0.58, a = 0.85},
  ["tungsten-carbide"]    = {r = 0.36, g = 0.34, b = 0.42, a = 0.85},
  ["tungsten-plate"]      = {r = 0.50, g = 0.44, b = 0.62, a = 0.85},
  ["holmium-ore"]         = {r = 0.84, g = 0.36, b = 0.64, a = 0.85},
  ["holmium-plate"]       = {r = 0.92, g = 0.48, b = 0.72, a = 0.85},
  ["scrap"]               = {r = 0.54, g = 0.42, b = 0.32, a = 0.85},
  ["carbon"]              = {r = 0.22, g = 0.22, b = 0.26, a = 0.90},
  ["ice"]                 = {r = 0.62, g = 0.88, b = 0.98, a = 0.85},
  ["jellynut"]            = {r = 0.55, g = 0.85, b = 0.25, a = 0.85},
  ["yumako"]              = {r = 0.92, g = 0.42, b = 0.26, a = 0.85},
  ["spoilage"]            = {r = 0.44, g = 0.48, b = 0.24, a = 0.85},
  ["bioflux"]             = {r = 0.82, g = 0.36, b = 0.56, a = 0.85},
  ["lithium"]             = {r = 0.76, g = 0.92, b = 0.82, a = 0.85},
  ["lithium-plate"]       = {r = 0.68, g = 0.88, b = 0.84, a = 0.85},
  ["iron-plate"]          = {r = 0.66, g = 0.74, b = 0.82, a = 0.85},
  ["copper-plate"]        = {r = 0.94, g = 0.50, b = 0.28, a = 0.85},
  ["steel-plate"]         = {r = 0.48, g = 0.52, b = 0.58, a = 0.85},
  ["stone-brick"]         = {r = 0.62, g = 0.58, b = 0.50, a = 0.85},
  ["concrete"]            = {r = 0.56, g = 0.58, b = 0.60, a = 0.85},
  ["iron-gear-wheel"]     = {r = 0.56, g = 0.62, b = 0.68, a = 0.85},
  ["iron-stick"]          = {r = 0.60, g = 0.66, b = 0.72, a = 0.85},
  ["copper-cable"]        = {r = 0.90, g = 0.45, b = 0.20, a = 0.85},
  ["electronic-circuit"]  = {r = 0.22, g = 0.82, b = 0.28, a = 0.85},
  ["advanced-circuit"]    = {r = 0.90, g = 0.20, b = 0.20, a = 0.85},
  ["processing-unit"]     = {r = 0.18, g = 0.42, b = 0.95, a = 0.85},
  ["plastic-bar"]         = {r = 0.92, g = 0.94, b = 0.96, a = 0.85},
  ["sulfur"]              = {r = 0.95, g = 0.88, b = 0.16, a = 0.85},
  ["battery"]             = {r = 0.20, g = 0.76, b = 0.80, a = 0.85},
  ["explosives"]          = {r = 0.78, g = 0.24, b = 0.18, a = 0.85},
  ["engine-unit"]         = {r = 0.68, g = 0.52, b = 0.34, a = 0.85},
  ["electric-engine-unit"]= {r = 0.82, g = 0.24, b = 0.24, a = 0.85},
  ["flying-robot-frame"]  = {r = 0.74, g = 0.76, b = 0.80, a = 0.85},
  ["low-density-structure"]= {r = 0.88, g = 0.68, b = 0.38, a = 0.85},
  ["solid-fuel"]          = {r = 0.32, g = 0.32, b = 0.36, a = 0.85},
  ["rocket-fuel"]         = {r = 0.92, g = 0.62, b = 0.18, a = 0.85},
  ["nuclear-fuel"]        = {r = 0.36, g = 0.96, b = 0.24, a = 0.85},
  ["uranium-235"]         = {r = 0.32, g = 0.98, b = 0.22, a = 0.85},
  ["uranium-238"]         = {r = 0.24, g = 0.50, b = 0.22, a = 0.85},
  ["uranium-fuel-cell"]   = {r = 0.38, g = 0.90, b = 0.30, a = 0.85},
  ["automation-science-pack"]      = {r = 0.90, g = 0.22, b = 0.22, a = 0.85},
  ["logistic-science-pack"]        = {r = 0.24, g = 0.84, b = 0.28, a = 0.85},
  ["military-science-pack"]        = {r = 0.34, g = 0.36, b = 0.42, a = 0.85},
  ["chemical-science-pack"]        = {r = 0.22, g = 0.68, b = 0.95, a = 0.85},
  ["production-science-pack"]      = {r = 0.68, g = 0.28, b = 0.92, a = 0.85},
  ["utility-science-pack"]         = {r = 0.95, g = 0.82, b = 0.22, a = 0.85},
  ["space-science-pack"]           = {r = 0.92, g = 0.94, b = 0.98, a = 0.85},
  ["metallurgic-science-pack"]     = {r = 0.95, g = 0.45, b = 0.18, a = 0.85},
  ["electromagnetic-science-pack"] = {r = 0.88, g = 0.28, b = 0.78, a = 0.85},
  ["agricultural-science-pack"]    = {r = 0.62, g = 0.86, b = 0.22, a = 0.85},
  ["cryogenic-science-pack"]       = {r = 0.26, g = 0.56, b = 0.96, a = 0.85},
  ["promethium-science-pack"]      = {r = 0.48, g = 0.22, b = 0.78, a = 0.85}
}

-- Caches efemeros em RAM (reconstruidos automaticamente sem pesar no save)
local runtime_settings = {}
local cybersyn_sig_cache = {}
local scan_cache = {}       -- [unit] = {tick, stop, cs_comb, chests, tanks, wire_color, chest_slots, tank_cap}
local wagon_cache = {}      -- [unit] = {tick, wagons, src, is_fluid}

--------------------------------------------------------------------------------
-- STORAGE & UTILITARIOS
--------------------------------------------------------------------------------

local function init_storage()
  storage.combinators = storage.combinators or {}
  storage.entities = storage.entities or {}
  storage.open_entity = storage.open_entity or {}
  storage.leds = storage.leds or {}
  storage.led_state = storage.led_state or {}
  storage.yellow_boxes = storage.yellow_boxes or {}
  storage.cursor_boxes = storage.cursor_boxes or {}
  storage.stop_to_combinator = storage.stop_to_combinator or {}
  storage.train_last_requester = storage.train_last_requester or {}
  storage.editing_limit = storage.editing_limit or {}
end

local function get_setting_bool(name, default_val)
  local cached = runtime_settings[name]
  if cached ~= nil then return cached end
  local ok, val = pcall(function() return settings.global[name].value end)
  if ok and type(val) == "boolean" then
    runtime_settings[name] = val
    return val
  end
  return default_val
end

local function clear_runtime_caches(unit)
  if unit then
    scan_cache[unit] = nil
    wagon_cache[unit] = nil
  else
    scan_cache = {}
    wagon_cache = {}
    cybersyn_sig_cache = {}
    runtime_settings = {}
  end
end

local function get_default_config()
  return {
    enabled = true,
    mode = "requester",
    elem = nil,
    elem_manual = false,
    stack_thresholds = true,
    max_trains = 1,
    auto_rename = true,
    _dirty_alert = nil,
    _wire_color = "green",
    _last_sig_hash = nil,
    _last_named_key = nil
  }
end

local function deep_copy(orig)
  if type(orig) ~= "table" then return orig end
  local copy = {}
  for k, v in pairs(orig) do copy[k] = deep_copy(v) end
  return copy
end

local function sanitize_config(raw)
  local cfg = get_default_config()
  if type(raw) ~= "table" then return cfg end
  for k, _ in pairs(cfg) do
    if raw[k] ~= nil then cfg[k] = deep_copy(raw[k]) end
  end
  if raw.elem and type(raw.elem) == "table" and raw.elem.name then
    cfg.elem = {
      type = raw.elem.type or "item",
      name = raw.elem.name,
      quality = raw.elem.quality or "normal"
    }
  end
  cfg.max_trains = math.max(1, math.min(20, math.floor(tonumber(cfg.max_trains) or 1)))
  if cfg._wire_color ~= "red" and cfg._wire_color ~= "green" then
    cfg._wire_color = "green"
  end
  return cfg
end

local function format_number(n)
  local sign = n < 0 and "-" or ""
  local s = tostring(math.floor(math.abs(n)))
  local formatted = s:reverse():gsub("(%d%d%d)", "%1."):reverse():gsub("^%.", "")
  return sign .. formatted
end

local function signal_exists(sig_type, sig_name)
  if not sig_name then return false end
  if sig_type == "fluid" then return prototypes.fluid[sig_name] ~= nil end
  if sig_type == "virtual" then return prototypes.virtual_signal[sig_name] ~= nil end
  return prototypes.item[sig_name] ~= nil
end

local function item_tag(name)
  if signal_exists("item", name) then return "[item=" .. name .. "]" end
  return ""
end

local function get_arrow_signal_name(mode)
  if mode == "provider" then
    return signal_exists("virtual", "up-arrow") and "up-arrow" or "signal-P"
  elseif mode == "requester" then
    return signal_exists("virtual", "down-arrow") and "down-arrow" or "signal-R"
  elseif mode == "refueler" then
    return signal_exists("virtual", "signal-F") and "signal-F" or "signal-dot"
  else
    return signal_exists("virtual", "signal-D") and "signal-D" or "signal-dot"
  end
end

local function format_mode_badge(mode)
  if mode == "provider" then
    return "[virtual-signal=" .. get_arrow_signal_name("provider") .. "] Provider"
  elseif mode == "requester" then
    return "[virtual-signal=" .. get_arrow_signal_name("requester") .. "] Requester"
  elseif mode == "depot" then
    return "[virtual-signal=" .. get_arrow_signal_name("depot") .. "] Depot"
  elseif mode == "refueler" then
    return item_tag("solid-fuel") .. " Refueler"
  end
  return "—"
end

local function format_dirty_alert(alert)
  if not alert then return "" end
  local sname = alert.stop_name or ""
  local cargo = alert.cargo or ""
  if alert.kind == "left_req" then
    return string.format("Trem saiu sujo de %s com sobra: %s", sname, cargo)
  elseif alert.kind == "depot_locked" then
    return string.format("Trem chegou sujo em %s com %s (travado em manual)", sname, cargo)
  elseif alert.kind == "depot_dirty" then
    return string.format("Trem chegou sujo em %s com %s", sname, cargo)
  end
  return "Alerta de trem sujo!"
end

local function notify_dirty_train(force, target_entity, alert)
  if not (force and force.valid and alert) then return end
  local msg = format_dirty_alert(alert)
  local pos = (target_entity and target_entity.valid) and target_entity.position or nil
  local surf = (target_entity and target_entity.valid) and target_entity.surface or nil
  local gps_tag = (pos and surf) and string.format(" [gps=%.0f,%.0f,%s]", pos.x, pos.y, surf.name) or ""
  local chat_line = string.format("[color=255,65,245][Cybersyn Smart] %s%s[/color]", msg, gps_tag)

  for _, p in pairs(force.connected_players) do
    if p and p.valid then
      p.print(chat_line)
      if target_entity and target_entity.valid then
        pcall(function()
          p.add_custom_alert(
            target_entity,
            {type = "item", name = "locomotive"},
            "[Cybersyn Smart] " .. msg,
            true
          )
        end)
      end
    end
  end
end

local function number_to_signal_tags(num)
  local s = tostring(math.floor(num))
  local out = {}
  for i = 1, #s do
    local d = s:sub(i, i)
    out[i] = "[virtual-signal=signal-" .. d .. "]"
  end
  return table.concat(out)
end

local function resolve_cybersyn_signal(kind)
  local cached = cybersyn_sig_cache[kind]
  if cached ~= nil then
    return cached ~= false and cached or nil
  end
  local candidates = (kind == "fluid_threshold")
    and {"cybersyn-fluid-request-threshold", "cybersyn-request-threshold"}
    or {"cybersyn-request-threshold", "request-threshold"}
  for _, name in ipairs(candidates) do
    if prototypes.virtual_signal[name] then
      cybersyn_sig_cache[kind] = name
      return name
    end
  end
  for name, _ in pairs(prototypes.virtual_signal) do
    if name:find("cybersyn", 1, true) then
      if kind == "fluid_threshold" and name:find("fluid", 1, true) and name:find("threshold", 1, true) then
        cybersyn_sig_cache[kind] = name
        return name
      elseif kind == "request_threshold" and name:find("threshold", 1, true) and not name:find("fluid", 1, true) then
        cybersyn_sig_cache[kind] = name
        return name
      end
    end
  end
  cybersyn_sig_cache[kind] = false
  return nil
end

local function is_chest_type(ttype)
  return ttype == "container" or ttype == "logistic-container" or ttype == "infinity-container" or ttype == "linked-container"
end

--------------------------------------------------------------------------------
-- LEITURA AUTOMATICA DO CYBERSYN (MODO, STACK THRESHOLDS E VAGOES)
--------------------------------------------------------------------------------

local function cybersyn_read_global(...)
  if not (remote.interfaces and remote.interfaces["cybersyn"] and remote.interfaces["cybersyn"]["read_global"]) then
    return nil
  end
  local ok, res = pcall(remote.call, "cybersyn", "read_global", ...)
  if ok then return res end
  return nil
end

local function detect_cybersyn_mode(stop, cs_comb)
  local out = {
    mode = nil,
    is_stack = nil,
    station_data = nil,
    source = "none"
  }

  local ids = {}
  if stop and stop.valid and stop.unit_number then ids[#ids + 1] = stop.unit_number end
  if cs_comb and cs_comb.valid and cs_comb.unit_number then ids[#ids + 1] = cs_comb.unit_number end

  for i = 1, #ids do
    local id = ids[i]
    local depot = cybersyn_read_global("depots", id)
    if depot then
      out.mode = "depot"
      out.source = "cybersyn"
      return out
    end

    local refueler = cybersyn_read_global("refuelers", id)
    if refueler then
      out.mode = "refueler"
      out.source = "cybersyn"
      return out
    end

    local st = cybersyn_read_global("stations", id)
    if st then
      out.station_data = st
      if st.is_stack ~= nil then
        out.is_stack = (st.is_stack == true)
      end
      if st.is_p == true and st.is_r ~= true then
        out.mode = "provider"
        out.source = "cybersyn"
      elseif st.is_r == true and st.is_p ~= true then
        out.mode = "requester"
        out.source = "cybersyn"
      else
        out.mode = "requester"
        out.source = "hybrid"
      end
      return out
    end
  end

  if cs_comb and cs_comb.valid then
    local ok, cb = pcall(function() return cs_comb.get_control_behavior() end)
    if ok and cb and cb.parameters then
      local op = cb.parameters.operation
      local flags = tonumber(cb.parameters.second_constant) or 0
      if op == "%" then
        out.mode = "depot"
        out.source = "comb_op"
      elseif op == "^" then
        out.mode = "refueler"
        out.source = "comb_op"
      elseif op == "*" or op == "/" or op == "+" then
        if bit32 and bit32.band(flags, 2) ~= 0 then
          out.is_stack = true
        end
        out.mode = "requester"
        out.source = "comb_station"
      end
    end
  end

  return out
end

local function get_stop_rail_vectors(stop)
  local d = stop.direction
  if d == defines.direction.north then
    return {x = -2, y = 0}, {x = 0, y = 1}, {x = 1, y = 0}
  elseif d == defines.direction.south then
    return {x = 2, y = 0}, {x = 0, y = -1}, {x = 1, y = 0}
  elseif d == defines.direction.east then
    return {x = 0, y = -2}, {x = -1, y = 0}, {x = 0, y = 1}
  elseif d == defines.direction.west then
    return {x = 0, y = 2}, {x = 1, y = 0}, {x = 0, y = 1}
  end
  return nil, nil, nil
end

-- OTIMIZADO: 1 unica busca espacial cobrindo os 12 vagoes (antes eram 36) + cache de 10s
local function detect_station_wagons(unit, stop, cs_info, is_fluid, force_scan)
  local now = game.tick
  local cached = wagon_cache[unit]
  if not force_scan and cached and cached.is_fluid == is_fluid and (now - cached.tick) < TOPOLOGY_CACHE_TICKS then
    return cached.wagons, cached.src
  end

  local wagons, src = 4, "padrão"
  local found = false

  local st = cs_info and cs_info.station_data
  if st and st.accepted_layouts then
    local layouts = cybersyn_read_global("layouts")
    if type(layouts) == "table" then
      local best_wagons = nil
      for layout_id, accepted in pairs(st.accepted_layouts) do
        if accepted and type(layouts[layout_id]) == "table" then
          local c_cnt, f_cnt = 0, 0
          for _, carriage_code in ipairs(layouts[layout_id]) do
            if carriage_code == 1 or carriage_code == "cargo-wagon" then
              c_cnt = c_cnt + 1
            elseif carriage_code == 2 or carriage_code == "fluid-wagon" then
              f_cnt = f_cnt + 1
            end
          end
          local chosen = is_fluid and f_cnt or c_cnt
          if chosen > 0 and (not best_wagons or chosen > best_wagons) then
            best_wagons = chosen
          end
        end
      end
      if best_wagons then
        wagons, src, found = best_wagons, "cybersyn", true
      end
    end
  end

  if not found and stop and stop.valid then
    local stopped = stop.get_stopped_train()
    if stopped and stopped.valid then
      local cnt = is_fluid and #(stopped.fluid_wagons or {}) or #(stopped.cargo_wagons or {})
      if cnt > 0 then
        wagons, src, found = cnt, "trem", true
      end
    end
  end

  if not found and stop and stop.valid then
    local rail_off, back_v, perp_v = get_stop_rail_vectors(stop)
    if rail_off then
      local rx = stop.position.x + rail_off.x
      local ry = stop.position.y + rail_off.y
      -- Caixa unica cobrindo 12 vagoes (12 * 7 = 84 tiles ao longo do trilho, 3 tiles para cada lado)
      local end_x = rx + back_v.x * 86
      local end_y = ry + back_v.y * 86
      local min_x = math.min(rx, end_x) - math.abs(perp_v.x) * 3.0 - 1.0
      local max_x = math.max(rx, end_x) + math.abs(perp_v.x) * 3.0 + 1.0
      local min_y = math.min(ry, end_y) - math.abs(perp_v.y) * 3.0 - 1.0
      local max_y = math.max(ry, end_y) + math.abs(perp_v.y) * 3.0 + 1.0

      local entities = stop.surface.find_entities_filtered({
        area = {{min_x, min_y}, {max_x, max_y}},
        type = {"pump", "loader", "loader-1x1", "inserter"}
      })

      local cargo_slot_hit = {}
      local fluid_slot_hit = {}

      for i = 1, #entities do
        local e = entities[i]
        if e and e.valid then
          local dx = e.position.x - rx
          local dy = e.position.y - ry
          local along = dx * back_v.x + dy * back_v.y
          if along >= 0.5 and along <= 84.5 then
            local slot = math.floor((along - 0.5) / 7.0) + 1
            if slot >= 1 and slot <= 12 then
              local etype = e.type
              if etype == "pump" then
                if math.abs(dx * perp_v.x + dy * perp_v.y) <= 2.6 then
                  fluid_slot_hit[slot] = true
                end
              elseif etype == "loader" or etype == "loader-1x1" then
                if math.abs(dx * perp_v.x + dy * perp_v.y) <= 2.6 then
                  cargo_slot_hit[slot] = true
                end
              elseif etype == "inserter" and not cargo_slot_hit[slot] then
                local p1 = e.pickup_position
                local p2 = e.drop_position
                local d1 = p1 and math.abs((p1.x - rx) * perp_v.x + (p1.y - ry) * perp_v.y) or 99
                local d2 = p2 and math.abs((p2.x - rx) * perp_v.x + (p2.y - ry) * perp_v.y) or 99
                if d1 <= 1.6 or d2 <= 1.6 then
                  cargo_slot_hit[slot] = true
                end
              end
            end
          end
        end
      end

      local cargo_slots, fluid_slots = 0, 0
      for s = 1, 12 do
        if cargo_slot_hit[s] then cargo_slots = cargo_slots + 1 end
        if fluid_slot_hit[s] then fluid_slots = fluid_slots + 1 end
      end

      if is_fluid and fluid_slots > 0 then
        wagons, src = fluid_slots, "trilho"
      elseif (not is_fluid) and cargo_slots > 0 then
        wagons, src = cargo_slots, "trilho"
      elseif fluid_slots > 0 then
        wagons, src = fluid_slots, "trilho"
      elseif cargo_slots > 0 then
        wagons, src = cargo_slots, "trilho"
      end
    end
  end

  wagon_cache[unit] = {tick = now, wagons = wagons, src = src, is_fluid = is_fluid}
  return wagons, src
end

--------------------------------------------------------------------------------
-- CARGA, PINTURA E NOMEACAO DE TRENS
--------------------------------------------------------------------------------

local function normalize_item_contents(raw)
  local list = {}
  local total = 0
  if type(raw) ~= "table" then return list, 0 end
  for k, v in pairs(raw) do
    if type(v) == "table" and v.name then
      local c = v.count or 0
      list[#list + 1] = {name = v.name, count = c, quality = v.quality or "normal"}
      total = total + c
    elseif type(k) == "string" and type(v) == "number" then
      list[#list + 1] = {name = k, count = v, quality = "normal"}
      total = total + v
    end
  end
  return list, total
end

local function describe_train_cargo(train)
  if not (train and train.valid) then return "", 0, 0 end
  local parts = {}
  local item_total, fluid_total = 0, 0

  local ok_i, raw_i = pcall(function() return train.get_contents() end)
  if ok_i and raw_i then
    local items, tot = normalize_item_contents(raw_i)
    item_total = tot
    for i = 1, #items do
      local it = items[i]
      if it.count > 0 then
        parts[#parts + 1] = string.format("[item=%s] %s", it.name, format_number(it.count))
      end
    end
  end

  local ok_f, raw_f = pcall(function() return train.get_fluid_contents() end)
  if ok_f and raw_f then
    for fname, fcnt in pairs(raw_f) do
      if fcnt and fcnt > 0.5 then
        fluid_total = fluid_total + fcnt
        parts[#parts + 1] = string.format("[fluid=%s] %s", fname, format_number(fcnt))
      end
    end
  end

  return table.concat(parts, ", "), item_total, fluid_total
end

local function get_primary_train_cargo(train)
  if not (train and train.valid) then return nil end
  local best = nil
  local ok_i, raw_i = pcall(function() return train.get_contents() end)
  if ok_i and raw_i then
    local items = normalize_item_contents(raw_i)
    for i = 1, #items do
      local it = items[i]
      if it.count > 0 and (not best or it.count > best.count) then
        best = {type = "item", name = it.name, count = it.count}
      end
    end
  end
  if best then return best end
  local ok_f, fluids = pcall(function() return train.get_fluid_contents() end)
  if ok_f and fluids then
    for fname, fcnt in pairs(fluids) do
      if fcnt > 0.5 and (not best or fcnt > best.count) then
        best = {type = "fluid", name = fname, count = fcnt}
      end
    end
  end
  return best
end

local function hsl_to_rgb(h, s, l)
  local c = (1 - math.abs(2 * l - 1)) * s
  local x = c * (1 - math.abs((h / 60) % 2 - 1))
  local m = l - c / 2
  local r, g, b = 0, 0, 0
  if h < 60 then r, g, b = c, x, 0
  elseif h < 120 then r, g, b = x, c, 0
  elseif h < 180 then r, g, b = 0, c, x
  elseif h < 240 then r, g, b = 0, x, c
  elseif h < 300 then r, g, b = x, 0, c
  else r, g, b = c, 0, x end
  return {r = r + m, g = g + m, b = b + m, a = 0.85}
end

local function hash_color_for_name(name)
  local hash = 0
  for i = 1, #name do hash = (hash * 31 + string.byte(name, i)) % 360000 end
  return hsl_to_rgb(hash % 360, 0.72, 0.52)
end

local function get_cargo_color(cargo)
  if not (cargo and cargo.name) then return EMPTY_TRAIN_COLOR end
  if cargo.type == "fluid" then
    local proto = prototypes.fluid[cargo.name]
    if proto and proto.base_color then
      local bc = proto.base_color
      return {r = bc.r or 0.5, g = bc.g or 0.5, b = bc.b or 0.5, a = 0.88}
    end
    return hash_color_for_name("fluid:" .. cargo.name)
  end
  return ITEM_COLORS[cargo.name] or hash_color_for_name("item:" .. cargo.name)
end

local function get_train_layout_text(train)
  if not (train and train.valid) then return "" end
  local locs = 0
  if train.locomotives then
    locs = #(train.locomotives.front_movers or {}) + #(train.locomotives.back_movers or {})
  end
  local wagons = #(train.cargo_wagons or {}) + #(train.fluid_wagons or {})
  return string.format("%d-%d", locs, wagons)
end

local function apply_train_paint_and_name(train, mode_override, cargo_override)
  if not (train and train.valid) then return end
  local do_paint = get_setting_bool("cs-smart-paint-trains", true)
  local do_rename = get_setting_bool("cs-smart-rename-locomotives", true)
  if not do_paint and not do_rename then return end

  local cargo = cargo_override or get_primary_train_cargo(train)
  local layout = get_train_layout_text(train)
  local target_color, target_name = nil, nil

  if mode_override == "dirty" then
    target_color = STATUS_COLORS.dirty
    local ctag = cargo and string.format("[%s=%s] ", cargo.type, cargo.name) or ""
    target_name = item_tag("locomotive") .. " SUJO " .. ctag .. layout
  elseif mode_override == "refueler" then
    target_color = REFUEL_TRAIN_COLOR
    target_name = item_tag("solid-fuel") .. " " .. layout
  elseif cargo then
    target_color = get_cargo_color(cargo)
    target_name = string.format("[%s=%s] %s", cargo.type, cargo.name, layout)
  elseif mode_override == "empty" then
    target_color = EMPTY_TRAIN_COLOR
    target_name = item_tag("locomotive") .. " " .. layout
  else
    return
  end

  if do_paint and target_color then
    for _, carriage in ipairs(train.carriages or {}) do
      if carriage and carriage.valid then
        pcall(function()
          if carriage.type == "locomotive" then
            carriage.copy_color_from_train_stop = false
          end
          carriage.color = target_color
        end)
      end
    end
  end

  if do_rename and target_name and train.locomotives then
    for _, list in pairs(train.locomotives) do
      for _, loco in ipairs(list) do
        if loco and loco.valid then
          pcall(function() loco.backer_name = target_name end)
        end
      end
    end
  end
end

--------------------------------------------------------------------------------
-- AREA AMARELA 3x3, SCAN UNIFICADO COM CACHE E AUTO-FIO POR COR
--------------------------------------------------------------------------------

local function clear_yellow_box(player_index)
  init_storage()
  local obj = storage.yellow_boxes[player_index]
  if obj and obj.valid then obj.destroy() end
  storage.yellow_boxes[player_index] = nil
end

local function clear_cursor_boxes(player_index)
  init_storage()
  local list = storage.cursor_boxes[player_index]
  if list then
    for i = 1, #list do
      if list[i] and list[i].valid then list[i].destroy() end
    end
  end
  storage.cursor_boxes[player_index] = nil
end

local function draw_yellow_box_for_entity(player_index, entity)
  clear_yellow_box(player_index)
  if not (entity and entity.valid) then return end
  local p = entity.position
  storage.yellow_boxes[player_index] = rendering.draw_rectangle({
    color = {r = 1.0, g = 0.85, b = 0.10, a = 0.85},
    width = 2,
    filled = false,
    left_top = {p.x - DETECT_RADIUS, p.y - DETECT_RADIUS},
    right_bottom = {p.x + DETECT_RADIUS, p.y + DETECT_RADIUS},
    surface = entity.surface,
    players = {player_index},
    draw_on_ground = false
  })
end

local function draw_cursor_cybersyn_boxes(player)
  clear_cursor_boxes(player.index)
  if not (player and player.valid and player.surface) then return end
  local stack = player.cursor_stack
  local holding = false
  if stack and stack.valid_for_read and stack.name == ENTITY_NAME then
    holding = true
  elseif player.cursor_ghost and player.cursor_ghost.name and player.cursor_ghost.name.name == ENTITY_NAME then
    holding = true
  end
  if not holding then return end

  local nearby = player.surface.find_entities_filtered({
    position = player.position,
    radius = CURSOR_SCAN_RADIUS,
    name = CYBERSYN_ENTITY
  })
  local boxes = {}
  for i = 1, #nearby do
    local cs = nearby[i]
    if cs and cs.valid then
      local p = cs.position
      boxes[#boxes + 1] = rendering.draw_rectangle({
        color = {r = 1.0, g = 0.85, b = 0.10, a = 0.75},
        width = 2,
        filled = false,
        left_top = {p.x - DETECT_RADIUS, p.y - DETECT_RADIUS},
        right_bottom = {p.x + DETECT_RADIUS, p.y + DETECT_RADIUS},
        surface = cs.surface,
        players = {player.index},
        draw_on_ground = false
      })
    end
  end
  storage.cursor_boxes[player.index] = boxes
end

local function auto_wire_to_cybersyn(combinator, cs_comb, wire_color)
  if not get_setting_bool("cs-smart-auto-wire", true) then return end
  if not (combinator and combinator.valid and cs_comb and cs_comb.valid) then return end

  local want_red = (wire_color == "red")
  local src_want = combinator.get_wire_connector(
    want_red and defines.wire_connector_id.circuit_red or defines.wire_connector_id.circuit_green,
    true
  )
  local dst_want = cs_comb.get_wire_connector(
    want_red and defines.wire_connector_id.combinator_input_red or defines.wire_connector_id.combinator_input_green,
    true
  )

  local src_other = combinator.get_wire_connector(
    want_red and defines.wire_connector_id.circuit_green or defines.wire_connector_id.circuit_red,
    false
  )
  local dst_other = cs_comb.get_wire_connector(
    want_red and defines.wire_connector_id.combinator_input_green or defines.wire_connector_id.combinator_input_red,
    false
  )

  if src_other and src_other.valid and dst_other and dst_other.valid then
    pcall(function()
      if src_other.is_connected_to(dst_other) then
        src_other.disconnect_from(dst_other, defines.wire_origin.player)
        src_other.disconnect_from(dst_other)
      end
    end)
  end

  if src_want and dst_want then
    pcall(function()
      if not src_want.is_connected_to(dst_want) then
        src_want.connect_to(dst_want, false, defines.wire_origin.player)
      end
    end)
  end
end

local function find_nearest_primary_cs(list, pos)
  local best_primary, best_pd = nil, math.huge
  local best_any, best_ad = nil, math.huge
  for i = 1, #list do
    local e = list[i]
    if e and e.valid then
      local dx = e.position.x - pos.x
      local dy = e.position.y - pos.y
      local d = dx * dx + dy * dy
      if d < best_ad then best_any, best_ad = e, d end
      local is_secondary = false
      local ok, cb = pcall(function() return e.get_control_behavior() end)
      if ok and cb and cb.parameters and cb.parameters.operation == "-" then
        is_secondary = true
      end
      if not is_secondary and d < best_pd then
        best_primary, best_pd = e, d
      end
    end
  end
  return best_primary or best_any
end

local function find_nearest(list, pos)
  local best, best_d = nil, math.huge
  for i = 1, #list do
    local e = list[i]
    if e and e.valid then
      local dx = e.position.x - pos.x
      local dy = e.position.y - pos.y
      local d = dx * dx + dy * dy
      if d < best_d then best, best_d = e, d end
    end
  end
  return best
end

-- Checa rapidamente se a topologia em cache ainda e valida (sem refazer BFS nem find_entities_filtered)
local function is_scan_cache_valid(entry, now)
  if not entry then return false end
  if (now - entry.tick) >= TOPOLOGY_CACHE_TICKS then return false end
  if entry.cs_comb and not entry.cs_comb.valid then return false end
  if entry.stop and not entry.stop.valid then return false end
  for i = 1, #entry.chests do
    if not (entry.chests[i] and entry.chests[i].valid) then return false end
  end
  for i = 1, #entry.tanks do
    if not (entry.tanks[i] and entry.tanks[i].valid) then return false end
  end
  return true
end

-- OTIMIZADO: BFS unica que descobre baus, tanques, capacidade estrutural E cor do fio simultaneamente
local function scan_station_network(combinator, force_scan, skip_storage_bfs)
  if not (combinator and combinator.valid) then
    return {stop = nil, cs_comb = nil, chests = {}, tanks = {}, wire_color = "green", chest_slots = 0, tank_cap = 0}
  end

  local unit = combinator.unit_number
  local now = game.tick
  if not force_scan then
    local cached = scan_cache[unit]
    if is_scan_cache_valid(cached, now) and (skip_storage_bfs or cached.scanned_storage) then
      return cached
    end
  end

  local result = {
    tick = now,
    stop = nil,
    cs_comb = nil,
    chests = {},
    tanks = {},
    wire_color = "green",
    chest_slots = 0,
    tank_cap = 0,
    scanned_storage = not skip_storage_bfs
  }

  local p = combinator.position
  local box_3x3 = {{p.x - DETECT_RADIUS, p.y - DETECT_RADIUS}, {p.x + DETECT_RADIUS, p.y + DETECT_RADIUS}}
  local nearby_cs = combinator.surface.find_entities_filtered({
    area = box_3x3,
    name = CYBERSYN_ENTITY
  })
  result.cs_comb = find_nearest_primary_cs(nearby_cs, p)

  if result.cs_comb then
    local nearby_stops = combinator.surface.find_entities_filtered({
      position = result.cs_comb.position,
      radius = STOP_ATTACH_RADIUS,
      type = "train-stop"
    })
    result.stop = find_nearest(nearby_stops, result.cs_comb.position)
  else
    local nearby_stops = combinator.surface.find_entities_filtered({
      area = box_3x3,
      type = "train-stop"
    })
    result.stop = find_nearest(nearby_stops, p)
  end

  if not skip_storage_bfs then
    local queue = {}
    local visited_conn = {}
    local chest_seen = {}
    local tank_seen = {}
    local color_storage = {red = 0, green = 0}
    local color_wires = {red = 0, green = 0}
    local cs_unit = result.cs_comb and result.cs_comb.unit_number or nil

    local function enqueue(ent, conn_id, color_tag)
      if not (ent and ent.valid and ent.unit_number and conn_id) then return end
      local key = ent.unit_number * 32 + conn_id
      if not visited_conn[key] then
        visited_conn[key] = true
        queue[#queue + 1] = {ent = ent, conn_id = conn_id, color = color_tag}
      end
    end

    if result.cs_comb then
      enqueue(result.cs_comb, defines.wire_connector_id.combinator_input_red, "red")
      enqueue(result.cs_comb, defines.wire_connector_id.combinator_input_green, "green")
    end
    enqueue(combinator, defines.wire_connector_id.circuit_red, "red")
    enqueue(combinator, defines.wire_connector_id.circuit_green, "green")

    local head = 1
    local max_visits = 400
    while head <= #queue and head <= max_visits do
      local node = queue[head]
      head = head + 1
      local cur = node.ent
      local cur_unit = cur.unit_number
      local ok, conn = pcall(function() return cur.get_wire_connector(node.conn_id, false) end)
      if ok and conn and conn.valid then
        local conns = conn.connections
        for i = 1, #conns do
          local wire = conns[i]
          local target = wire.target and wire.target.owner
          local t_cid = wire.target and wire.target.wire_connector_id
          if target and target.valid and target.unit_number and t_cid then
            local t_unit = target.unit_number
            -- Conta fios externos saindo do Cybersyn (ignorando o proprio combinador inteligente)
            if cur_unit == cs_unit and t_unit ~= unit then
              color_wires[node.color] = color_wires[node.color] + 1
            end
            local ttype = target.type
            if ttype == "train-stop" and not result.stop then
              result.stop = target
            elseif is_chest_type(ttype) then
              color_storage[node.color] = color_storage[node.color] + 1
              if not chest_seen[t_unit] then
                chest_seen[t_unit] = true
                result.chests[#result.chests + 1] = target
                local inv = target.get_inventory(defines.inventory.chest)
                if inv and inv.valid then
                  result.chest_slots = result.chest_slots + #inv
                end
              end
            elseif ttype == "storage-tank" then
              color_storage[node.color] = color_storage[node.color] + 1
              if not tank_seen[t_unit] then
                tank_seen[t_unit] = true
                result.tanks[#result.tanks + 1] = target
                local ok_c, fcap = pcall(function() return target.fluidbox.get_capacity(1) end)
                result.tank_cap = result.tank_cap + ((ok_c and fcap and fcap > 0) and fcap or 25000)
              end
            end
            if #queue < max_visits then
              enqueue(target, t_cid, node.color)
            end
          end
        end
      end
    end

    if color_storage.red > color_storage.green then
      result.wire_color = "red"
    elseif color_storage.green > color_storage.red then
      result.wire_color = "green"
    elseif color_wires.red > 0 and color_wires.green == 0 then
      result.wire_color = "red"
    else
      result.wire_color = "green"
    end
  end

  if result.stop and result.stop.valid then
    storage.stop_to_combinator[result.stop.unit_number] = unit
  end
  scan_cache[unit] = result
  return result
end

local function detect_primary_storage_elem(scan)
  local totals = {}
  local function add_total(sig_type, sig_name, count, quality)
    if not (sig_name and count and count > 0) then return end
    local key = sig_type .. ":" .. sig_name .. ":" .. (quality or "normal")
    local rec = totals[key]
    if not rec then
      totals[key] = {type = sig_type, name = sig_name, quality = quality or "normal", count = count}
    else
      rec.count = rec.count + count
    end
  end

  -- Le primeiro os sinais positivos ja somados na entrada do Cybersyn (O(1) em vez de varrer todos os baus!)
  if scan.cs_comb and scan.cs_comb.valid then
    local ok, sigs = pcall(function()
      return scan.cs_comb.get_signals(
        defines.wire_connector_id.combinator_input_red,
        defines.wire_connector_id.combinator_input_green
      )
    end)
    if ok and sigs then
      for i = 1, #sigs do
        local s = sigs[i]
        if s.signal and s.signal.name and s.count and s.count > 0 then
          local stype = s.signal.type or "item"
          if stype == "item" or stype == "fluid" then
            add_total(stype, s.signal.name, s.count, s.signal.quality or "normal")
          end
        end
      end
    end
  end

  -- Fallback direto nos baus/tanques se nao houver sinal positivo na entrada do Cybersyn
  if next(totals) == nil then
    for i = 1, #scan.chests do
      local chest = scan.chests[i]
      if chest and chest.valid then
        local inv = chest.get_inventory(defines.inventory.chest)
        if inv and inv.valid then
          local items = normalize_item_contents(inv.get_contents())
          for j = 1, #items do
            local it = items[j]
            add_total("item", it.name, it.count, it.quality)
          end
        end
      end
    end

    for i = 1, #scan.tanks do
      local tank = scan.tanks[i]
      if tank and tank.valid then
        local ok, fl = pcall(function() return tank.get_fluid_contents() end)
        if ok and fl then
          for fname, fcnt in pairs(fl) do
            if fcnt > 0.5 then add_total("fluid", fname, fcnt, "normal") end
          end
        end
      end
    end
  end

  local best = nil
  for _, rec in pairs(totals) do
    if not best or rec.count > best.count then best = rec end
  end
  if best then
    return {type = best.type, name = best.name, quality = best.quality}
  end
  return nil
end

-- OTIMIZADO: em segundo plano (GUI fechada), calcula capacidade O(1) do cache sem abrir inventarios de baus!
local function measure_station_storage(scan, elem, need_live_stock, need_detect)
  local detected = need_detect and detect_primary_storage_elem(scan) or nil
  local active = (elem and elem.name) and elem or detected

  if not (active and active.name) then
    return {stock = 0, capacity = 0, count = #scan.chests + #scan.tanks, detected_elem = detected}
  end

  if active.type == "fluid" then
    local capacity = scan.tank_cap or 0
    local stock = 0
    if need_live_stock then
      for i = 1, #scan.tanks do
        local tank = scan.tanks[i]
        if tank and tank.valid then
          local ok, fl = pcall(function() return tank.get_fluid_contents() end)
          if ok and fl and fl[active.name] then stock = stock + fl[active.name] end
        end
      end
    end
    return {
      stock = math.floor(stock),
      capacity = math.floor(capacity),
      count = #scan.tanks,
      detected_elem = detected
    }
  else
    local stack_size = prototypes.item[active.name] and prototypes.item[active.name].stack_size or 50
    local capacity = (scan.chest_slots or 0) * stack_size
    local stock = 0
    if need_live_stock then
      for i = 1, #scan.chests do
        local chest = scan.chests[i]
        if chest and chest.valid then
          local inv = chest.get_inventory(defines.inventory.chest)
          if inv and inv.valid then
            local items = normalize_item_contents(inv.get_contents())
            for j = 1, #items do
              local it = items[j]
              if it.name == active.name then stock = stock + it.count end
            end
          end
        end
      end
    end
    return {
      stock = math.floor(stock),
      capacity = math.floor(capacity),
      count = #scan.chests,
      detected_elem = detected
    }
  end
end

--------------------------------------------------------------------------------
-- RENOMEACAO DE ESTACOES E LIMITE DE TRENS (SEM VARRER MAPA INTEIRO NO LOOP)
--------------------------------------------------------------------------------

local function extract_number_between(full_name, prefix, suffix)
  if not full_name then return nil end
  local plen, slen = #prefix, #suffix
  if #full_name <= plen + slen then return nil end
  if full_name:sub(1, plen) ~= prefix then return nil end
  if slen > 0 and full_name:sub(-slen) ~= suffix then return nil end
  local mid = slen > 0 and full_name:sub(plen + 1, #full_name - slen) or full_name:sub(plen + 1)
  local digits, pos = {}, 1
  while pos <= #mid do
    local s, e, d = mid:find("^%[virtual%-signal=signal%-(%d)%]", pos)
    if not s then return nil end
    digits[#digits + 1] = d
    pos = e + 1
  end
  return tonumber(table.concat(digits))
end

local function get_surface_train_stops(surface, force)
  if game and game.train_manager and game.train_manager.get_train_stops then
    local ok, stops = pcall(game.train_manager.get_train_stops, {surface = surface, force = force})
    if ok and stops then return stops end
  end
  return surface.find_entities_filtered({type = "train-stop", force = force})
end

local function compute_station_name(cfg, linked_stop, surface, force)
  local loco_tag = item_tag("locomotive")
  if cfg.mode == "depot" then
    local depot_tag = "[virtual-signal=" .. get_arrow_signal_name("depot") .. "]"
    return depot_tag .. loco_tag .. " Depot"
  elseif cfg.mode == "refueler" then
    return item_tag("solid-fuel") .. loco_tag .. " Refueler"
  end

  if not (cfg.elem and cfg.elem.name) then return nil end
  local arrow_tag = "[virtual-signal=" .. get_arrow_signal_name(cfg.mode) .. "]"
  local elem_tag = string.format("[%s=%s]", cfg.elem.type or "item", cfg.elem.name)

  local used = {}
  local current_num = linked_stop and linked_stop.valid and extract_number_between(linked_stop.backer_name, arrow_tag, elem_tag) or nil
  if surface and force then
    local stops = get_surface_train_stops(surface, force)
    for i = 1, #stops do
      local s = stops[i]
      if s and s.valid and (not linked_stop or s.unit_number ~= linked_stop.unit_number) then
        local n = extract_number_between(s.backer_name, arrow_tag, elem_tag)
        if n then used[n] = true end
      end
    end
  end

  local chosen = current_num
  if not chosen or used[chosen] then
    chosen = 1
    while used[chosen] do chosen = chosen + 1 end
  end
  return arrow_tag .. number_to_signal_tags(chosen) .. elem_tag
end

local function sync_station_stop(combinator, cfg, scan, force_rename)
  local stop = scan and scan.stop
  if not (stop and stop.valid) then return end

  local target_limit = 0
  if cfg.enabled ~= false then
    target_limit = (cfg.mode == "depot") and 1 or (cfg.max_trains or 1)
  end
  if stop.trains_limit ~= target_limit then
    stop.trains_limit = target_limit
  end

  if cfg.auto_rename or force_rename then
    local elem_part = (cfg.elem and cfg.elem.name) and ((cfg.elem.type or "item") .. ":" .. cfg.elem.name) or "none"
    local named_key = tostring(stop.unit_number) .. "|" .. tostring(cfg.mode) .. "|" .. elem_part
    if force_rename or cfg._last_named_key ~= named_key then
      local new_name = compute_station_name(cfg, stop, stop.surface, stop.force)
      if new_name then
        if stop.backer_name ~= new_name then
          stop.backer_name = new_name
        end
        cfg._last_named_key = named_key
      end
    end
  end
end

--------------------------------------------------------------------------------
-- CALCULO CYBERSYN & APLICACAO DE SINAIS (SO ESCREVE SE MUDAR)
--------------------------------------------------------------------------------

local function compute_cybersyn_values(cfg, info, wagons, wagon_src)
  local elem = cfg.elem
  local calc = {
    wagons = wagons,
    wagon_src = wagon_src,
    wire_color = cfg._wire_color or "green",
    one_train = 0,
    one_train_stacks = wagons * 40,
    request_target = 0,
    threshold_value = 0,
    threshold_is_stacks = false,
    stock = info.stock or 0,
    capacity = info.capacity or 0
  }

  if not (elem and elem.name) then return calc end

  if elem.type == "fluid" then
    calc.one_train = wagons * FLUID_WAGON_CAPACITY
    calc.threshold_is_stacks = false
    if info.capacity > 0 then
      local safe_cap = math.floor(info.capacity * CHEST_SAFE_FILL_RATIO)
      calc.request_target = math.min(safe_cap, calc.one_train * MAX_AUTO_TRAINS_BUFFER)
      calc.request_target = math.max(calc.request_target, math.min(safe_cap, calc.one_train))
    else
      calc.request_target = calc.one_train * DEFAULT_FALLBACK_TRAINS
    end
    calc.threshold_value = math.min(calc.one_train, calc.request_target)
  else
    local stack_size = prototypes.item[elem.name] and prototypes.item[elem.name].stack_size or 50
    calc.one_train = calc.one_train_stacks * stack_size
    if info.capacity > 0 then
      local safe_cap = math.floor(info.capacity * CHEST_SAFE_FILL_RATIO)
      calc.request_target = math.min(safe_cap, calc.one_train * MAX_AUTO_TRAINS_BUFFER)
      calc.request_target = math.max(calc.request_target, math.min(safe_cap, calc.one_train))
    else
      calc.request_target = calc.one_train * DEFAULT_FALLBACK_TRAINS
    end
    calc.threshold_is_stacks = (cfg.stack_thresholds == true)
    if calc.threshold_is_stacks then
      local max_stacks = math.max(1, math.floor(calc.request_target / stack_size))
      calc.threshold_value = math.min(calc.one_train_stacks, max_stacks)
    else
      calc.threshold_value = math.min(calc.one_train, calc.request_target)
    end
  end

  return calc
end

local function apply_signals(entity, cfg, calc, force_write)
  if not (entity and entity.valid) then return end

  local is_active_req = (cfg.enabled ~= false and cfg.mode == "requester" and cfg.elem and cfg.elem.name ~= nil)
  local sig_hash
  if is_active_req then
    sig_hash = string.format(
      "1|%s|%s|%s|%d|%d|%s",
      cfg.elem.type or "item",
      cfg.elem.name,
      cfg.elem.quality or "normal",
      math.floor(calc.request_target),
      math.floor(calc.threshold_value),
      calc.threshold_is_stacks and "S" or "U"
    )
  else
    sig_hash = (cfg.enabled == false) and "0|off" or "1|empty"
  end

  if not force_write and cfg._last_sig_hash == sig_hash then
    return
  end

  local behavior = entity.get_or_create_control_behavior()
  if not behavior then return end

  behavior.enabled = (cfg.enabled ~= false)
  local section = behavior.get_section(1) or behavior.add_section()
  while #behavior.sections > 1 do
    behavior.remove_section(#behavior.sections)
  end

  if not is_active_req then
    section.filters = {}
    cfg._last_sig_hash = sig_hash
    return
  end

  local filters = {}
  local etype = cfg.elem.type or "item"
  if signal_exists(etype, cfg.elem.name) then
    filters[#filters + 1] = {
      value = {
        type = etype,
        name = cfg.elem.name,
        quality = (etype == "item") and (cfg.elem.quality or "normal") or "normal",
        comparator = "="
      },
      min = -math.max(1, math.floor(calc.request_target))
    }
  end

  local th_sig = resolve_cybersyn_signal(etype == "fluid" and "fluid_threshold" or "request_threshold")
  if th_sig and calc.threshold_value > 0 then
    filters[#filters + 1] = {
      value = {
        type = "virtual",
        name = th_sig,
        quality = "normal",
        comparator = "="
      },
      min = math.floor(calc.threshold_value)
    }
  end

  section.filters = filters
  cfg._last_sig_hash = sig_hash
end

--------------------------------------------------------------------------------
-- LED DE STATUS (REAPROVEITA OBJETO SEM DESTRUIR/RECRIAR) & ORQUESTRACAO
--------------------------------------------------------------------------------

local function destroy_led(unit)
  local led = storage.leds and storage.leds[unit]
  if led and led.valid then led.destroy() end
  if storage.leds then storage.leds[unit] = nil end
  if storage.led_state then storage.led_state[unit] = nil end
end

local function clear_all_legacy_leds()
  if storage.leds then
    for unit, led in pairs(storage.leds) do
      if led and led.valid then led.destroy() end
      storage.leds[unit] = nil
    end
  end
  storage.led_state = {}
end

local function compute_status_state(cfg, scan)
  if cfg.enabled == false then return "off", "Desligado (limite 0)" end
  if cfg._dirty_alert then return "dirty", "Trem sujo!" end
  if not (scan.cs_comb and scan.cs_comb.valid) then
    return "warn", "Coloque no 3x3 do Cybernetic Combinator"
  end
  if not (scan.stop and scan.stop.valid) then return "error", "Sem parada próxima" end
  if scan.stop.get_stopped_train() then return "busy", "Trem na estação" end
  if cfg.mode == "requester" and not (cfg.elem and cfg.elem.name) then
    return "warn", "Escolha o item/minério"
  end
  if cfg.mode == "provider" and not (cfg.elem and cfg.elem.name) then
    return "warn", "Aguardando carga nos baús/tanques"
  end
  return "ok", "Operando"
end

-- OTIMIZADO: sem deep_copy/sanitize em toda chamada do loop (sanitiza apenas na criacao/migracao)
local function get_config(entity)
  local unit = entity.unit_number
  local cfg = storage.combinators[unit]
  if not cfg then
    cfg = get_default_config()
    storage.combinators[unit] = cfg
  end
  storage.entities[unit] = entity
  return cfg
end

-- opts: {force_rename = bool, force_scan = bool, need_live_stock = bool}
local function update_combinator(entity, opts)
  if not (entity and entity.valid) then return nil, nil, nil, nil end
  init_storage()
  opts = opts or {}
  local force_rename = opts.force_rename == true
  local force_scan = opts.force_scan == true or force_rename
  local need_live_stock = opts.need_live_stock == true

  local unit = entity.unit_number
  local cfg = get_config(entity)
  local skip_bfs = (cfg.mode == "depot" or cfg.mode == "refueler") and not force_scan
  local scan = scan_station_network(entity, force_scan, skip_bfs)

  local cs_info = detect_cybersyn_mode(scan.stop, scan.cs_comb)
  local prev_mode = cfg.mode
  if cs_info.mode then
    cfg.mode = cs_info.mode
  end
  if prev_mode ~= cfg.mode then
    force_rename = true
    if cfg.mode == "provider" then
      cfg.elem_manual = false
    end
    -- Se mudou de depot/refueler para estacao de carga, garante BFS completa agora
    if (cfg.mode == "provider" or cfg.mode == "requester") and not scan.scanned_storage then
      scan = scan_station_network(entity, true, false)
    end
  end

  local is_cargo = (cfg.mode == "provider" or cfg.mode == "requester")

  -- Auto-limpa alerta no Depot se o trem estacionado ja foi esvaziado manualmente
  if cfg.mode == "depot" and cfg._dirty_alert and scan.stop and scan.stop.valid then
    local stopped = scan.stop.get_stopped_train()
    if stopped and stopped.valid then
      local _, it_cnt, fl_cnt = describe_train_cargo(stopped)
      if it_cnt == 0 and fl_cnt == 0 then
        cfg._dirty_alert = nil
        apply_train_paint_and_name(stopped, "empty")
      end
    end
  end

  local calc
  if is_cargo then
    if scan.cs_comb then
      cfg._wire_color = scan.wire_color or "green"
      if cfg.mode == "requester" then
        auto_wire_to_cybersyn(entity, scan.cs_comb, cfg._wire_color)
      end
    end

    local need_detect = (cfg.mode == "provider" and not cfg.elem_manual)
    local info = measure_station_storage(
      scan,
      need_detect and nil or cfg.elem,
      need_live_stock,
      need_detect
    )

    if need_detect and info.detected_elem then
      local changed = (not cfg.elem) or (cfg.elem.name ~= info.detected_elem.name) or (cfg.elem.type ~= info.detected_elem.type)
      if changed then
        cfg.elem = deep_copy(info.detected_elem)
        force_rename = true
      end
    end

    local is_fluid = (cfg.elem and cfg.elem.type == "fluid") == true
    if is_fluid then
      cfg.stack_thresholds = false
    elseif cs_info.is_stack ~= nil then
      cfg.stack_thresholds = cs_info.is_stack
    end

    local wagons, wagon_src = detect_station_wagons(unit, scan.stop, cs_info, is_fluid, force_scan)
    calc = compute_cybersyn_values(cfg, info, wagons, wagon_src)
  else
    calc = {
      wagons = 0,
      wagon_src = "",
      wire_color = cfg._wire_color or "green",
      one_train = 0,
      one_train_stacks = 0,
      request_target = 0,
      threshold_value = 0,
      threshold_is_stacks = false,
      stock = 0,
      capacity = 0
    }
  end

  apply_signals(entity, cfg, calc, force_scan)
  sync_station_stop(entity, cfg, scan, force_rename)

  local state_key, state_text = compute_status_state(cfg, scan)
  return scan, calc, {key = state_key, text = state_text}, cs_info
end

--------------------------------------------------------------------------------
-- GUI ENXUTA + BANNER MAGENTA DE TREM SUJO
--------------------------------------------------------------------------------

local function find_descendant(root, target_name)
  if not (root and root.valid) then return nil end
  if root.name == target_name then return root end
  for _, child in ipairs(root.children) do
    local found = find_descendant(child, target_name)
    if found then return found end
  end
  return nil
end

local function sync_elem_button(btn, elem)
  if not (btn and btn.valid) then return end
  if elem and elem.name and signal_exists(elem.type or "item", elem.name) then
    local ev = {type = elem.type or "item", name = elem.name}
    if ev.type == "item" and elem.quality and elem.quality ~= "normal" then
      ev.quality = elem.quality
    end
    btn.elem_value = ev
  else
    btn.elem_value = nil
  end
end

local function refresh_gui(player, entity, existing_scan, existing_calc, existing_state, existing_cs)
  local frame = player.gui.screen[GUI_NAME]
  if not (frame and frame.valid and entity and entity.valid) then return end

  local cfg = get_config(entity)
  local scan, calc, st, cs_info = existing_scan, existing_calc, existing_state, existing_cs
  if not scan then
    scan, calc, st, cs_info = update_combinator(entity, {need_live_stock = true})
  end

  local status_lbl = find_descendant(frame, "cs_stop_status")
  if status_lbl then
    local hex = STATUS_HEX[st.key] or STATUS_HEX.ok
    local sname = (scan.stop and scan.stop.valid) and scan.stop.backer_name or "—"
    local badge = (scan.cs_comb and scan.cs_comb.valid) and format_mode_badge(cfg.mode) or "Sem Cybersyn"
    status_lbl.caption = string.format("[font=default-bold]%s[/font]  |  [color=%s]● %s[/color]  |  %s", badge, hex, st.text, sname)
  end

  local clear_btn = find_descendant(frame, "cs_clear_dirty")
  if clear_btn then
    clear_btn.visible = (cfg._dirty_alert ~= nil)
  end

  local dirty_banner = find_descendant(frame, "cs_dirty_banner")
  local dirty_lbl = find_descendant(frame, "cs_dirty_label")
  if dirty_banner and dirty_lbl then
    if cfg._dirty_alert then
      dirty_banner.visible = true
      dirty_lbl.caption = "[color=255,65,245][font=default-bold]" .. format_dirty_alert(cfg._dirty_alert) .. "[/font][/color]"
    else
      dirty_banner.visible = false
      dirty_lbl.caption = ""
    end
  end

  local is_cargo = (cfg.mode == "provider" or cfg.mode == "requester")
  local res_row = find_descendant(frame, "cs_res_row")
  if res_row then
    res_row.visible = is_cargo
    local elem_btn = find_descendant(res_row, "cs_elem_picker")
    sync_elem_button(elem_btn, cfg.elem)

    local info_lbl = find_descendant(res_row, "cs_elem_info")
    if info_lbl then
      local wire_tag = (calc.wire_color == "red")
        and "[color=255,95,95]Vermelho[/color]"
        or "[color=90,235,120]Verde[/color]"

      if cfg.mode == "provider" then
        if cfg.elem and cfg.elem.name then
          local src_txt = cfg.elem_manual and "definido manualmente" or "detectado dos baús"
          info_lbl.caption = string.format(
            "Carga (%s)\nVagões: [font=default-bold]%d[/font] (%s)   |   Fio: [font=default-bold]%s[/font]",
            src_txt, calc.wagons, calc.wagon_src, wire_tag
          )
        else
          info_lbl.caption = "Aguardando itens ou fluidos nos baús/tanques\n(ou selecione manualmente no ícone ao lado)"
        end
      else
        if cfg.elem and cfg.elem.name then
          local unit_lbl = calc.threshold_is_stacks and "stacks" or "un."
          info_lbl.caption = string.format(
            "Vagões: [font=default-bold]%d[/font] (%s)   |   Fio: [font=default-bold]%s[/font]\nMeta: [font=default-bold]-%s[/font]   |   Threshold: [font=default-bold]%s %s[/font]",
            calc.wagons, calc.wagon_src, wire_tag,
            format_number(calc.request_target),
            format_number(calc.threshold_value),
            unit_lbl
          )
        else
          info_lbl.caption = string.format(
            "Vagões: [font=default-bold]%d[/font] (%s)   |   Fio: [font=default-bold]%s[/font]\nEscolha o minério/item ao lado para pedir.",
            calc.wagons, calc.wagon_src, wire_tag
          )
        end
      end
    end
  end

  local limit_tf = find_descendant(frame, "cs_train_limit")
  if limit_tf then
    local is_depot = (cfg.mode == "depot")
    limit_tf.enabled = not is_depot
    if is_depot then
      if storage.editing_limit then storage.editing_limit[player.index] = nil end
      if limit_tf.text ~= "1" then limit_tf.text = "1" end
    elseif not (storage.editing_limit and storage.editing_limit[player.index]) then
      local target_txt = tostring(cfg.max_trains)
      if limit_tf.text ~= target_txt then
        limit_tf.text = target_txt
      end
    end
  end

  local bar = find_descendant(frame, "cs_stock_bar")
  local bar_lbl = find_descendant(frame, "cs_stock_label")
  if bar and bar_lbl then
    bar.visible = is_cargo
    bar_lbl.visible = is_cargo
    if is_cargo then
      local ratio = (calc.capacity > 0) and math.min(1, calc.stock / calc.capacity) or 0
      bar.value = ratio
      bar_lbl.caption = string.format(
        "Estoque nos baús/tanques: %s / %s (%.0f%%)",
        format_number(calc.stock),
        format_number(calc.capacity),
        ratio * 100
      )
    end
  end
end

local function build_gui(player, entity)
  if player.gui.screen[GUI_NAME] then player.gui.screen[GUI_NAME].destroy() end
  init_storage()
  storage.open_entity[player.index] = entity
  storage.editing_limit[player.index] = nil
  draw_yellow_box_for_entity(player.index, entity)
  local cfg = get_config(entity)

  local frame = player.gui.screen.add({type = "frame", name = GUI_NAME, direction = "vertical"})
  frame.auto_center = true
  frame.style.minimal_width = 435
  player.opened = frame

  local titlebar = frame.add({type = "flow", direction = "horizontal"})
  titlebar.drag_target = frame
  titlebar.style.vertical_align = "center"
  titlebar.style.horizontal_spacing = 8
  titlebar.style.bottom_margin = 4

  local ico = titlebar.add({type = "sprite", sprite = "item/" .. ENTITY_NAME, ignored_by_interaction = true})
  ico.resize_to_sprite = false
  ico.style.width = 24
  ico.style.height = 24
  ico.style.stretch_image_to_widget_size = true

  titlebar.add({type = "label", caption = "Cybersyn Smart Combinator", style = "frame_title", ignored_by_interaction = true})
  local dragger = titlebar.add({type = "empty-widget", style = "draggable_space_header", ignored_by_interaction = true})
  dragger.style.horizontally_stretchable = true
  dragger.style.height = 24

  titlebar.add({
    type = "sprite-button",
    name = "cs_close_gui",
    sprite = "utility/close",
    hovered_sprite = "utility/close_black",
    clicked_sprite = "utility/close_black",
    style = "frame_action_button"
  })

  local inner_frame = frame.add({type = "frame", style = "inside_shallow_frame_with_padding", direction = "vertical"})
  inner_frame.style.horizontally_stretchable = true
  local inner = inner_frame.add({type = "flow", direction = "vertical"})
  inner.style.vertical_spacing = 8
  inner.style.horizontally_stretchable = true

  local top_frame = inner.add({type = "frame", style = "subheader_frame", direction = "horizontal"})
  top_frame.style.horizontally_stretchable = true
  local top_bar = top_frame.add({type = "flow", direction = "horizontal"})
  top_bar.style.horizontally_stretchable = true
  top_bar.style.vertical_align = "center"
  top_bar.style.horizontal_spacing = 8

  top_bar.add({
    type = "switch",
    name = "cs_power_switch",
    switch_state = (cfg.enabled ~= false) and "right" or "left",
    left_label_caption = "Off",
    right_label_caption = "On"
  })

  local status_lbl = top_bar.add({type = "label", name = "cs_stop_status", caption = ""})
  status_lbl.style.horizontally_stretchable = true

  local clear_btn = top_bar.add({
    type = "button",
    name = "cs_clear_dirty",
    caption = "Limpar alerta",
    tooltip = "Limpa o aviso de trem sujo desta estação"
  })
  clear_btn.style.height = 26
  clear_btn.visible = (cfg._dirty_alert ~= nil)

  local ren_btn = top_bar.add({
    type = "sprite-button",
    name = "cs_force_rename",
    sprite = "utility/refresh",
    style = "tool_button",
    tooltip = "Sincronizar modo, cor do fio, renomear estação e atualizar sinais agora"
  })
  ren_btn.style.size = 26

  local dirty_banner = inner.add({
    type = "frame",
    name = "cs_dirty_banner",
    style = "deep_frame_in_shallow_frame",
    direction = "horizontal"
  })
  dirty_banner.style.horizontally_stretchable = true
  dirty_banner.style.top_padding = 5
  dirty_banner.style.bottom_padding = 5
  dirty_banner.style.left_padding = 10
  dirty_banner.style.right_padding = 10
  dirty_banner.visible = false
  local dirty_lbl = dirty_banner.add({type = "label", name = "cs_dirty_label", caption = ""})
  dirty_lbl.style.single_line = false

  local res_row = inner.add({type = "flow", name = "cs_res_row", direction = "horizontal"})
  res_row.style.horizontal_spacing = 14
  res_row.style.vertical_align = "center"

  local elem_col = res_row.add({type = "flow", direction = "vertical"})
  elem_col.add({type = "label", caption = "Item / Fluido", style = "caption_label"})
  local elem_btn = elem_col.add({
    type = "choose-elem-button",
    name = "cs_elem_picker",
    elem_type = "signal",
    tooltip = "Requester: escolha o minério/item. Provider: detectado automaticamente dos baús (botão direito para limpar)."
  })
  elem_btn.style.size = 48
  sync_elem_button(elem_btn, cfg.elem)

  local info_lbl = res_row.add({type = "label", name = "cs_elem_info", caption = ""})
  info_lbl.style.single_line = false

  local lim_row = inner.add({type = "flow", direction = "horizontal"})
  lim_row.style.vertical_align = "center"
  lim_row.style.horizontal_spacing = 8
  lim_row.add({type = "label", caption = "Limite de trens na parada (Depot = 1 fixo):"})
  local lim_tf = lim_row.add({
    type = "textfield",
    name = "cs_train_limit",
    text = tostring(cfg.mode == "depot" and 1 or cfg.max_trains),
    numeric = true,
    allow_decimal = false,
    allow_negative = false,
    lose_focus_on_confirm = true,
    clear_and_focus_on_right_click = true,
    tooltip = "Clique, digite o limite (1 a 20) e aperte Enter"
  })
  lim_tf.style.width = 50
  lim_tf.style.horizontal_align = "center"

  local bar_lbl = inner.add({type = "label", name = "cs_stock_label", caption = ""})
  local bar = inner.add({type = "progressbar", name = "cs_stock_bar", value = 0})
  bar.style.horizontally_stretchable = true

  local scan, calc, st, cs_info = update_combinator(entity, {force_scan = true, need_live_stock = true})
  refresh_gui(player, entity, scan, calc, st, cs_info)
end

--------------------------------------------------------------------------------
-- EVENTOS DE GUI, TREM, ESCALONADOR ROUND-ROBIN E BLUEPRINTS
--------------------------------------------------------------------------------

script.on_event(defines.events.on_runtime_mod_setting_changed, function(event)
  if event.setting then
    runtime_settings[event.setting] = nil
  end
end)

script.on_event(defines.events.on_gui_opened, function(event)
  local entity = event.entity
  if not (entity and entity.valid and entity.name == ENTITY_NAME) then return end
  local player = game.get_player(event.player_index)
  if player then build_gui(player, entity) end
end)

local function commit_train_limit(player, entity, raw_text, keep_editing)
  if not (player and player.valid and entity and entity.valid) then return end
  init_storage()
  local cfg = get_config(entity)
  local n = tonumber(raw_text)
  if n then
    cfg.max_trains = math.max(1, math.min(20, math.floor(n)))
  end
  if not keep_editing then
    storage.editing_limit[player.index] = nil
  end
  local scan, calc, st, cs_info = update_combinator(entity, {need_live_stock = true})
  refresh_gui(player, entity, scan, calc, st, cs_info)
end

local function close_combinator_gui(player)
  if not (player and player.valid) then return end
  init_storage()
  local frame = player.gui.screen[GUI_NAME]
  local entity = storage.open_entity[player.index]
  if frame and frame.valid then
    if entity and entity.valid and storage.editing_limit[player.index] then
      local limit_tf = find_descendant(frame, "cs_train_limit")
      if limit_tf and limit_tf.valid then
        local n = tonumber(limit_tf.text)
        if n then
          local cfg = get_config(entity)
          cfg.max_trains = math.max(1, math.min(20, math.floor(n)))
          update_combinator(entity)
        end
      end
    end
    frame.destroy()
  end
  storage.open_entity[player.index] = nil
  storage.editing_limit[player.index] = nil
  clear_yellow_box(player.index)
end

script.on_event(defines.events.on_gui_closed, function(event)
  if event.element and event.element.valid and event.element.name == GUI_NAME then
    local player = game.get_player(event.player_index)
    if player then
      close_combinator_gui(player)
    else
      event.element.destroy()
      init_storage()
      storage.open_entity[event.player_index] = nil
      storage.editing_limit[event.player_index] = nil
      clear_yellow_box(event.player_index)
    end
  end
end)

script.on_event(defines.events.on_gui_click, function(event)
  local el = event.element
  if not (el and el.valid) then return end
  local player = game.get_player(event.player_index)
  if not player then return end

  if el.name == "cs_close_gui" then
    close_combinator_gui(player)
    return
  end

  local entity = storage.open_entity[player.index]
  if not (entity and entity.valid) then return end

  if el.name == "cs_train_limit" then
    if el.enabled then
      init_storage()
      storage.editing_limit[player.index] = true
      pcall(function()
        el.focus()
        el.select_all()
      end)
    end
    return
  end

  local cfg = get_config(entity)

  if el.name == "cs_clear_dirty" then
    storage.editing_limit[player.index] = nil
    cfg._dirty_alert = nil
    local scan, calc, st, cs_info = update_combinator(entity, {need_live_stock = true})
    refresh_gui(player, entity, scan, calc, st, cs_info)
    return
  end

  if el.name == "cs_force_rename" then
    storage.editing_limit[player.index] = nil
    local scan, calc, st, cs_info = update_combinator(entity, {force_rename = true, force_scan = true, need_live_stock = true})
    refresh_gui(player, entity, scan, calc, st, cs_info)
    return
  end
end)

script.on_event(defines.events.on_gui_switch_state_changed, function(event)
  if not (event.element and event.element.name == "cs_power_switch") then return end
  local player = game.get_player(event.player_index)
  local entity = player and storage.open_entity[player.index]
  if not (entity and entity.valid) then return end
  storage.editing_limit[player.index] = nil
  local cfg = get_config(entity)
  cfg.enabled = (event.element.switch_state == "right")
  local scan, calc, st, cs_info = update_combinator(entity, {need_live_stock = true})
  refresh_gui(player, entity, scan, calc, st, cs_info)
end)

script.on_event(defines.events.on_gui_elem_changed, function(event)
  local el = event.element
  if not (el and el.valid and el.name == "cs_elem_picker") then return end
  local player = game.get_player(event.player_index)
  local entity = player and storage.open_entity[player.index]
  if not (entity and entity.valid) then return end
  storage.editing_limit[player.index] = nil
  local cfg = get_config(entity)
  local val = el.elem_value

  if val and val.name then
    local sig_type = val.type or "item"
    if sig_type == "item" and prototypes.item[val.name] then
      cfg.elem = {type = "item", name = val.name, quality = val.quality or "normal"}
      cfg.elem_manual = true
    elseif sig_type == "fluid" and prototypes.fluid[val.name] then
      cfg.elem = {type = "fluid", name = val.name}
      cfg.elem_manual = true
      cfg.stack_thresholds = false
    else
      sync_elem_button(el, cfg.elem)
      return
    end
  else
    cfg.elem = nil
    cfg.elem_manual = false
  end

  local scan, calc, st, cs_info = update_combinator(entity, {force_rename = true, force_scan = true, need_live_stock = true})
  refresh_gui(player, entity, scan, calc, st, cs_info)
end)

script.on_event(defines.events.on_gui_text_changed, function(event)
  local el = event.element
  if not (el and el.valid and el.name == "cs_train_limit") then return end
  local player = game.get_player(event.player_index)
  local entity = player and storage.open_entity[player.index]
  if not (entity and entity.valid) then return end
  init_storage()
  storage.editing_limit[player.index] = true
  local n = tonumber(el.text)
  if n and n >= 1 and n <= 20 then
    commit_train_limit(player, entity, el.text, true)
  end
end)

script.on_event(defines.events.on_gui_confirmed, function(event)
  local el = event.element
  if not (el and el.valid and el.name == "cs_train_limit") then return end
  local player = game.get_player(event.player_index)
  local entity = player and storage.open_entity[player.index]
  if not (entity and entity.valid) then return end
  commit_train_limit(player, entity, el.text, false)
end)

script.on_event(defines.events.on_selected_entity_changed, function(event)
  local player = game.get_player(event.player_index)
  if not player then return end
  local sel = player.selected
  if sel and sel.valid and sel.name == ENTITY_NAME then
    draw_yellow_box_for_entity(player.index, sel)
  elseif not (storage.open_entity and storage.open_entity[player.index]) then
    clear_yellow_box(player.index)
  end
end)

script.on_event(defines.events.on_player_cursor_stack_changed, function(event)
  local player = game.get_player(event.player_index)
  if player then draw_cursor_cybersyn_boxes(player) end
end)

script.on_event(defines.events.on_train_changed_state, function(event)
  local train = event.train
  if not (train and train.valid) then return end
  init_storage()

  local dirty_alert_enabled = get_setting_bool("cs-smart-dirty-train-alert", true)

  -- 1. Trem acabou de SAIR de uma parada
  if event.old_state == defines.train_state.wait_station then
    local cargo = get_primary_train_cargo(train)
    local req_rec = storage.train_last_requester[train.id]
    local marked_dirty = false

    if req_rec then
      storage.train_last_requester[train.id] = nil
      if dirty_alert_enabled then
        local cargo_str, it_cnt, fl_cnt = describe_train_cargo(train)
        if it_cnt > 0 or fl_cnt > 0 then
          local comb = storage.entities[req_rec.comb_unit]
          local cfg = storage.combinators[req_rec.comb_unit]
          local stop = req_rec.stop
          if comb and comb.valid and cfg then
            local sname = (stop and stop.valid) and stop.backer_name or ""
            cfg._dirty_alert = {kind = "left_req", stop_name = sname, cargo = cargo_str, tick = game.tick}
            apply_train_paint_and_name(train, "dirty", cargo)
            marked_dirty = true
            update_combinator(comb)
            notify_dirty_train(comb.force, (stop and stop.valid) and stop or comb, cfg._dirty_alert)
          end
        end
      end
    end

    if not marked_dirty then
      if cargo then
        apply_train_paint_and_name(train, nil, cargo)
      else
        apply_train_paint_and_name(train, "empty")
      end
    end
  end

  -- 2. Trem acabou de CHEGAR numa parada
  if train.state == defines.train_state.wait_station then
    local stop = train.station
    if not (stop and stop.valid) then return end
    local comb_unit = storage.stop_to_combinator[stop.unit_number]
    local comb = comb_unit and storage.entities[comb_unit]
    local cfg = comb_unit and storage.combinators[comb_unit]
    if not (comb and comb.valid and cfg) then return end

    if cfg.mode == "provider" then
      if cfg.elem then
        apply_train_paint_and_name(train, nil, cfg.elem)
      end
      update_combinator(comb)
    elseif cfg.mode == "requester" then
      storage.train_last_requester[train.id] = {comb_unit = comb_unit, stop = stop}
      local cargo = get_primary_train_cargo(train)
      if cargo then
        apply_train_paint_and_name(train, nil, cargo)
      end
      update_combinator(comb)
    elseif cfg.mode == "refueler" then
      apply_train_paint_and_name(train, "refueler")
      update_combinator(comb)
    elseif cfg.mode == "depot" then
      local cargo_str, it_cnt, fl_cnt = describe_train_cargo(train)
      if dirty_alert_enabled and (it_cnt > 0 or fl_cnt > 0) then
        local lock_train = get_setting_bool("cs-smart-lock-dirty-train", true)
        if lock_train then
          train.manual_mode = true
        end
        cfg._dirty_alert = {
          kind = lock_train and "depot_locked" or "depot_dirty",
          stop_name = stop.backer_name,
          cargo = cargo_str,
          tick = game.tick
        }
        apply_train_paint_and_name(train, "dirty")
        update_combinator(comb)
        notify_dirty_train(comb.force, stop, cfg._dirty_alert)
      else
        apply_train_paint_and_name(train, "empty")
        if cfg._dirty_alert then
          cfg._dirty_alert = nil
        end
        update_combinator(comb)
      end
    end
  end
end)

-- OTIMIZADO: Round-Robin leve — processa apenas 1 combinador a cada 10 ticks (zero picos em lote!)
script.on_nth_tick(RR_TICK_INTERVAL, function()
  local entities = storage.entities
  if not entities then return end
  local unit, ent = next(entities, storage.rr_cursor)
  if unit == nil then
    unit, ent = next(entities, nil)
  end
  storage.rr_cursor = unit
  if unit == nil then return end

  if ent and ent.valid then
    update_combinator(ent)
  else
    destroy_led(unit)
    clear_runtime_caches(unit)
    entities[unit] = nil
    storage.combinators[unit] = nil
    storage.rr_cursor = nil
  end
end)

-- Atualiza barra de estoque ao vivo apenas para combinadores com a janela aberta
script.on_nth_tick(GUI_REFRESH_INTERVAL, function()
  local open_map = storage.open_entity
  if not open_map or next(open_map) == nil then return end
  for p_idx, ent in pairs(open_map) do
    local p = game.get_player(p_idx)
    if p and p.valid and ent and ent.valid and p.gui.screen[GUI_NAME] then
      refresh_gui(p, ent)
    else
      open_map[p_idx] = nil
      if storage.editing_limit then storage.editing_limit[p_idx] = nil end
    end
  end
end)

script.on_event(defines.events.on_player_setup_blueprint, function(event)
  local player = game.get_player(event.player_index)
  if not player then return end
  local bp = player.blueprint_to_setup
  if not (bp and bp.valid_for_read) then bp = player.cursor_stack end
  if not (bp and bp.valid_for_read and bp.is_blueprint) then return end
  local mapping = event.mapping and event.mapping.get()
  if not mapping then return end
  init_storage()
  for bp_idx, ent in pairs(mapping) do
    if ent and ent.valid and ent.name == ENTITY_NAME then
      local cfg = storage.combinators[ent.unit_number]
      if cfg then
        local save_cfg = deep_copy(cfg)
        save_cfg._dirty_alert = nil
        save_cfg._last_sig_hash = nil
        save_cfg._last_named_key = nil
        bp.set_blueprint_entity_tag(bp_idx, "cs_smart_cfg", save_cfg)
      end
    end
  end
end)

local function on_built(event)
  local ent = event.created_entity or event.entity or event.destination
  if not (ent and ent.valid and ent.name == ENTITY_NAME) then return end
  init_storage()
  if event.tags and event.tags.cs_smart_cfg then
    storage.combinators[ent.unit_number] = sanitize_config(event.tags.cs_smart_cfg)
    storage.combinators[ent.unit_number]._dirty_alert = nil
    storage.combinators[ent.unit_number]._last_sig_hash = nil
    storage.combinators[ent.unit_number]._last_named_key = nil
  else
    get_config(ent)
  end
  storage.entities[ent.unit_number] = ent
  update_combinator(ent, {force_rename = true, force_scan = true})
  if event.player_index then
    draw_yellow_box_for_entity(event.player_index, ent)
  end
end

script.on_event(defines.events.on_built_entity, on_built)
script.on_event(defines.events.on_robot_built_entity, on_built)
script.on_event(defines.events.script_raised_built, on_built)
script.on_event(defines.events.script_raised_revive, on_built)

script.on_event(defines.events.on_entity_settings_pasted, function(event)
  local src, dst = event.source, event.destination
  if src and dst and src.valid and dst.valid and src.name == ENTITY_NAME and dst.name == ENTITY_NAME then
    local copied = deep_copy(get_config(src))
    copied._dirty_alert = nil
    copied._last_sig_hash = nil
    copied._last_named_key = nil
    storage.combinators[dst.unit_number] = copied
    update_combinator(dst, {force_rename = true, force_scan = true})
  end
end)

local function on_removed(event)
  local ent = event.entity
  if not (ent and ent.valid and ent.name == ENTITY_NAME) then return end
  init_storage()
  local unit = ent.unit_number
  destroy_led(unit)
  clear_runtime_caches(unit)
  storage.entities[unit] = nil
  storage.combinators[unit] = nil
  if storage.rr_cursor == unit then
    storage.rr_cursor = nil
  end
end

script.on_event(defines.events.on_player_mined_entity, on_removed)
script.on_event(defines.events.on_robot_mined_entity, on_removed)
script.on_event(defines.events.on_entity_died, on_removed)
script.on_event(defines.events.script_raised_destroy, on_removed)

local function rescan_all()
  init_storage()
  clear_all_legacy_leds()
  clear_runtime_caches(nil)
  for unit, raw in pairs(storage.combinators) do
    storage.combinators[unit] = sanitize_config(raw)
  end
  for _, surface in pairs(game.surfaces) do
    local found = surface.find_entities_filtered({name = ENTITY_NAME})
    for i = 1, #found do
      local ent = found[i]
      if ent and ent.valid then
        storage.entities[ent.unit_number] = ent
        get_config(ent)
        update_combinator(ent, {force_scan = true})
      end
    end
  end
end

script.on_init(rescan_all)
script.on_configuration_changed(rescan_all)
