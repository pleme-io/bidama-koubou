@moduledoc """
kankyou (環境, environment) — a site as a row: where it is, its wind, sea air, heat, damp and sun; and what the site does to a material placed there: refusals, thermal movement and timber's moisture movement.

A placement is `:indoor`, `:sheltered` (outdoors under a roof), `:sun`
(outdoors, in the sun and rain) or `:splash` (wetted by sea spray). A
material is refused at a placement by name: `:kankyou_uv` (it fails in sun),
`:kankyou_salt` (it corrodes in the site's sea air unless coated),
`:kankyou_heat` (the site heats it past its service limit). Each site value
names its source; `verify:` lists the estimates waiting on a measured one.

    site(:nisia_floresta)[:code] #=> :nbr
"""

use("kazu", [:near])

use("koubou/tani", %i[lt? mul q scale sub to])

use("koubou/zairyou", %i[material value])

use("kyohi", [:raised])

use("retsu", %i[concat_lists flat_map])

@doc """
sites: Every site row by name.

    sites[:nisia_floresta][:code] #=> :nbr
"""
def sites()
  {
    nisia_floresta: {
      name: "Nísia Floresta, Rio Grande do Norte, Brasil",
      lat: -6.09,
      lon: -35.21,
      code: :nbr,
      sources: [
        "ABNT NBR 6123:1988 Figure 1 isopleths: V0 about 30 m/s on the RN coast",
        "ABNT NBR 6118:2023 Table 6.1: marine environment, CAA III; splash zones CAA IV",
        "ISO 9223:2012 corrosivity: a beachfront site reads C5 for carbon steel",
        "INMET climate normals 1991-2020, the station nearest the site: mean temperature and relative humidity",
        "INPE/CPTEC UV index climatology for the NE coast"
      ],
      verify: %i[v0 corrosivity surface_max relative_humidity],
      v0: q(30, "m/s"),
      terrain: :cat1,
      caa: :caa3,
      caa_splash: :caa4,
      corrosivity: :c5,
      air_min: q(21, "degC"),
      air_max: q(32, "degC"),
      surface_max: q(65, "degC"),
      relative_humidity: [0.6, 0.9],
      uv_index_peak: 12,
      rain_per_year: q(1400, "mm")
    }
  }
end

@doc """
site: The site row named; refuses an unknown site with `:kankyou_site`.

    site(:nisia_floresta)[:caa] #=> :caa3
"""
def site(name)
  s = get(sites, name)
  if s.nil?
    raise(:kankyou_site, "no site #{to_s(name)}; known: nisia_floresta")
  end
  s
end

@doc """
placements: The four placements a part can have at a site.

    placements #=> [:indoor, :sheltered, :sun, :splash]
"""
def placements()
  %i[indoor sheltered sun splash]
end

@doc """
coated?: Whether a protection keeps sea air off the metal.

    coated?(:galvanized) #=> true
    coated?(:none) #=> false
"""
def coated?(protection)
  member?(protection, %i[coated galvanized painted])
end

@doc """
exposure_refusals: `[kind, text]` refusals for a material at a placement on a site, a protection (`:none`, `:coated`, `:galvanized`, `:painted`) excusing sea-air corrosion; empty when the material stands there.

    exposure_refusals(:pla, site(:nisia_floresta), :indoor, :none) #=> []
"""
def exposure_refusals(material_name, s, placement, protection)
  m = material(material_name)
  e = m[:exposure]
  outdoors = placement != :indoor
  sunlit = member?(placement, %i[sun splash])
  uv = if sunlit and e[:uv] == :poor
    [
      [
        :kankyou_uv,
        "#{to_s(m[:name])} degrades in sun (UV index #{s[:uv_index_peak]} at #{s[:name]})"
      ]
    ]
  else
    []
  end
  salt = if outdoors and
      member?(e[:salt], %i[poor fair]) and
      not coated?(protection) and
      (placement == :splash or e[:salt] == :poor)
    [
      [
        :kankyou_salt,
        "#{to_s(m[:name])} corrodes in #{to_s(s[:corrosivity])} sea air uncoated"
      ]
    ]
  else
    []
  end
  hottest = if sunlit
    s[:surface_max]
  else
    s[:air_max]
  end
  heat = if lt?(e[:service_max], hottest)
    [
      [
        :kankyou_heat,
        "#{to_s(m[:name])} softens past #{koubou::tani::show(e[:service_max], "degC")}; the part reaches #{koubou::tani::show(hottest, "degC")}"
      ]
    ]
  else
    []
  end
  concat_lists(concat_lists(uv, salt), heat)
end

