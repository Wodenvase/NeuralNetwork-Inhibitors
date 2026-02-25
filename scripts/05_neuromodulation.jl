"""
Example 5: Neuromodulation and External Drive

Demonstrates how external inputs (e.g., sensory stimuli, neuromodulation)
affect cortical dynamics. Models effects similar to dopamine, attention, or
deep brain stimulation.
"""

using Pkg
Pkg.activate(".")

using Plots
using Printf

include("../src/WilsonCowanEIBalance.jl")
using .WilsonCowanEIBalance

println(repeat("=", 60))
println("Example 5: Neuromodulation and External Drive")
println(repeat("=", 60))

# Base parameters (balanced regime)
base_params = WCParams(
    w_EE=12.0,
    w_EI=4.0,
    w_IE=13.0,
    w_II=11.0,
    P_E=0.0,  # Will vary this
    P_I=0.0
)

println("\n📊 Analyzing effect of external drive P_E...")

# Analyze across different input levels
P_E_values = [0.0, 0.5, 1.0, 1.5, 2.0]

println("\nFixed point analysis across input levels:")
for P_E in P_E_values
    params = WCParams(
        w_EE=base_params.w_EE,
        w_EI=base_params.w_EI,
        w_IE=base_params.w_IE,
        w_II=base_params.w_II,
        P_E=P_E,
        P_I=base_params.P_I
    )
    
    fps = find_fixed_points(params)
    if !isempty(fps)
        fp = fps[1]
        analysis = analyze_stability(fp, params)
        
        println("\nP_E = $P_E:")
        println("  E* = $(@sprintf("%.4f", fp[1])), I* = $(@sprintf("%.4f", fp[2]))")
        println("  Stable: $(analysis.stable)")
        println("  Type: $(analysis.type)")
    end
end

# Create visualizations
println("\n📊 Creating visualizations...")

# 1. Time series for different input levels
p1 = plot(layout=(3,2), size=(1200, 900),
          xlabel=["" "" "" "" "Time" "Time"],
          ylabel=["Activity" "Activity" "Activity" "Activity" "Activity" "Activity"])

P_E_viz = [0.0, 0.5, 1.0, 1.5, 2.0, 2.5]
u0 = [0.2, 0.2]
tspan = (0.0, 50.0)

for (i, P_E) in enumerate(P_E_viz)
    params = WCParams(
        w_EE=base_params.w_EE,
        w_EI=base_params.w_EI,
        w_IE=base_params.w_IE,
        w_II=base_params.w_II,
        P_E=P_E,
        P_I=base_params.P_I
    )
    
    sol = simulate_wc(u0, tspan, params)
    
    plot!(p1[i], sol, linewidth=2, label=["E" "I"],
          title="P_E = $P_E", legend=:topright)
end

savefig(p1, "results/05_neuromodulation_timeseries.png")

# 2. Input-output relationship (stimulus-response curve)
println("\n📈 Computing input-output curve...")
P_E_range = range(0.0, 3.0, length=50)
E_steady = Float64[]
I_steady = Float64[]
valid_P_E = Float64[]

for P_E in P_E_range
    params = WCParams(
        w_EE=base_params.w_EE,
        w_EI=base_params.w_EI,
        w_IE=base_params.w_IE,
        w_II=base_params.w_II,
        P_E=P_E,
        P_I=base_params.P_I
    )
    
    fps = find_fixed_points(params)
    if !isempty(fps)
        fp = fps[1]
        push!(valid_P_E, P_E)
        push!(E_steady, fp[1])
        push!(I_steady, fp[2])
    end
end

p2 = plot(valid_P_E, [E_steady I_steady],
          linewidth=3, label=["E response" "I response"],
          xlabel="External Input (P_E)",
          ylabel="Steady-State Activity",
          title="Input-Output Relationship",
          legend=:topleft, size=(800, 500))
savefig(p2, "results/05_input_output_curve.png")

# 3. Phase plane shift with input
p3 = plot(layout=(2,2), size=(1200, 1000))

P_E_phase = [0.0, 0.5, 1.5, 2.5]
colors = [:blue, :green, :orange, :red]

for (i, (P_E, color)) in enumerate(zip(P_E_phase, colors))
    params = WCParams(
        w_EE=base_params.w_EE,
        w_EI=base_params.w_EI,
        w_IE=base_params.w_IE,
        w_II=base_params.w_II,
        P_E=P_E,
        P_I=base_params.P_I
    )
    
    sol = simulate_wc([0.2, 0.2], (0.0, 50.0), params)
    E = [u[1] for u in sol.u]
    I = [u[2] for u in sol.u]
    
    plot!(p3[i], E, I, linewidth=2, color=color,
          xlabel="E", ylabel="I",
          title="P_E = $P_E", legend=false,
          xlim=(0, 1), ylim=(0, 1))
    
    # Add nullclines
    E_range = range(0, 1, length=150)
    I_range = range(0, 1, length=150)
    nullclines = compute_nullclines(params, E_range, I_range)
    
    if !isempty(nullclines.E_nullcline[1])
        plot!(p3[i], nullclines.E_nullcline[1], nullclines.E_nullcline[2],
              linewidth=1.5, linestyle=:dash, color=:blue, alpha=0.6)
    end
    
    if !isempty(nullclines.I_nullcline[1])
        plot!(p3[i], nullclines.I_nullcline[1], nullclines.I_nullcline[2],
              linewidth=1.5, linestyle=:dash, color=:orange, alpha=0.6)
    end
    
    # Mark fixed point
    fps = find_fixed_points(params)
    if !isempty(fps)
        scatter!(p3[i], [fps[1][1]], [fps[1][2]],
                 marker=:star, markersize=10, color=:gold,
                 markerstrokewidth=2, markerstrokecolor=:black)
    end
