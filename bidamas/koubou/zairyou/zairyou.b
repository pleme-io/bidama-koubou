@moduledoc """
zairyou (材料, materials) — physical material rows: each property a tani quantity with its source and its basis, and how the material stands up to the weather.

A row is `{name:, family:, props:, exposure:}`. Each property is
`{q:, source:, basis:, verify:}`: the quantity, a key into `sources`, whether
the value is a `:mean` (a test average), a `:characteristic` (the 5% value a
code designs from) or `:nominal` (a product's stated value), and `verify:
true` until it is checked against the primary source the key names. Reading a
property the row lacks is refused by name with `:zairyou_property`; an unknown
material with `:zairyou_material`.

Exposure ratings are words a site checks against: `salt:` and `uv:` are
`:poor`, `:fair`, `:good` or `:excellent`; `service_max:` is the warmest the
material keeps its strength at (timber: the Wood Handbook's 65 °C).

    to(value(material(:cumaru), :density), "kg/m3") #=> 1075.0
"""

use("kazu", [:near])

use("koubou/tani", %i[q to])

use("kyohi", [:raised])

use("retsu", [:find_first])

@doc """
sources: Every source a property cites, by key: what it is and where to read it.

    starts_with?(sources[:lpf], "IBAMA/LPF") #=> true
"""
def sources()
  {
    nbr6118: "ABNT NBR 6118:2023, Projeto de estruturas de concreto, §8.2 (concrete) and §8.3 (reinforcing steel)",
    nbr7190: "ABNT NBR 7190-1:2022, Projeto de estruturas de madeira, Part 1, strength classes and modification factors",
    nbr7480: "ABNT NBR 7480:2022, Aço destinado a armaduras para estruturas de concreto armado (CA-50)",
    nbr8800: "ABNT NBR 8800:2008, Projeto de estruturas de aço, §4.5.2.9 (steel properties)",
    wooddb: "The Wood Database, https://www.wood-database.com (cumaru, ipe): 12% moisture means",
    lpf: "IBAMA/LPF Banco de Dados de Madeiras Brasileiras, https://lpf.florestal.gov.br",
    asm: "ASM International / MatWeb datasheets for the alloy and temper named",
    en12150: "EN 12150-1:2015, thermally toughened soda lime silicate safety glass",
    wood_handbook: "USDA FPL Wood Handbook, FPL-GTR-282 (2021), ch. 5: permanent strength loss under sustained heat above 65 °C",
    filament_tds: "the filament maker's technical data sheet (Prusament PLA, PETG, ASA)",
    physicallybased: "physicallybased.info (CC0 1.0), https://api.physicallybased.info/materials: linear base and specular colour and IOR of Concrete, Iron, Stainless Steel, Aluminum and Glass",
    cab_estimate: "an estimate from cabine's casa-praia rows (sRGB to linear at gamma 2.2) or a polymer's typical IOR, until a measured reflectance replaces it"
  }
end

@doc """
prop: One property of a material: its quantity, the source it cites, its basis, and whether it still waits to be checked.

    prop(12, "GPa", :nbr7190, :mean, true)[:basis] #=> :mean
"""
def prop(v, unit, source, basis, verify)
  {q: q(v, unit), source:, basis:, verify:}
end

@doc """
exposure: How a material stands sea air and sun, and the warmest it may get in degrees Celsius.

    exposure(:good, :poor, 65)[:uv] #=> :poor
"""
def exposure(salt, uv, service_max_c)
  {salt:, uv:, service_max: q(service_max_c, "degC")}
end

@doc """
dielectric: An opaque non-metal's OpenPBR appearance: its linear base colour, its roughness and its IOR.

    dielectric([0.5, 0.5, 0.5], 0.4, 1.5, :cab_estimate, :estimate)[:params][:base_metalness] #=> 0.0
"""
def dielectric(colour, roughness, ior, source, basis)
  {
    params: {
      base_color: colour,
      base_metalness: 0.0,
      specular_roughness: roughness,
      specular_ior: ior
    },
    source:,
    basis:,
    verify: true
  }
