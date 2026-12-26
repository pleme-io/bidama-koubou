@moduledoc """
kousa (公差, tolerances) — fits and tolerances: ISO 286 grades and deviations for holes and shafts, ISO 2768 general tolerances, process tolerances, and the worst-case clearance of a mating pair.

ISO 286-1 deviations come from the standard's formulas: the tolerance unit
i = 0.45 D^(1/3) + 0.001 D micrometres over the geometric mean D of the size
step, IT grades as multiples of i, and the fundamental deviations of the
`f`, `g`, `h` and `k` shafts and the `H` hole. The standard's printed
tables round these, so a value can differ from the table by 1 µm. A pair is
`{hole:, shaft:}`, each `{nominal:, upper:, lower:}` deviations as tani
quantities; its clearance runs from the smallest hole on the largest shaft
to the largest hole on the smallest shaft.

    it_grade(25, 7) #=> 21
"""

use("kazu", [:near])

use("koubou/tani", %i[add lt? q real_power scale show sub to])

use("kyohi", [:raised])

use("retsu", %i[find_first last])

@doc """
size_steps: The ISO 286 size steps in millimetres, each `[above, up_to]`.

    size_steps[0] #=> [0, 3]
"""
def size_steps()
  [
    [0, 3],
    [3, 6],
    [6, 10],
    [10, 18],
    [18, 30],
    [30, 50],
    [50, 80],
    [80, 120],
    [120, 180],
    [180, 250],
    [250, 315],
    [315, 400],
    [400, 500]
  ]
end

@doc """
step_mean: The geometric mean of the size step a nominal size in millimetres falls in; refuses a size past 500 mm with `:kousa_size`.

    round(step_mean(25) * 100) #=> 2324
"""
def step_mean(mm)
  step = find_first((s) -> mm > s[0] and mm <= s[1], size_steps)
  if step.nil?
    raise(:kousa_size, "ISO 286 here covers 0 to 500 mm; #{mm} mm is outside")
  end
  sqrt(kazu::max(step[0], 1) * step[1])
end

@doc """
tolerance_unit: ISO 286's tolerance unit i in micrometres for a nominal size in millimetres.

    round(tolerance_unit(25) * 1000) #=> 1307
"""
def tolerance_unit(mm)
  d = step_mean(mm)
  0.45 * real_power(d, 1 / 3) + 0.001 * d
end

@doc """
it_grade: The ISO 286 tolerance band of grade 5 to 11 for a nominal size, in whole micrometres.

    it_grade(25, 6) #=> 13
"""
def it_grade(mm, grade)
  factor = get(
    {5 => 7, 6 => 10, 7 => 16, 8 => 25, 9 => 40, 10 => 64, 11 => 100},
    grade
  )
  if factor.nil?
    raise(:kousa_grade, "IT#{grade} is outside 5 to 11")
  end
  round(factor * tolerance_unit(mm))
end

@doc """
fundamental: The fundamental deviation in micrometres of a shaft letter `f`, `g`, `h` or `k` (k for grades 4 to 7), or the hole `H`.

    fundamental("g", 25) #=> -7
"""
def fundamental(letter, mm)
  d = step_mean(mm)
  if letter == "H" or letter == "h"
    0
  elsif letter == "g"
    -round(2.5 * real_power(d, 0.34))
  elsif letter == "f"
    -round(5.5 * real_power(d, 0.41))
  elsif letter == "k"
    round(0.6 * real_power(d, 1 / 3))
  else
    raise(:kousa_class, "no deviation for #{letter}; known: H, f, g, h, k")
  end
end

