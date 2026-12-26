@moduledoc """
kikaku (規格, standards) — building codes as rows: load and material factors, imposed loads, deflection limits, concrete cover, stair and seat ranges, and wind pressure, for the families `:nbr` (ABNT, Brazil), `:eurocode` and `:us`.

A code family is one map; a check names the family and reads a value by key.
A key a family lacks is refused with `:kikaku_missing`, naming the family and
the key, never filled from another family. Every family carries `:sources`,
and a value an estimate rather than the clause itself names it in `:verify`.

    to(imposed(:nbr, :residential_floor), "kN/m2") #=> 1.5
"""

use("kazu", [:near])

use("koubou/tani", %i[q to])

use("kyohi", [:raised])

@doc """
families: Every code family by name.

    families[:us][:gamma_live] #=> 1.6
"""
def families()
  {
    nbr: {
      sources: [
        "ABNT NBR 8681:2003 actions and safety (combination factors)",
        "ABNT NBR 6120:2019 imposed loads",
        "ABNT NBR 6118:2023 concrete: cover Table 7.2, deflection Table 13.3",
        "ABNT NBR 7190-1:2022 timber: kmod, gamma_w, f_k = 0.70 f_m",
        "ABNT NBR 8800:2008 steel: gamma_a1",
        "ABNT NBR 6123:1988 wind",
        "ABNT NBR 9050:2020 accessibility: stairs and seats",
        "ABNT NBR 14718:2019 guardrails",
        "EN 581-2:2015 outdoor seating static load (no NBR furniture load)"
      ],
      verify: %i[
        deflection_timber
        seat_load
        kmod_moisture
        timber_creep
        timber_shear_ratio
        gamma_polymer
      ],
      gamma_dead: 1.4,
      gamma_live: 1.4,
      gamma_timber: 1.4,
      gamma_steel: 1.1,
      gamma_concrete: 1.4,
      gamma_rebar: 1.15,
      kmod_duration: {permanent: 0.6, long: 0.7, medium: 0.8, short: 0.9},
      kmod_moisture: {dry: 1.0, humid: 1.0, wet: 0.8, exposed: 0.8},
      timber_characteristic: 0.7,
      timber_creep: {dry: 0.8, humid: 0.8, wet: 2.0, exposed: 2.0},
      timber_shear_ratio: 0.1,
      gamma_polymer: 2.5,
      imposed: {
        residential_floor: q(1.5, "kN/m2"),
        residential_stair: q(2.5, "kN/m2"),
        balcony: q(2.5, "kN/m2"),
        roof_inaccessible: q(1.0, "kN/m2"),
        roof_terrace: q(2.0, "kN/m2")
      },
      seat_load: q(1300, "N"),
      deflection: {
        concrete: 250,
        timber: 200,
        timber_cantilever: 100,
        steel: 250,
        steel_cantilever: 125
      },
      cover_mm: {
        caa1: {slab: 20, beam: 25},
        caa2: {slab: 25, beam: 30},
        caa3: {slab: 35, beam: 40},
        caa4: {slab: 45, beam: 50}
      },
      stair: {
        riser: [q(160, "mm"), q(180, "mm")],
        going: [q(280, "mm"), q(320, "mm")],
        blondel: [q(630, "mm"), q(650, "mm")]
      },
      seat: {
        height: [q(400, "mm"), q(450, "mm")],
        depth: [q(400, "mm"), q(450, "mm")]
      },
      guardrail_height: q(1100, "mm"),
      wind: :nbr6123
    },
    eurocode: {
      sources: [
        "EN 1990 combination factors (gamma_G 1.35, gamma_Q 1.5)",
        "EN 1991-1-1 imposed loads, recommended values",
        "EN 1992-1-1 concrete (gamma_c 1.5, gamma_s 1.15)",
        "EN 1993-1-1 steel (gamma_M0 1.0)",
        "EN 1995-1-1 timber (gamma_M 1.3, kmod Table 3.1)",
        "EN 581-2:2015 outdoor seating static load"
      ],
      verify: %i[imposed deflection gamma_polymer],
      gamma_dead: 1.35,
      gamma_live: 1.5,
      gamma_timber: 1.3,
      gamma_steel: 1.0,
      gamma_concrete: 1.5,
      gamma_rebar: 1.15,
      kmod_duration: {permanent: 0.6, long: 0.7, medium: 0.8, short: 0.9},
      kmod_moisture: {dry: 1.0, humid: 1.0, wet: 0.8125, exposed: 0.8125},
      timber_characteristic: 0.7,
      timber_creep: {dry: 0.6, humid: 0.8, wet: 2.0, exposed: 2.0},
      timber_shear_ratio: 0.1,
      gamma_polymer: 2.5,
      imposed: {
        residential_floor: q(1.5, "kN/m2"),
        residential_stair: q(2.0, "kN/m2"),
        balcony: q(2.5, "kN/m2"),
        roof_inaccessible: q(0.4, "kN/m2")
      },
      seat_load: q(1300, "N"),
      deflection: {
        concrete: 250,
        timber: 300,
        timber_cantilever: 150,
        steel: 250,
        steel_cantilever: 125
      }
    },
    us: {
      sources: [
        "ASCE 7-22 Table 4.3-1 live loads and §2.3 strength combinations (1.2D + 1.6L)",
        "IRC R311.7 stairs (riser <= 7 3/4 in, tread >= 10 in)",
        "AISC 360 phi_b 0.9; NDS LRFD format conversion",
        "IBC Table 1604.3 deflection (L/360 live, L/240 total)"
      ],
      verify: %i[gamma_timber kmod_duration],
      gamma_dead: 1.2,
      gamma_live: 1.6,
      gamma_timber: 1.25,
      gamma_steel: 1.11,
      kmod_duration: {permanent: 0.6, long: 0.7, medium: 0.8, short: 1.0},
      kmod_moisture: {dry: 1.0, humid: 1.0, wet: 0.85, exposed: 0.85},
      timber_characteristic: 0.7,
      imposed: {
        residential_floor: q(1.92, "kN/m2"),
        residential_stair: q(1.92, "kN/m2"),
        balcony: q(2.87, "kN/m2"),
        roof_inaccessible: q(0.96, "kN/m2")
      },
      deflection: {
        concrete: 240,
        timber: 240,
        timber_cantilever: 120,
        steel: 240,
        steel_cantilever: 120
      },
      stair: {
        riser: [q(100, "mm"), q(196.85, "mm")],
        going: [q(254, "mm"), q(1000, "mm")]
      }
    }
  }