end

@doc """
metal: A metal's OpenPBR appearance: its reflectivity at normal incidence as the base colour, its edge tint as the specular colour, and its roughness.

    metal([0.5, 0.5, 0.5], [1.0, 1.0, 1.0], 0.3, :physicallybased)[:params][:base_metalness] #=> 1.0
"""
def metal(colour, edge, roughness, source)
  {
    params: {
      base_color: colour,
      base_metalness: 1.0,
      specular_color: edge,
      specular_roughness: roughness
    },
    source:,
    basis: :measured,
    verify: true
  }
end

@doc """
clear: A transparent dielectric's OpenPBR appearance: full transmission, its IOR and its roughness.

    clear(1.52, 0.0, :physicallybased)[:params][:specular_ior] #=> 1.52
"""
def clear(ior, roughness, source)
  {
    params: {
      base_color: [1.0, 1.0, 1.0],
      base_metalness: 0.0,
      transmission_weight: 1.0,
      specular_roughness: roughness,
      specular_ior: ior
    },
    source:,
    basis: :measured,
    verify: true
  }
end

@doc """
materials: Every material row.

    count(materials) > 5 #=> true
"""
def materials()
  [
    {
      name: :cumaru,
      family: :timber,
      species: "Dipteryx odorata",
      props: {
        density: prop(1075, "kg/m3", :wooddb, :mean, true),
        bending_strength: prop(175.1, "MPa", :wooddb, :mean, true),
        compression_parallel: prop(92.7, "MPa", :wooddb, :mean, true),
        elastic_modulus: prop(22.33, "GPa", :wooddb, :mean, true),
        shrinkage_tangential: prop(8.4, "%", :wooddb, :mean, true),
        shrinkage_radial: prop(5.4, "%", :wooddb, :mean, true)
      },
      exposure: exposure(:excellent, :good, 65),
      durability: :very_durable,
      appearance: dielectric(
        [0.268, 0.119, 0.043],
        0.6,
        1.5,
        :cab_estimate,
        :estimate
      )
    },
    {
      name: :ipe,
      family: :timber,
      species: "Handroanthus spp.",
      props: {
        density: prop(1050, "kg/m3", :wooddb, :mean, true),
        bending_strength: prop(177.0, "MPa", :wooddb, :mean, true),
        compression_parallel: prop(93.8, "MPa", :wooddb, :mean, true),
        elastic_modulus: prop(22.07, "GPa", :wooddb, :mean, true),
        shrinkage_tangential: prop(8.0, "%", :wooddb, :mean, true),
        shrinkage_radial: prop(5.9, "%", :wooddb, :mean, true)
      },
      exposure: exposure(:excellent, :good, 65),
      durability: :very_durable,
      appearance: dielectric(
        [0.173, 0.071, 0.023],
        0.6,
        1.5,
        :cab_estimate,
        :estimate
      )
    },
    {
      name: :concrete_c30,
      family: :concrete,
      props: {
        density: prop(2500, "kg/m3", :nbr6118, :nominal, false),
        compression_strength: prop(30, "MPa", :nbr6118, :characteristic, false),
        elastic_modulus: prop(30.67, "GPa", :nbr6118, :mean, false),
        thermal_expansion: prop(0.00001, "1/K", :nbr6118, :nominal, false)
      },
      exposure: exposure(:good, :excellent, 100),
      durability: :by_cover,
      appearance: dielectric(
        [0.51, 0.51, 0.51],
        0.85,
        1.5,
        :physicallybased,
        :measured
      )
    },
    {
      name: :steel_ca50,
      family: :rebar,
      props: {
        density: prop(7850, "kg/m3", :nbr6118, :nominal, false),
        yield_strength: prop(500, "MPa", :nbr7480, :characteristic, false),
        elastic_modulus: prop(210, "GPa", :nbr6118, :nominal, false),
        thermal_expansion: prop(0.00001, "1/K", :nbr6118, :nominal, false)
      },
      exposure: exposure(:poor, :excellent, 300),
      durability: :by_cover,
      appearance: metal(
        [0.53, 0.513, 0.494],
        [0.612, 0.541, 0.422],
        0.5,
        :physicallybased
      )
    },
    {
      name: :steel,
      family: :structural_steel,
      grade: "ASTM A36 / MR250",
      props: {
        density: prop(7850, "kg/m3", :nbr8800, :nominal, false),
        yield_strength: prop(250, "MPa", :nbr8800, :characteristic, false),
        elastic_modulus: prop(200, "GPa", :nbr8800, :nominal, false),
        thermal_expansion: prop(0.000012, "1/K", :nbr8800, :nominal, false)
      },
      exposure: exposure(:poor, :excellent, 300),
      durability: :needs_coating,
      appearance: metal(
        [0.53, 0.513, 0.494],
        [0.612, 0.541, 0.422],
        0.45,
        :physicallybased
      )
    },
    {
      name: :ss316l,
      family: :stainless,
      props: {
        density: prop(7990, "kg/m3", :asm, :nominal, true),
        yield_strength: prop(170, "MPa", :asm, :nominal, true),
        elastic_modulus: prop(193, "GPa", :asm, :nominal, true),
        thermal_expansion: prop(0.000016, "1/K", :asm, :nominal, true)
      },
      exposure: exposure(:excellent, :excellent, 400),
      durability: :very_durable,
      appearance: metal(
        [0.669, 0.639, 0.598],
        [0.804, 0.791, 0.714],
        0.3,
        :physicallybased
      )
    },
    {
      name: :ss304,
      family: :stainless,
      props: {
        density: prop(7930, "kg/m3", :asm, :nominal, true),
        yield_strength: prop(215, "MPa", :asm, :nominal, true),
        elastic_modulus: prop(193, "GPa", :asm, :nominal, true),
        thermal_expansion: prop(0.0000173, "1/K", :asm, :nominal, true)
      },
      exposure: exposure(:fair, :excellent, 400),
      durability: :durable,
      appearance: metal(
        [0.669, 0.639, 0.598],
        [0.804, 0.791, 0.714],
        0.3,
        :physicallybased
      )
    },
    {
      name: :al6061,
      family: :aluminium,
      temper: "T6",
      props: {
        density: prop(2700, "kg/m3", :asm, :nominal, true),
        yield_strength: prop(276, "MPa", :asm, :nominal, true),
        elastic_modulus: prop(68.9, "GPa", :asm, :nominal, true),
        thermal_expansion: prop(0.0000236, "1/K", :asm, :nominal, true)
      },
      exposure: exposure(:fair, :excellent, 150),
      durability: :durable,
      appearance: metal(
        [0.916, 0.923, 0.924],
        [0.989, 0.989, 0.972],
        0.35,
        :physicallybased
      )
    },
    {
      name: :glass_tempered,
      family: :glass,
      props: {
        density: prop(2500, "kg/m3", :en12150, :nominal, true),
        bending_strength: prop(120, "MPa", :en12150, :characteristic, true),
        elastic_modulus: prop(70, "GPa", :en12150, :nominal, true),
        thermal_expansion: prop(0.000009, "1/K", :en12150, :nominal, true)
      },
      exposure: exposure(:excellent, :excellent, 250),
      durability: :very_durable,
      appearance: clear(1.52, 0.0, :physicallybased)
    },
    {
      name: :pla,
      family: :polymer,
      props: {
        density: prop(1240, "kg/m3", :filament_tds, :nominal, true),
        tensile_strength: prop(50, "MPa", :filament_tds, :nominal, true),
        elastic_modulus: prop(3.5, "GPa", :filament_tds, :nominal, true),
        thermal_expansion: prop(0.000068, "1/K", :filament_tds, :nominal, true)
      },
      exposure: exposure(:good, :poor, 55),
      durability: :indoor,
      appearance: dielectric(
        [0.8, 0.8, 0.8],
        0.4,
        1.46,
        :cab_estimate,
        :estimate
      )
    },
    {
      name: :petg,
      family: :polymer,
      props: {
        density: prop(1270, "kg/m3", :filament_tds, :nominal, true),
        tensile_strength: prop(50, "MPa", :filament_tds, :nominal, true),
        elastic_modulus: prop(2.1, "GPa", :filament_tds, :nominal, true),
        thermal_expansion: prop(0.00006, "1/K", :filament_tds, :nominal, true)
      },
      exposure: exposure(:good, :fair, 70),
      durability: :sheltered,
      appearance: dielectric(
        [0.8, 0.8, 0.8],
        0.3,
        1.57,
        :cab_estimate,
        :estimate
      )
    },
    {
      name: :asa,
      family: :polymer,
      props: {
        density: prop(1070, "kg/m3", :filament_tds, :nominal, true),
        tensile_strength: prop(40, "MPa", :filament_tds, :nominal, true),
        elastic_modulus: prop(2.0, "GPa", :filament_tds, :nominal, true),
        thermal_expansion: prop(0.00009, "1/K", :filament_tds, :nominal, true)
      },
      exposure: exposure(:good, :excellent, 90),
      durability: :outdoor,
      appearance: dielectric(
        [0.16, 0.16, 0.17],
        0.7,
        1.53,
        :cab_estimate,
        :estimate
      )
    }
  ]