@doc """
iso_limits: The `{nominal:, upper:, lower:}` of a size under an ISO 286 class such as `H7` or `g6`.

    round(to(iso_limits(q(25, "mm"), "H7")[:upper], "mm") * 1000) #=> 21
"""
def iso_limits(nominal, class_name)
  mm = to(nominal, "mm")
  letter = chars(class_name)[0]
  grade = to_int(join(drop(1, chars(class_name)), ""))
  band = it_grade(mm, grade)
  fd = fundamental(letter, mm)
  if letter == "H"
    {nominal:, upper: q(band / 1000.0, "mm"), lower: q(0, "mm")}
  elsif letter == "k"
    {
      nominal:,
      upper: q((fd + band) / 1000.0, "mm"),
      lower: q(fd / 1000.0, "mm")
    }
  else
    {
      nominal:,
      upper: q(fd / 1000.0, "mm"),
      lower: q((fd - band) / 1000.0, "mm")
    }
  end
end

@doc """
symmetric: The `{nominal:, upper:, lower:}` of a size held to plus or minus a band.

    round(to(symmetric(q(10, "mm"), q(1, "mm"))[:lower], "mm")) #=> -1
"""
def symmetric(nominal, band)
  {nominal:, upper: band, lower: scale(band, -1)}
end

@doc """
general: The ISO 2768-1 linear tolerance of a size in class `:f`, `:m` or `:c`.

    to(general(q(50, "mm"), :m), "mm") #=> 0.3
"""
def general(nominal, cls)
  mm = to(nominal, "mm")
  rows = [
    [3, {f: 0.05, m: 0.1, c: 0.2}],
    [6, {f: 0.05, m: 0.1, c: 0.3}],
    [30, {f: 0.1, m: 0.2, c: 0.5}],
    [120, {f: 0.15, m: 0.3, c: 0.8}],
    [400, {f: 0.2, m: 0.5, c: 1.2}],
    [1000, {f: 0.3, m: 0.8, c: 2.0}],
    [2000, {f: 0.5, m: 1.2, c: 3.0}],
    [4000, {f: 0.5, m: 2.0, c: 4.0}]
  ]
  row = find_first((r) -> mm <= r[0], rows)
  if row.nil?
    raise(:kousa_size, "ISO 2768 covers up to 4000 mm; #{mm} mm is outside")
  end
  q(get(row[1], cls), "mm")
end

@doc """
processes: The tolerance a process holds on a dimension: a fixed band plus a share of the size.

    processes[:cnc][:share] #=> 0.0
"""
def processes()
  {
    fdm_04: {
      band: q(0.2, "mm"),
      share: 0.002,
      source: "a 0.4 mm FDM nozzle, typical; measure the printer's test print to replace it"
    },
    resin: {
      band: q(0.05, "mm"),
      share: 0.001,
      source: "an MSLA resin printer, typical; measure to replace"
    },
    cnc: {
      band: q(0.05, "mm"),
      share: 0.0,
      source: "ISO 2768-f for small CNC parts"
    },
    carpentry: {
      band: q(1, "mm"),
      share: 0.0,
      source: "a site carpenter's saw and square"
    },
    steel_shop: {
      band: q(2, "mm"),
      share: 0.0,
      source: "EN 1090-2 essential tolerance class 1 for a light frame, rounded"
    }
  }
end

@doc """
process_band: The plus-or-minus band a process holds on a size; refuses an unknown process with `:kousa_process`.

    round(to(process_band(:carpentry, q(2, "m")), "mm")) #=> 1
"""
def process_band(process, nominal)
  p = get(processes, process)
  if p.nil?
    raise(
      :kousa_process,
      "no process #{to_s(process)}; known: fdm_04, resin, cnc, carpentry, steel_shop"
    )
  end
  add(p[:band], scale(nominal, p[:share]))
end

@doc """
clearance: The `{min:, max:, kind:}` clearance of a pair: min the smallest hole on the largest shaft, kind `:clearance`, `:transition` or `:interference`.

    clearance({hole: symmetric(q(12, "mm"), q(1, "mm")), shaft: symmetric(q(9, "mm"), q(1, "mm"))})[:kind] #=> :clearance
"""
def clearance(pair)
  h = pair[:hole]
  s = pair[:shaft]
  smallest_hole = add(h[:nominal], h[:lower])
  largest_hole = add(h[:nominal], h[:upper])
  largest_shaft = add(s[:nominal], s[:upper])
  smallest_shaft = add(s[:nominal], s[:lower])
  lo = sub(smallest_hole, largest_shaft)
  hi = sub(largest_hole, smallest_shaft)
  zero = q(0, "mm")
  kind = if not lt?(lo, zero)
    :clearance
  elsif lt?(hi, zero)
    :interference
  else
    :transition
  end
  {min: lo, max: hi, kind:}