end

@doc """
code: The family named; refuses an unknown one with `:kikaku_missing`.

    code(:nbr)[:gamma_dead] #=> 1.4
"""
def code(family)
  c = get(families, family)
  if c.nil?
    raise(
      :kikaku_missing,
      "no code family #{to_s(family)}; known: nbr, eurocode, us"
    )
  end
  c
end

@doc """
clause: The value a family holds under key; refuses a key it lacks with `:kikaku_missing`.

    clause(:eurocode, :gamma_steel) #=> 1.0
"""
def clause(family, key)
  v = get(code(family), key)
  if v.nil?
    raise(:kikaku_missing, "#{to_s(family)} has no #{to_s(key)}")
  end
  v
end

@doc """
entry: The value a family holds under key and then sub-key, refused by name when either is missing.

    entry(:nbr, :deflection, :timber) #=> 200
"""
def entry(family, key, sub)
  v = get(clause(family, key), sub)
  if v.nil?
    raise(:kikaku_missing, "#{to_s(family)} has no #{to_s(key)} #{to_s(sub)}")
  end
  v
end

@doc """
imposed: The imposed (live) load a family sets for a use.

    to(imposed(:nbr, :balcony), "kN/m2") #=> 2.5
"""
def imposed(family, use_kind)
  entry(family, :imposed, use_kind)
end

@doc """
deflection_limit: The span over this number is the most a member of that kind may deflect.

    deflection_limit(:nbr, :concrete) #=> 250
"""
def deflection_limit(family, kind)
  entry(family, :deflection, kind)
end

@doc """
kmod: The timber strength modification for a load duration and a moisture class, the product of the two factors.

    near(kmod(:nbr, :long, :wet), 0.56) #=> true
"""
def kmod(family, duration, moisture)
  entry(family, :kmod_duration, duration) *
    entry(family, :kmod_moisture, moisture)
end

@doc """
cover: The nominal concrete cover a family sets for an aggressiveness class and a member kind.

    round(to(cover(:nbr, :caa3, :slab), "mm")) #=> 35
"""
def cover(family, caa, member)
  q(get(entry(family, :cover_mm, caa), member), "mm")
end

@doc """
design_strength: A material's design strength under a family: timber f_k kmod / gamma_w (f_k = 0.70 f_m from a mean), steel f_y / gamma, concrete f_ck / gamma.

    round(to(design_strength(:eurocode, :concrete, q(30, "MPa"), :characteristic, 1), "MPa")) #=> 20
"""
def design_strength(family, family_kind, strength, basis, kmod_value)
  if family_kind == :timber
    fk = if basis == :mean
      koubou::tani::scale(strength, clause(family, :timber_characteristic))
    else
      strength
    end
    koubou::tani::scale(fk, kmod_value / clause(family, :gamma_timber))
  elsif family_kind == :concrete
    koubou::tani::scale(strength, 1 / clause(family, :gamma_concrete))
  elsif family_kind == :polymer
    koubou::tani::scale(strength, 1 / clause(family, :gamma_polymer))
  else
    koubou::tani::scale(strength, 1 / clause(family, :gamma_steel))
  end
end

@doc """
factored: The design load of a dead and a live load under a family's combination.

    round(to(factored(:us, q(1, "kN"), q(1, "kN")), "N")) #=> 2800
"""
def factored(family, dead, live)
  koubou::tani::add(
    koubou::tani::scale(dead, clause(family, :gamma_dead)),
    koubou::tani::scale(live, clause(family, :gamma_live))
  )
end