end

@doc """
material_names: The names of every material row.

    member?(:cumaru, material_names) #=> true
"""
def material_names()
  map((m) -> m[:name], materials)
end

@doc """
material: The row of the material named; refuses an unknown name with `:zairyou_material`.

    material(:cumaru)[:family] #=> :timber
"""
def material(name)
  m = find_first((row) -> row[:name] == name, materials)
  if m.nil?
    raise(
      :zairyou_material,
      "no material #{to_s(name)}; known: #{join(map((n) -> to_s(n), material_names), ", ")}"
    )
  end
  m
end

@doc """
property: The property record (quantity, source, basis, verify) a row holds; refuses one it lacks with `:zairyou_property`.

    property(material(:cumaru), :density)[:source] #=> :wooddb
"""
def property(m, key)
  p = get(m[:props], key)
  if p.nil?
    raise(
      :zairyou_property,
      "#{to_s(m[:name])} has no #{to_s(key)}; it has #{join(map((e) -> to_s(e[0]), map_entries(m[:props])), ", ")}"
    )
  end
  p
end

@doc """
value: The quantity of a property a row holds.

    to(value(material(:cumaru), :density), "kg/m3") #=> 1075.0
"""
def value(m, key)
  property(m, key)[:q]
end

@doc """
appearance: The OpenPBR parameters a material looks like by default (`base_color` linear, `base_metalness`, `specular_roughness`, `specular_ior`, and `specular_color` or `transmission_weight` where they apply), with the source of its colour and IOR; the roughness is a typical finish, an estimate. Refuses an unknown name with `:zairyou_material`.

    appearance(:steel)[:base_metalness] #=> 1.0
"""
def appearance(name)
  material(name)[:appearance][:params]
