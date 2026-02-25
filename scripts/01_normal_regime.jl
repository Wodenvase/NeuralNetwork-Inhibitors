"""
Example 1: Normal Balanced Regime

Demonstrates stable fixed point behavior with balanced E-I dynamics.
This represents healthy cortical activity.
"""

using Pkg
Pkg.activate(".")

using Plots
using Printf

# Load our model
include("../src/WilsonCowanEIBalance.jl")
using .WilsonCowanEIBalance

# Set up default balanced parameters
params = WCParams(
    w_EE=12.0,   # Moderate recurrent excitation
    w_EI=4.0,    # Strong inhibitory control
    w_IE=13.0,   # Strong E→I coupling
    w_II=11.0,   # Moderate recurrent inhibition
    P_E=0.0,     # No external input
    P_I=0.0
)

println(repeat("=", 60))
println("Example 1: Normal Balanced Cortical Regime")
println(repeat("=", 60))

# Find and analyze fixed points
println("\n📍 Fixed Point Analysis:")
fps = find_fixed_points(params)
println("Number of fixed points found: $(length(fps))")

for (i, fp) in enumerate(fps)
    println("\nFixed Point $i: E* = $(@sprintf("%.4f", fp[1])), I* = $(@sprintf("%.4f", fp[2]))")
    
    analysis = analyze_stability(fp, params)
    println("  Eigenvalues: $(analysis.eigenvalues)")
    println("  Real parts: $([real(λ) for λ in analysis.eigenvalues])")
    println("  Imaginary parts: $([imag(λ) for λ in analysis.eigenvalues])")
    println("  Stable: $(analysis.stable)")
    println("  Type: $(analysis.type)")
    println("  Classification: $(classify_fixed_point(fp, params))")
end

# Simulate dynamics from multiple initial conditions
println("\n🔄 Simulating dynamics...")
u0_list = [
    [0.1, 0.1],
    [0.3, 0.5],
    [0.6, 0.2],
    [0.8, 0.7]
]

tspan = (0.0, 50.0)
solutions = [simulate_wc(u0, tspan, params) for u0 in u0_list]

# Create visualizations
println("\n📊 Creating visualizations...")

# 1. Time series plot
p1 = plot(solutions[1], linewidth=2, label=["E" "I"],
          xlabel="Time", ylabel="Activity",
          title="Normal Regime: Time Series",
          legend=:topright, size=(800, 400))
savefig(p1, "results/01_normal_timeseries.png")

# 2. Phase plane with multiple trajectories
p2 = plot(xlabel="E (Excitatory)", ylabel="I (Inhibitory)",
          title="Normal Regime: Phase Plane",
          xlim=(0, 1), ylim=(0, 1), size=(700, 700),
          legend=:topright)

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

# Add trajectories
colors = [:purple, :green, :red, :brown]
for (i, sol) in enumerate(solutions)
    E = [u[1] for u in sol.u]
    I = [u[2] for u in sol.u]
    plot!(p2, E, I, linewidth=1.5, color=colors[i],
          label="Trajectory $i", alpha=0.7)
    scatter!(p2, [E[1]], [I[1]], marker=:circle, markersize=6,
             color=colors[i], label="")
end

# Add fixed point
for fp in fps
    analysis = analyze_stability(fp, params)
    scatter!(p2, [fp[1]], [fp[2]], marker=:star, markersize=15,
             color=:gold, markerstrokewidth=2, markerstrokecolor=:black,
             label="Stable Fixed Point")
end

savefig(p2, "results/01_normal_phase_plane.png")

# 3. Detailed nullcline plot
p3 = plot_nullclines(params, title="Normal Regime: Nullcline Analysis")
savefig(p3, "results/01_normal_nullclines.png")

println("\n✅ Results saved to results/ directory")
println("\n" * repeat("=", 60))
println("Interpretation:")
println(repeat("=", 60))
println("""
In this balanced regime:
• The system has a single stable fixed point (attractor)
• All trajectories converge to this equilibrium
• E and I populations reach steady state activity
• This represents healthy, stable cortical dynamics
• Small perturbations decay back to equilibrium

Biological significance:
• Balanced E-I ratio maintains cortical stability
• No pathological oscillations or runaway excitation
• Represents normal resting state or tonic activity
""")