@doc """
wind_speed: The characteristic wind speed Vk = V0 S1 S2 S3 of NBR 6123 at height z over a terrain category, with the gust class A factors.

    round(to(wind_speed(:nbr, q(30, "m/s"), q(10, "m"), :cat1, 1, 1), "m/s")) #=> 33
"""
def wind_speed(family, v0, z, category, s1, s3)
  clause(family, :wind)
  row = get(
    {
      cat1: {b: 1.1, p: 0.06},
      cat2: {b: 1.0, p: 0.085},
      cat3: {b: 0.94, p: 0.1},
      cat4: {b: 0.86, p: 0.12},
      cat5: {b: 0.74, p: 0.15}
    },
    category
  )
  height = to(z, "m")
  s2 = row[:b] * koubou::tani::real_power(height / 10, row[:p])
  koubou::tani::scale(v0, s1 * s2 * s3)
end

@doc """
wind_pressure: The dynamic pressure q = 0.613 Vk^2 of NBR 6123 for a characteristic wind speed.

    round(to(wind_pressure(q(10, "m/s")), "Pa") * 10) #=> 613
"""
def wind_pressure(vk)
  v = to(vk, "m/s")
  q(0.613 * v * v, "Pa")
end

@doc """
within: Whether a quantity lies in a family's range under key and then sub-key, ends included.

    within(:us, :stair, :riser, q(190, "mm")) #=> true
"""
def within(family, key, sub, x)
  range = entry(family, key, sub)
  not koubou::tani::lt?(x, range[0]) and not koubou::tani::lt?(range[1], x)
end

test "imposed loads, deflection limits and kmod read by family, and a missing clause is refused by name"
  assert near(to(imposed(:eurocode, :residential_stair), "kN/m2"), 2) == true
  assert near(to(imposed(:us, :residential_floor), "kPa"), 1.92) == true
  assert deflection_limit(:eurocode, :timber) == 300
  assert near(kmod(:nbr, :long, :dry), 0.7) == true
  assert raised(() -> imposed(:nbr, :helipad)) == :kikaku_missing
  assert raised(() -> code(:din)) == :kikaku_missing
  assert raised(() -> clause(:eurocode, :stair)) == :kikaku_missing
  assert raised(() -> nil).nil?
end

test "NBR 6118 cover for the marine class"
  assert to(cover(:nbr, :caa3, :slab), "mm") == 35.0
  assert to(cover(:nbr, :caa4, :beam), "mm") == 50.0
end

test "design strengths: timber from a mean, steel and concrete by their gammas"
  fm = q(100, "MPa")
  timber = design_strength(:nbr, :timber, fm, :mean, 0.56)
  assert near(to(timber, "MPa"), 100 * 0.7 * 0.56 / 1.4) == true
  assert near(
    to(design_strength(:nbr, :timber, fm, :characteristic, 1), "MPa"),
    100 / 1.4
  ) == true
  assert near(
    to(design_strength(:nbr, :steel, q(250, "MPa"), :characteristic, 1), "MPa"),
    250 / 1.1
  ) == true
  assert near(
    to(
      design_strength(:eurocode, :concrete, q(30, "MPa"), :characteristic, 1),
      "MPa"
    ),
    20
  ) == true
  assert near(
    to(design_strength(:nbr, :polymer, q(50, "MPa"), :nominal, 1), "MPa"),
    20
  ) == true
  assert raised(
    () -> design_strength(:us, :polymer, q(50, "MPa"), :nominal, 1)
  ) == :kikaku_missing
  assert near(to(factored(:eurocode, q(1, "kN"), q(1, "kN")), "kN"), 2.85) ==
    true
end

test "NBR 6123 wind: speed by height and terrain, pressure by speed, and no model outside the family"
  vk = wind_speed(:nbr, q(30, "m/s"), q(10, "m"), :cat1, 1, 1)
  assert near(to(vk, "m/s"), 33) == true
  assert near(to(wind_pressure(vk), "Pa"), 0.613 * 33 * 33) == true
  high = wind_speed(:nbr, q(30, "m/s"), q(20, "m"), :cat1, 1, 1)
  assert near(to(high, "m/s"), 30 * 1.1 * exp(0.06 * log(2))) == true
  assert raised(
    () -> wind_speed(:eurocode, q(30, "m/s"), q(10, "m"), :cat1, 1, 1)
  ) == :kikaku_missing
end

test "ranges: a stair riser and a seat height"
  assert within(:nbr, :stair, :riser, q(175, "mm")) == true
  assert within(:nbr, :stair, :riser, q(190, "mm")) == false
  assert within(:nbr, :seat, :height, q(0.42, "m")) == true
  assert within(:us, :stair, :riser, q(190, "mm")) == true
end

test "every family names its sources, and a missing sub-key is refused by name"
  assert map((f) -> f[0], map_entries(families)) == %i[eurocode nbr us]
  assert not any?((f) -> count(f[1][:sources]) == 0, map_entries(families))
  assert entry(:us, :deflection, :steel) == 240
  assert raised(() -> entry(:us, :deflection, :glass)) == :kikaku_missing
end
