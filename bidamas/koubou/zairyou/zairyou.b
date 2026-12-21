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
    filament_tds: "the filament maker's technical data sheet (Prusament PLA, PETG, ASA)"
  }
end

def prop(v, unit, source, basis, verify)
  {q: q(v, unit), source:, basis:, verify:}
end

def exposure(salt, uv, service_max_c)
  {salt:, uv:, service_max: q(service_max_c, "degC")}
end

@doc """
materials: Every material row.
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
      durability: :very_durable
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
      durability: :very_durable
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
      durability: :by_cover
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
      durability: :by_cover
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
      durability: :needs_coating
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
      durability: :very_durable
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
      durability: :durable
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
      durability: :durable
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
      durability: :very_durable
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
      durability: :indoor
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
      durability: :sheltered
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
      durability: :outdoor
    }
  ]
end

@doc """
material_names: The names of every material row.
"""
def material_names()
  map((m) -> m[:name], materials)
end

@doc """
material: The row of the material named; refuses an unknown name with `:zairyou_material`.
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
"""
def value(m, key)
  property(m, key)[:q]
end

@doc """
unverified: Every `[material, property]` whose value still waits on its primary source.
"""
def unverified()
  retsu::flat_map(
    materials,
    fn(m)
      map(
        (e) -> [m[:name], e[0]],
        filter((e) -> e[1][:verify], map_entries(m[:props]))
      )
    end
  )
end

@doc """
uncited: Every `[material, property]` whose source key `sources` lacks; empty when every value is cited.

    uncited #=> []
"""
def uncited()
  known = sources
  retsu::flat_map(
    materials,
    fn(m)
      map(
        (e) -> [m[:name], e[0]],
        filter((e) -> get(known, e[1][:source]).nil?, map_entries(m[:props]))
      )
    end
  )
end

@doc """
self_weight: The weight per volume of a material, its density times standard gravity.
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
