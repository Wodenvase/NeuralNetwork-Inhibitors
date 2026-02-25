"""
Example 4: Bifurcation Analysis

Demonstrates how system behavior changes as parameters vary.
Shows transition from stability → oscillations → instability.
"""

using Pkg
Pkg.activate(".")

using Plots
using Printf

include("../src/WilsonCowanEIBalance.jl")
using .WilsonCowanEIBalance

println(repeat("=", 60))
println("Example 4: Bifurcation Analysis")
println(repeat("=", 60))

# Base parameters
base_params = WCParams(
    w_EE=15.0,
    w_EI=8.0,    # Will vary this
    w_IE=15.0,
    w_II=3.0,
    P_E=0.3,
    P_I=0.0
)

println("\n🔍 Analyzing bifurcations in w_EI (inhibitory strength)...")
println("Sweeping w_EI from 2.0 to 15.0")

# Perform bifurcation analysis
w_EI_range = range(2.0, 15.0, length=150)
println("\n⏳ Computing bifurcation diagram (this may take a minute)...")

bifurc_data = bifurcation_diagram(:w_EI, w_EI_range, base_params)

# Detect critical transitions
hopf_indices = bifurc_data.hopf_bifurcations
if !isempty(hopf_indices)
    println("\n⭐ Hopf bifurcations detected at:")
    for idx in hopf_indices
        w_EI_critical = bifurc_data.param_values[idx]
        println("  w_EI ≈ $(@sprintf("%.3f", w_EI_critical))")
    end
else
    println("\n  No clear Hopf bifurcations detected in this range")
end

# Sample detailed analysis at key points
println("\n📊 Detailed analysis at key parameter values:")

w_EI_samples = [3.0, 6.0, 10.0, 14.0]
for w_EI in w_EI_samples
    params = WCParams(
        w_EE=base_params.w_EE,
        w_EI=w_EI,
        w_IE=base_params.w_IE,
        w_II=base_params.w_II,
        P_E=base_params.P_E,
        P_I=base_params.P_I,
        α=base_params.α,
        θ=base_params.θ,
        τ_E=base_params.τ_E,
        τ_I=base_params.τ_I
    )
    
    fps = find_fixed_points(params)
    if !isempty(fps)
        fp = fps[1]
        analysis = analyze_stability(fp, params)
        
        println("\nw_EI = $w_EI:")
        println("  Fixed point: E* = $(@sprintf("%.3f", fp[1])), I* = $(@sprintf("%.3f", fp[2]))")
        println("  Stable: $(analysis.stable)")
        println("  Type: $(analysis.type)")
        
        if !isreal(analysis.eigenvalues[1])
            freq = abs(imag(analysis.eigenvalues[1])) / (2π)
            println("  Oscillation freq: $(@sprintf("%.3f", freq)) Hz")
        end
    end
end

# Create visualizations
println("\n📊 Creating visualizations...")

# 1. Bifurcation diagram for E
p1 = plot_bifurcation_diagram(bifurc_data, "w_EI (Inhibitory Strength)",
                               component=:E)
plot!(p1, ylabel="E* (Excitatory Activity)")
savefig(p1, "results/04_bifurcation_E.png")

# 2. Bifurcation diagram for I
p2 = plot_bifurcation_diagram(bifurc_data, "w_EI (Inhibitory Strength)",
                               component=:I)
plot!(p2, ylabel="I* (Inhibitory Activity)")
savefig(p2, "results/04_bifurcation_I.png")

# 3. Example dynamics at different w_EI values
w_EI_examples = [3.0, 8.0, 13.0]
regime_names = ["High Excitation", "Oscillatory", "Stable"]
p3 = plot(layout=(3,1), size=(900, 900),
          xlabel=["" "" "Time"],
          ylabel=["Activity" "Activity" "Activity"])

for (i, (w_EI, name)) in enumerate(zip(w_EI_examples, regime_names))
    params = WCParams(
        w_EE=base_params.w_EE,
        w_EI=w_EI,
        w_IE=base_params.w_IE,
        w_II=base_params.w_II,
        P_E=base_params.P_E,
        P_I=base_params.P_I
    )
    
    sol = simulate_wc([0.3, 0.3], (0.0, 50.0), params)
    
    plot!(p3[i], sol, linewidth=2, label=["E" "I"],
          title="$name (w_EI = $w_EI)",
          legend=:topright)
end

savefig(p3, "results/04_bifurcation_regimes.png")

# 4. Eigenvalue trajectories as parameter varies
p4 = plot(xlabel="w_EI (Inhibitory Strength)",
          ylabel="Real Part of Eigenvalue",
          title="Stability Boundary",
          legend=:topright, size=(900, 500))

real_parts_1 = []
real_parts_2 = []
imag_parts_1 = []
valid_params = []

for (p_val, eigenvals_list) in zip(bifurc_data.param_values,
                                    bifurc_data.continuation_result.eigenvalues)
    if !isempty(eigenvals_list)
        eigenvals = eigenvals_list[1]
        push!(valid_params, p_val)
        push!(real_parts_1, real(eigenvals[1]))
        push!(real_parts_2, real(eigenvals[2]))
        push!(imag_parts_1, abs(imag(eigenvals[1])))
    end
end

plot!(p4, valid_params, real_parts_1, linewidth=2, label="λ₁ (real part)",
      color=:blue)
plot!(p4, valid_params, real_parts_2, linewidth=2, label="λ₂ (real part)",
      color=:red)
hline!(p4, [0.0], linestyle=:dash, color=:black, linewidth=2,
       label="Stability boundary")

# Shade unstable region
unstable_region = real_parts_1 .> 0
if any(unstable_region)
    # Create a shaded region for unstable area
    p4_bounds = extrema(real_parts_1)
    vspan!(p4, valid_params[unstable_region], fillalpha=0.1, fillcolor=:red, 
           label="Unstable region")
end

savefig(p4, "results/04_eigenvalue_trajectory.png")

# 5. 2D parameter space (w_EI vs w_EE)
println("\n🗺️  Creating 2D parameter space map...")
w_EI_range_2d = range(2.0, 12.0, length=40)
w_EE_range_2d = range(10.0, 20.0, length=40)

p5 = plot_parameter_space(w_EI_range_2d, w_EE_range_2d,
                          :w_EI, :w_EE, base_params)
plot!(p5, title="Parameter Space: Stability Regimes")
savefig(p5, "results/04_parameter_space_2d.png")

println("\n✅ Results saved to results/ directory")
println("\n" * repeat("=", 60))
println("Interpretation:")
println(repeat("=", 60))
println("""
Bifurcation analysis reveals:

1. Stability transitions:
   • High w_EI (strong inhibition) → stable fixed point
   • Moderate w_EI → oscillatory regime (Hopf bifurcation)
   • Low w_EI (weak inhibition) → unstable/epileptic

2. Hopf bifurcation:
   • Critical point where stability changes
   • Eigenvalues cross imaginary axis
   • Marks transition: stable ↔ oscillatory

3. Biological implications:
   • E-I balance is parametrically sensitive
   • Small changes in inhibition → qualitative state shifts
   • Explains why subtle GABAergic deficits cause pathology

4. Clinical relevance:
   • Drug effects can be modeled as parameter changes
   • Anticonvulsants increase effective w_EI
   • Dose-response curves map to bifurcation diagram

5. Mathematical insight:
   • System exhibits rich nonlinear dynamics
   • Multiple attractors possible
   • Bifurcations organize behavioral repertoire
""")