end

@doc """
unverified: Every `[material, property]` whose value still waits on its primary source, an appearance as `[material, :appearance]`.

    count(unverified) > 0 #=> true
"""
def unverified()
  retsu::flat_map(
    materials,
    fn(m)
      map(
        (e) -> [m[:name], e[0]],
        filter(
          (e) -> e[1][:verify],
          append(map_entries(m[:props]), [[:appearance, m[:appearance]]])
        )
      )
    end
  )
end

@doc """
uncited: Every `[material, property]` whose source key `sources` lacks, an uncited appearance as `[material, :appearance]`; empty when every value is cited.

    uncited #=> []
"""
def uncited()
  known = sources
  retsu::flat_map(
    materials,
    fn(m)
      map(
        (e) -> [m[:name], e[0]],
        filter(
          (e) -> get(known, e[1][:source]).nil?,
          append(map_entries(m[:props]), [[:appearance, m[:appearance]]])
        )
      )
    end
  )
end

@doc """
self_weight: The weight per volume of a material, its density times standard gravity.

    round(to(self_weight(material(:cumaru)), "kN/m3") * 10) #=> 105
"""
def self_weight(m)
  koubou::tani::mul(value(m, :density), q(9.80665, "m/s2"))
end

test "every row carries a density, an elastic modulus and its exposure, and every value is cited"
  short = filter(
    fn(m)
      to(value(m, :density), "kg/m3") < 900 or
        to(value(m, :elastic_modulus), "GPa") < 1 or
        m[:exposure][:salt].nil?
    end,
    materials
  )
  assert short == []
  assert uncited == []
