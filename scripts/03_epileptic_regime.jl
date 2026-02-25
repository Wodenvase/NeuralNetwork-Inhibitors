"""
Example 3: Epileptic Regime (Runaway Excitation)

Demonstrates pathological hyperexcitation due to insufficient inhibition.
Models epileptic seizure-like dynamics.
"""

using Pkg
Pkg.activate(".")

using Plots
using Printf

include("../src/WilsonCowanEIBalance.jl")
using .WilsonCowanEIBalance

println(repeat("=", 60))
println("Example 3: Epileptic Regime (Runaway Excitation)")
println(repeat("=", 60))

# Parameters with severely reduced inhibition
params = WCParams(
    w_EE=18.0,   # Strong recurrent excitation
    w_EI=2.0,    # VERY WEAK inhibitory control (epileptic)
    w_IE=15.0,   # E→I coupling
    w_II=3.0,    # Weak recurrent inhibition
    P_E=0.2,     # External drive
    P_I=0.0
)

println("\n📍 Fixed Point Analysis:")
fps = find_fixed_points(params)
println("Number of fixed points: $(length(fps))")

for (i, fp) in enumerate(fps)
    println("\nFixed Point $i: E* = $(@sprintf("%.4f", fp[1])), I* = $(@sprintf("%.4f", fp[2]))")
    println("  E/I ratio: $(@sprintf("%.3f", fp[1]/fp[2]))")
    
    analysis = analyze_stability(fp, params)
    println("  Eigenvalues: $(analysis.eigenvalues)")
    println("  Real parts: $([real(λ) for λ in analysis.eigenvalues])")
    println("  Stable: $(analysis.stable)")
    println("  Type: $(analysis.type)")
    println("  Classification: $(classify_fixed_point(fp, params))")
    
    if !analysis.stable
        println("  ⚠️  UNSTABLE: System exhibits runaway dynamics")
    end
end

# Simulate dynamics
println("\n🔄 Simulating epileptic dynamics...")
u0 = [0.2, 0.2]
tspan = (0.0, 50.0)
sol = simulate_wc(u0, tspan, params)

E = [u[1] for u in sol.u]
I = [u[2] for u in sol.u]

println("\n📊 Activity Analysis:")
println("  Initial E: $(@sprintf("%.4f", E[1])), Final E: $(@sprintf("%.4f", E[end]))")
println("  Initial I: $(@sprintf("%.4f", I[1])), Final I: $(@sprintf("%.4f", I[end]))")
println("  Max E reached: $(@sprintf("%.4f", maximum(E)))")
println("  E/I ratio at end: $(@sprintf("%.3f", E[end]/I[end]))")

# Create visualizations
println("\n📊 Creating visualizations...")

# 1. Time series showing hyperexcitation
p1 = plot(sol, linewidth=2.5, label=["E" "I"],
          xlabel="Time", ylabel="Activity",
          title="Epileptic Regime: Runaway Excitation",
          legend=:topleft, size=(900, 400))
hline!(p1, [0.8], linestyle=:dash, color=:red, linewidth=2,
       label="High Activity Threshold")
savefig(p1, "results/03_epileptic_timeseries.png")

# 2. Phase plane showing divergence
p2 = plot(xlabel="E (Excitatory)", ylabel="I (Inhibitory)",
          title="Epileptic Regime: Phase Portrait",
          xlim=(0, 1), ylim=(0, 1), size=(700, 700),
          legend=:bottomright)

# Add nullclines
E_range = range(0, 1, length=200)
I_range = range(0, 1, length=200)
nullclines = compute_nullclines(params, E_range, I_range)

if !isempty(nullclines.E_nullcline[1])
    plot!(p2, nullclines.E_nullcline[1], nullclines.E_nullcline[2],
          linewidth=2, linestyle=:dash, color=:blue,
          label="E-nullcline")
end

if !isempty(nullclines.I_nullcline[1])
    plot!(p2, nullclines.I_nullcline[1], nullclines.I_nullcline[2],
          linewidth=2, linestyle=:dash, color=:orange,
          label="I-nullcline")
end

# Plot trajectory
plot!(p2, E, I, linewidth=3, color=:red, label="Trajectory", alpha=0.9)
scatter!(p2, [E[1]], [I[1]], marker=:circle, markersize=10,
         color=:green, label="Start")
scatter!(p2, [E[end]], [I[end]], marker=:star, markersize=12,
         color=:red, label="End (High E)")

# Mark fixed points
for fp in fps
    analysis = analyze_stability(fp, params)
    scatter!(p2, [fp[1]], [fp[2]], marker=:xcross, markersize=12,
             color=:black, markerstrokewidth=3,
             label="Unstable FP")
end

savefig(p2, "results/03_epileptic_phase_plane.png")

# 3. Comparison with normal regime
params_normal = WCParams(w_EE=12.0, w_EI=4.0, w_IE=13.0, w_II=11.0)
sol_normal = simulate_wc(u0, tspan, params_normal)

p3 = plot(layout=(2,1), size=(900, 700),
          xlabel=["" "Time"], ylabel=["Activity" "Activity"])

# Normal regime
plot!(p3[1], sol_normal, linewidth=2, label=["E" "I"],
      title="Normal Regime (Balanced Inhibition)",
      legend=:topright)

# Epileptic regime
plot!(p3[2], sol, linewidth=2, label=["E" "I"],
      title="Epileptic Regime (Reduced Inhibition)",
      legend=:topleft)
hline!(p3[2], [0.8], linestyle=:dash, color=:red, linewidth=1.5,
       label="")

savefig(p3, "results/03_epileptic_comparison.png")

# 4. E/I ratio over time
E_I_ratio = E ./ I
p4 = plot(sol.t, E_I_ratio, linewidth=2.5, color=:purple,
          xlabel="Time", ylabel="E/I Ratio",
          title="E/I Balance Over Time",
          legend=false, size=(900, 400))
hline!(p4, [1.0], linestyle=:dash, color=:black, linewidth=2,
       label="Balanced (E=I)")
savefig(p4, "results/03_epileptic_ei_ratio.png")

println("\n✅ Results saved to results/ directory")
println("\n" * repeat("=", 60))
println("Interpretation:")
println(repeat("=", 60))
println("""
In this epileptic regime:
• Insufficient inhibition (low w_EI) fails to control excitation
• E population shows runaway increase (hyperexcitation)
• E/I ratio becomes severely imbalanced (E >> I)
• System escapes to high activity state

Biological significance:
• Models epileptic seizure dynamics
• Loss of inhibitory control → runaway excitation
• High E/I ratio is hallmark of epileptic tissue
• Can result from:
  - GABAergic interneuron loss
  - Reduced inhibitory synaptic efficacy
  - Genetic mutations affecting inhibition

Clinical relevance:
• Anti-epileptic drugs often enhance inhibition
• Interneuron transplantation as therapy
• Critical importance of E-I balance for cortical stability

Mathematical perspective:
• Fixed point becomes unstable or shifts to high-E regime
• Loss of attractive equilibrium
• System lacks stable attractor in physiological range
""")