end

savefig(p3, "results/05_phase_plane_shift.png")

# 4. Bifurcation diagram with P_E as parameter
println("\n📉 Computing bifurcation diagram for P_E...")
bifurc_data = bifurcation_diagram(:P_E, range(0.0, 3.5, length=100), base_params)

p4 = plot_bifurcation_diagram(bifurc_data, "P_E (External Input)", component=:E)
savefig(p4, "results/05_bifurcation_P_E.png")

# 5. Gain modulation analysis
println("\n📊 Analyzing gain modulation...")

# Compute gain (slope of input-output curve)
gains_E = diff(E_steady) ./ diff(valid_P_E)
gains_I = diff(I_steady) ./ diff(valid_P_E)

p5 = plot(valid_P_E[1:end-1], [gains_E gains_I],
          linewidth=3, label=["E gain" "I gain"],
          xlabel="Input Level (P_E)",
          ylabel="Gain (dActivity/dInput)",
          title="Network Gain Modulation",
          legend=:topright, size=(800, 500))
hline!(p5, [0], linestyle=:dash, color=:black, linewidth=1, label="")
savefig(p5, "results/05_gain_modulation.png")

# 6. Dynamic response to pulse input
println("\n⚡ Simulating pulse input response...")

# Define time-varying input
function pulse_input(t)
    if 10.0 <= t < 20.0
        return 1.5  # Pulse on
    else
        return 0.0  # Pulse off
    end
end

# Create ODE with time-varying input
function wc_with_pulse!(du, u, p, t)
    params = p
    E, I = u
    
    P_E_t = pulse_input(t)
    
    input_E = params.w_EE * E - params.w_EI * I + P_E_t
    input_I = params.w_IE * E - params.w_II * I + params.P_I
    
    du[1] = (-E + sigmoid(input_E, params.α, params.θ)) / params.τ_E
    du[2] = (-I + sigmoid(input_I, params.α, params.θ)) / params.τ_I
end

using DifferentialEquations
prob = ODEProblem(wc_with_pulse!, [0.2, 0.2], (0.0, 40.0), base_params)
sol_pulse = solve(prob, Tsit5())

p6 = plot(layout=(2,1), size=(900, 700))

# Top: Activity
plot!(p6[1], sol_pulse, linewidth=2, label=["E" "I"],
      ylabel="Activity", title="Response to Pulse Input",
      legend=:topright)

# Bottom: Input
input_times = range(0, 40, length=400)
input_values = pulse_input.(input_times)
plot!(p6[2], input_times, input_values, linewidth=2, color=:black,
      xlabel="Time", ylabel="Input (P_E)",
      title="External Input", legend=false, fillrange=0, fillalpha=0.3)

savefig(p6, "results/05_pulse_response.png")

println("\n✅ Results saved to results/ directory")
println("\n" * repeat("=", 60))
println("Interpretation:")
println(repeat("=", 60))
println("""
Neuromodulation effects:

1. Input-output relationship:
   • Increasing P_E shifts activity to higher states
   • Approximately sigmoidal response curve
   • Both E and I increase with input (E-I coupling)

2. Phase plane shifts:
   • External input shifts nullclines
   • Fixed point moves to higher E-I activity
   • Geometry of phase space changes with modulation

3. Gain modulation:
   • Network gain varies with operating point
   • Highest gain at intermediate activity levels
   • Reflects nonlinear (sigmoid) dynamics

4. Dynamic response:
   • Transient adaptation to input changes
   • System tracks input but with temporal filtering
   • Return to baseline after stimulus offset

Biological interpretation:

Dopamine/Neuromodulation:
   • P_E models neuromodulatory drive (dopamine, ACh)
   • Shifts network operating point
   • Affects cortical excitability and responsiveness

Attention:
   • Attentional modulation ≈ increased P_E
   • Enhances responsiveness to stimuli
   • Changes gain of sensory processing

Deep Brain Stimulation:
   • Chronic P_E increase models DBS effects
   • Can shift pathological states
   • Parameter tuning = "dose" adjustment

Clinical applications:
   • Medication effects as P_E modulation
   • Predicting optimal stimulation parameters
   • Understanding dose-dependent therapeutic effects
""")