end

test "a material and a property it lacks are refused by name"
  assert raised(() -> material(:balsa)) == :zairyou_material
  assert raised(() -> value(material(:pla), :yield_strength)) ==
    :zairyou_property
  assert raised(() -> nil).nil?
end

test "values read in any unit, and self weight is density times gravity"
  assert to(value(material(:concrete_c30), :compression_strength), "N/mm2") ==
    30.0
  assert to(value(material(:ss316l), :density), "g/cm3") == 7.99
  w = self_weight(material(:concrete_c30))
  assert near(to(w, "kN/m3"), 24.516625) == true
end

test "the estimates still to verify are listed, and code values are not among them"
  open = unverified
  assert member?(%i[cumaru density], open)
  assert member?(%i[concrete_c30 density], open) == false
  assert member?(%i[steel_ca50 yield_strength], open) == false
end

test "every row looks like something: a linear base colour in 0..1, a roughness, and a cited source"
  bad = filter(
    fn(n)
      a = appearance(n)
      c = a[:base_color]
      count(c) != 3 or
        find_first((x) -> x < 0 or x > 1, c) != nil or
        a[:specular_roughness].nil?
    end,
    material_names
  )
  assert bad == []
  assert member?(%i[cumaru appearance], unverified)
  assert raised(() -> appearance(:balsa)) == :zairyou_material
end

test "metals are metals, glass transmits, and wood is an opaque dielectric"
  assert appearance(:al6061)[:base_metalness] == 1.0
  assert appearance(:al6061)[:specular_color] == [0.989, 0.989, 0.972]
  assert appearance(:glass_tempered)[:transmission_weight] == 1.0
  assert appearance(:glass_tempered)[:specular_ior] == 1.52
  assert appearance(:cumaru)[:base_metalness] == 0.0
  assert appearance(:cumaru)[:transmission_weight].nil?
  assert material(:concrete_c30)[:appearance][:basis] == :measured
  assert material(:cumaru)[:appearance][:basis] == :estimate
end

test "a property carries its source and basis, and an appearance says whether light passes, reflects or scatters"
  p = prop(7850, "kg/m3", :nbr8800, :nominal, false)
  assert [p[:source], p[:basis], p[:verify]] == [:nbr8800, :nominal, false]
  assert property(material(:steel), :density)[:q][:d] == p[:q][:d]
  assert not get(sources, property(material(:steel), :density)[:source]).nil?
  assert to(exposure(:fair, :good, 80)[:service_max], "degC") > 79
  scatters = dielectric([0.2, 0.2, 0.2], 0.6, 1.4, :cab_estimate, :estimate)
  shines = metal([0.9, 0.9, 0.9], [1.0, 1.0, 1.0], 0.2, :physicallybased)
  passes = clear(1.5, 0.1, :physicallybased)
  assert scatters[:params][:base_metalness] < shines[:params][:base_metalness]
  assert passes[:params][:transmission_weight] == 1.0
end