end

@doc """
fit_refusals: `[[:kousa_fit, text]]` when a pair's worst case runs under a required minimum clearance; empty when it holds.

    fit_refusals({hole: symmetric(q(12, "mm"), q(1, "mm")), shaft: symmetric(q(8, "mm"), q(1, "mm"))}, q(1, "mm")) #=> []
"""
def fit_refusals(pair, required)
  c = clearance(pair)
  if lt?(c[:min], required)
    [
      [
        :kousa_fit,
        "worst-case clearance #{show(c[:min], "mm")} is under the #{show(required, "mm")} required"
      ]
    ]
  else
    []
  end
end

@doc """
hole_for: The nominal hole a process should be told to make so that a shaft of nominal size, both made by that process, always clears by the required gap.

    round(to(hole_for(q(20, "mm"), :carpentry, q(1, "mm")), "mm")) #=> 23
"""
def hole_for(shaft, process, required)
  band = process_band(process, shaft)
  add(add(shaft, required), scale(band, 2))
end

test "ISO 286: IT grades and the classic fits at 25 mm, against the printed table to 1 µm"
  assert it_grade(25, 7) == 21
  assert it_grade(25, 6) == 13
  assert fundamental("g", 25) == -7
  assert fundamental("f", 25) == -20
  assert raised(() -> it_grade(25, 14)) == :kousa_grade
  assert raised(() -> fundamental("z", 25)) == :kousa_class
  assert raised(() -> step_mean(600)) == :kousa_size
  fit = clearance(
    {hole: iso_limits(q(25, "mm"), "H7"), shaft: iso_limits(q(25, "mm"), "g6")}
  )
  assert fit[:kind] == :clearance
  assert near(to(fit[:min], "mm"), 0.007) == true
  assert near(to(fit[:max], "mm"), 0.041) == true
  press = clearance(
    {hole: iso_limits(q(25, "mm"), "H7"), shaft: iso_limits(q(25, "mm"), "k6")}
  )
  assert press[:kind] == :transition
  tight = clearance(
    {
      hole: symmetric(q(10, "mm"), q(0.01, "mm")),
      shaft: symmetric(q(10.1, "mm"), q(0.01, "mm"))
    }
  )
  assert tight[:kind] == :interference
end

test "ISO 2768 general tolerances by size and class"
  assert to(general(q(10, "mm"), :m), "mm") == 0.2
  assert to(general(q(1500, "mm"), :c), "mm") == 3.0
  assert raised(() -> general(q(5000, "mm"), :m)) == :kousa_size
end

test "an FDM pin in an FDM hole: the naive hole binds, the suggested hole clears"
  pin = q(8, "mm")
  band = process_band(:fdm_04, pin)
  naive = {hole: symmetric(q(8.2, "mm"), band), shaft: symmetric(pin, band)}
  assert clearance(naive)[:kind] != :clearance
  assert map((r) -> r[0], fit_refusals(naive, q(0.1, "mm"))) == [:kousa_fit]
  hole = hole_for(pin, :fdm_04, q(0.1, "mm"))
  good = {
    hole: symmetric(hole, process_band(:fdm_04, hole)),
    shaft: symmetric(pin, band)
  }
  assert fit_refusals(good, q(0.05, "mm")) == []
  assert raised(() -> process_band(:laser, pin)) == :kousa_process
  assert last(size_steps)[1] == 500
end

test "the tolerance unit is the standard's formula, and every process cites its band"
  d = step_mean(100)
  assert near(tolerance_unit(100), 0.45 * real_power(d, 1 / 3) + 0.001 * d)
  assert tolerance_unit(100) > tolerance_unit(10)
  assert not any?((p) -> p[1][:source] == "", map_entries(processes))
end
