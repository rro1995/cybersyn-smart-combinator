-- Combinador Inteligente Cybersyn (assets Kayo v2: 4 direcoes rotacionadas, sombra vanilla, LEDs ciano nativos, remnants e terminais)
local MOD_PATH = "__cybersyn-smart-combinator__"
local GFX = MOD_PATH .. "/graphics/entity/kayo-combinator"

local SPRITE_SCALE = 0.5

local function make_dir_layers(dir_index)
  return {
    layers = {
      {
        filename = GFX .. "/kayo-combinator.png",
        priority = "high",
        width = 114,
        height = 102,
        x = dir_index * 114,
        y = 0,
        scale = SPRITE_SCALE,
        shift = {0, 0.15625} -- util.by_pixel(0, 5)
      },
      {
        filename = GFX .. "/kayo-combinator-shadow.png",
        priority = "high",
        width = 98,
        height = 66,
        x = dir_index * 98,
        y = 0,
        scale = SPRITE_SCALE,
        shift = {0.265625, 0.171875}, -- util.by_pixel(8.5, 5.5)
        draw_as_shadow = true
      }
    }
  }
end

local function make_led_sprite(suffix, height, shift)
  return {
    filename = GFX .. "/activity-leds/kayo-combinator-LED-" .. suffix .. ".png",
    priority = "high",
    width = 14,
    height = height,
    x = 0,
    y = 0,
    scale = SPRITE_SCALE,
    shift = shift,
    draw_as_glow = true
  }
end

local remnants = table.deepcopy(data.raw["corpse"]["constant-combinator-remnants"])
remnants.name = "cybersyn-smart-combinator-remnants"
remnants.icon = MOD_PATH .. "/graphics/icons/cybersyn-smart-combinator.png"
remnants.icon_size = 128
remnants.icons = nil
remnants.animation = {
  filename = GFX .. "/remnants/kayo-combinator-remnants.png",
  width = 118,
  height = 112,
  frame_count = 1,
  line_length = 1,
  direction_count = 4,
  scale = SPRITE_SCALE,
  shift = {0, 0}
}

local entity = table.deepcopy(data.raw["constant-combinator"]["constant-combinator"])
entity.name = "cybersyn-smart-combinator"
entity.minable = entity.minable or {}
entity.minable.result = "cybersyn-smart-combinator"
entity.fast_replaceable_group = "constant-combinator"
entity.corpse = "cybersyn-smart-combinator-remnants"
entity.icon = MOD_PATH .. "/graphics/icons/cybersyn-smart-combinator.png"
entity.icon_size = 128
entity.icons = nil

entity.sprites = {
  north = make_dir_layers(0),
  east  = make_dir_layers(1),
  south = make_dir_layers(2),
  west  = make_dir_layers(3)
}

-- Mascaras ciano nativas de atividade posicionadas no painel central superior em cada direcao
local led_n = {-0.01, -0.22}
local led_e = {-0.05, -0.23}
local led_s = {-0.02, -0.23}
local led_w = { 0.01, -0.23}

entity.activity_led_sprites = {
  north = make_led_sprite("N", 12, led_n),
  east  = make_led_sprite("E", 14, led_e),
  south = make_led_sprite("S", 16, led_s),
  west  = make_led_sprite("W", 16, led_w)
}

entity.activity_led_light_offsets = {
  led_n,
  led_e,
  led_s,
  led_w
}

-- Pontos de conexao alinhados aos terminais vermelho e verde rotacionados em 90 graus
entity.circuit_wire_connection_points = {
  -- 1: North (terminais no topo: vermelho a esquerda, verde a direita)
  {
    shadow = {
      red   = {-0.0625, -0.3244},
      green = { 0.4922, -0.3244}
    },
    wire = {
      red   = {-0.3125, -0.4844},
      green = { 0.2422, -0.4844}
    }
  },
  -- 2: East (terminais a direita: vermelho acima, verde abaixo)
  {
    shadow = {
      red   = { 0.7344, -0.0353},
      green = { 0.7344,  0.4256}
    },
    wire = {
      red   = { 0.4844, -0.1953},
      green = { 0.4844,  0.2656}
    }
  },
  -- 3: South (terminais embaixo: verde a esquerda, vermelho a direita)
  {
    shadow = {
      red   = { 0.4766,  0.7147},
      green = { 0.0391,  0.7147}
    },
    wire = {
      red   = { 0.2266,  0.5547},
      green = {-0.2109,  0.5547}
    }
  },
  -- 4: West (terminais a esquerda: verde acima, vermelho abaixo)
  {
    shadow = {
      red   = {-0.2500,  0.4256},
      green = {-0.2500, -0.0119}
    },
    wire = {
      red   = {-0.5000,  0.2656},
      green = {-0.5000, -0.1719}
    }
  }
}

local item = table.deepcopy(data.raw["item"]["constant-combinator"])
item.name = "cybersyn-smart-combinator"
item.place_result = "cybersyn-smart-combinator"
item.subgroup = "circuit-network"
item.order = "c[combinators]-e[cybersyn-smart-combinator]"
item.icon = MOD_PATH .. "/graphics/icons/cybersyn-smart-combinator.png"
item.icon_size = 128
item.icons = nil

local recipe = {
  type = "recipe",
  name = "cybersyn-smart-combinator",
  enabled = true,
  ingredients = {
    {type = "item", name = "constant-combinator", amount = 1},
    {type = "item", name = "electronic-circuit", amount = 2}
  },
  results = {
    {type = "item", name = "cybersyn-smart-combinator", amount = 1}
  }
}

data:extend({remnants, entity, item, recipe})
