"""
Example 2: Oscillatory Regime (Limit Cycle)

Demonstrates oscillatory dynamics through Hopf bifurcation.
This can represent cortical rhythms or pathological oscillations.
"""

using Pkg
Pkg.activate(".")

using Plots
using Printf

include("../src/WilsonCowanEIBalance.jl")
using .WilsonCowanEIBalance

println(repeat("=", 60))
println("Example 2: Oscillatory Regime (Limit Cycle)")
println(repeat("=", 60))

# Parameters tuned for oscillatory behavior
# Reduced inhibition → unstable spiral → limit cycle
params = WCParams(
    w_EE=16.0,   # Increased recurrent excitation
    w_EI=12.0,   # Balanced inhibitory strength
    w_IE=15.0,   # Strong E→I
    w_II=3.0,    # Reduced recurrent inhibition
    P_E=0.5,     # Small external drive
    P_I=0.0
)

println("\n📍 Fixed Point Analysis:")
fps = find_fixed_points(params)
println("Number of fixed points: $(length(fps))")

for (i, fp) in enumerate(fps)
    println("\nFixed Point $i: E* = $(@sprintf("%.4f", fp[1])), I* = $(@sprintf("%.4f", fp[2]))")
    
    analysis = analyze_stability(fp, params)
    println("  Eigenvalues: $(analysis.eigenvalues)")
    println("  Real parts: $([real(λ) for λ in analysis.eigenvalues])")
    println("  Imaginary parts: $([imag(λ) for λ in analysis.eigenvalues])")
    println("  Stable: $(analysis.stable)")
    println("  Type: $(analysis.type)")
    
    # Check for oscillations
    if !analysis.stable && analysis.type == :unstable_spiral
        freq = abs(imag(analysis.eigenvalues[1])) / (2π)
        println("  ⚠️  UNSTABLE SPIRAL → Limit cycle oscillations expected")
        println("  Oscillation frequency: $(@sprintf("%.3f", freq)) Hz")
    end
end

# Simulate long-term dynamics
println("\n🔄 Simulating oscillatory dynamics...")
u0 = [0.3, 0.3]
tspan = (0.0, 100.0)
sol = simulate_wc(u0, tspan, params)

# Extract data
E = [u[1] for u in sol.u]
I = [u[2] for u in sol.u]

# Analyze oscillation properties
println("\n📊 Oscillation Analysis:")
n_points = length(E)
start_idx = max(1, n_points - 1000)
println("  Final E range: [$(@sprintf("%.4f", minimum(E[start_idx:end]))), $(@sprintf("%.4f", maximum(E[start_idx:end])))]")
println("  Final I range: [$(@sprintf("%.4f", minimum(I[start_idx:end]))), $(@sprintf("%.4f", maximum(I[start_idx:end])))]")
println("  Amplitude (E): $(@sprintf("%.4f", (maximum(E[start_idx:end]) - minimum(E[start_idx:end]))/2))")

# Create visualizations
println("\n📊 Creating visualizations...")

# 1. Time series showing oscillations
p1 = plot(sol, linewidth=2, label=["E" "I"],
          xlabel="Time", ylabel="Activity",
          title="Oscillatory Regime: Sustained Oscillations",
          legend=:topright, size=(900, 400))
savefig(p1, "results/02_oscillatory_timeseries.png")

# 2. Zoomed time series
t_zoom = sol.t .>= 50.0
p1_zoom = plot(sol.t[t_zoom], [E[t_zoom] I[t_zoom]],
               linewidth=2, label=["E" "I"],
               xlabel="Time", ylabel="Activity",
               title="Oscillatory Regime: Detail (last 50 time units)",
               legend=:topright, size=(900, 400))
savefig(p1_zoom, "results/02_oscillatory_timeseries_zoom.png")

# 3. Phase plane showing limit cycle
p2 = plot(xlabel="E (Excitatory)", ylabel="I (Inhibitory)",
          title="Oscillatory Regime: Limit Cycle",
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

# Plot trajectory (only last portion to show limit cycle)
t_start = findfirst(sol.t .>= 20.0)
plot!(p2, E[t_start:end], I[t_start:end],
      linewidth=2, color=:purple, label="Limit Cycle", alpha=0.8)
scatter!(p2, [E[t_start]], [I[t_start]], marker=:circle, markersize=8,
         color=:green, label="Start")

# Mark fixed point
for fp in fps
    scatter!(p2, [fp[1]], [fp[2]], marker=:xcross, markersize=12,
             color=:red, markerstrokewidth=3,
             label="Unstable Fixed Point")
end

savefig(p2, "results/02_oscillatory_phase_plane.png")

# 4. Multiple initial conditions showing attraction to limit cycle
p3 = plot(xlabel="E (Excitatory)", ylabel="I (Inhibitory)",
          title="Oscillatory Regime: Attraction to Limit Cycle",
          xlim=(0, 1), ylim=(0, 1), size=(700, 700),
          legend=:topright)

u0_list = [[0.1, 0.1], [0.3, 0.5], [0.6, 0.2], [0.8, 0.7]]
colors = [:purple, :green, :red, :brown]

for (i, u0) in enumerate(u0_list)
    sol_temp = simulate_wc(u0, (0.0, 80.0), params)
    E_temp = [u[1] for u in sol_temp.u]
    I_temp = [u[2] for u in sol_temp.u]
    
    plot!(p3, E_temp, I_temp, linewidth=1.5, color=colors[i],
          label="IC $i", alpha=0.6)
    scatter!(p3, [E_temp[1]], [I_temp[1]], marker=:circle,
             markersize=6, color=colors[i], label="")
end

# Add unstable fixed point
for fp in fps
    scatter!(p3, [fp[1]], [fp[2]], marker=:xcross, markersize=12,
             color=:red, markerstrokewidth=3,
             label="Unstable FP")
end

savefig(p3, "results/02_oscillatory_multiple_ic.png")

println("\n✅ Results saved to results/ directory")
println("\n" * repeat("=", 60))
println("Interpretation:")
println(repeat("=", 60))
println("""
In this oscillatory regime:
• The fixed point is an unstable spiral
• System exhibits sustained, periodic oscillations (limit cycle)
• All trajectories spiral outward then settle on limit cycle
• E and I populations oscillate out of phase

Biological significance:
• Can represent cortical rhythms (alpha, beta, gamma)
• May occur with reduced inhibition
• Related to Parkinsonian beta oscillations
• Pathological when oscillations are excessive or rigid

Mathematical nature:
• Supercritical Hopf bifurcation creates stable limit cycle
• Unstable spiral → stable periodic orbit
• Frequency determined by imaginary part of eigenvalues
""")