@doc """
temperature_swing: The range a part sees at a placement on a site: air range indoors or in shade, air minimum to surface maximum in sun.

    round(to(temperature_swing(site(:nisia_floresta), :sun), "K")) #=> 44
"""
def temperature_swing(s, placement)
  if member?(placement, %i[sun splash])
    sub(s[:surface_max], s[:air_min])
  else
    sub(s[:air_max], s[:air_min])
  end
end

@doc """
thermal_movement: How far a length of a material grows over the site's swing at a placement.

    round(to(thermal_movement(:steel, q(6, "m"), site(:nisia_floresta), :sun), "mm") * 1000) #=> 3168
"""
def thermal_movement(material_name, length, s, placement)
  alpha = value(material(material_name), :thermal_expansion)
  mul(mul(alpha, temperature_swing(s, placement)), length)
end

@doc """
equilibrium_moisture: Timber's equilibrium moisture content at a relative humidity near 27 °C, from the Hailwood–Horrobin fit of the USDA Wood Handbook (FPL-GTR-282, eq. 4-5).

    equilibrium_moisture(0.0) #=> 0.0
"""
def equilibrium_moisture(h)
  t = 27 * 9 / 5 + 32
  w = 330 + 0.452 * t + 0.00415 * t * t
  k = 0.791 + 0.000463 * t - 0.000000844 * t * t
  k1 = 6.34 + 0.000775 * t - 0.0000935 * t * t
  k2 = 1.09 + 0.0284 * t - 0.0000904 * t * t
  kh = k * h
  1800 /
    w *
    (
      kh / (1 - kh) +
      (k1 * kh + 2 * k1 * k2 * kh * kh) / (1 + k1 * kh + k1 * k2 * kh * kh)
    )
end

@doc """
moisture_movement: How far a width of timber swells tangentially across the site's humidity range: the tangential shrinkage per percent moisture below the 28% fibre saturation point, times the moisture swing.

    to(moisture_movement(:cumaru, q(140, "mm"), site(:nisia_floresta)), "mm") > 2 #=> true
"""
def moisture_movement(material_name, width, s)
  m = material(material_name)
  if m[:family] != :timber
    raise(:kankyou_family, "#{to_s(material_name)} is not timber")
  end
  rh = s[:relative_humidity]
  swing = equilibrium_moisture(rh[1]) - equilibrium_moisture(rh[0])
  per_percent = to(value(m, :shrinkage_tangential), "%") / 100 / 28
  scale(width, per_percent * swing)
end

test "the site reads its wind, its sea air and its heat"
  s = site(:nisia_floresta)
  assert to(s[:v0], "m/s") == 30.0
  assert s[:caa] == :caa3
  assert near(to(temperature_swing(s, :sun), "K"), 44) == true
  assert near(to(temperature_swing(s, :indoor), "K"), 11) == true
  assert raised(() -> site(:atlantis)) == :kankyou_site
end

test "PLA is refused in the sun, bare steel in sea spray, and cumaru stands anywhere"
  s = site(:nisia_floresta)
  assert map((r) -> r[0], exposure_refusals(:pla, s, :sun, :none)) ==
    %i[kankyou_uv kankyou_heat]
  assert exposure_refusals(:pla, s, :indoor, :none) == []
  assert map((r) -> r[0], exposure_refusals(:steel, s, :sheltered, :none)) ==
    [:kankyou_salt]
  assert exposure_refusals(:steel, s, :sheltered, :galvanized) == []
  assert map((r) -> r[0], exposure_refusals(:ss304, s, :splash, :none)) ==
    [:kankyou_salt]
  assert exposure_refusals(:ss316l, s, :splash, :none) == []
  assert exposure_refusals(:asa, s, :sun, :none) == []
  assert flat_map(placements, (p) -> exposure_refusals(:cumaru, s, p, :none)) ==
    []
end

test "a steel bar in the sun grows by alpha times length times the swing"
  s = site(:nisia_floresta)
  grow = thermal_movement(:steel, q(6, "m"), s, :sun)
  assert near(to(grow, "mm"), 0.000012 * 6000 * 44) == true
end

test "timber's moisture: the Wood Handbook curve, and a cumaru board's seasonal swell"
  emc = equilibrium_moisture(0.65)
  assert emc > 11 and emc < 13
  assert equilibrium_moisture(0.9) > 19
  swell = moisture_movement(:cumaru, q(140, "mm"), site(:nisia_floresta))
  assert to(swell, "mm") > 2 and to(swell, "mm") < 6
  assert raised(
    () -> moisture_movement(:steel, q(1, "m"), site(:nisia_floresta))
  ) == :kankyou_family
end

test "each site names its sources, and only a covered metal is kept from the sea air"
  assert not any?((s) -> count(s[1][:sources]) == 0, map_entries(sites))
  assert filter(coated?, %i[none coated galvanized painted bare]) ==
    %i[coated galvanized painted]
end
