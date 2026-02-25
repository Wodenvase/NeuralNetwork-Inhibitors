"""
    Visualization

Plotting functions for Wilson-Cowan model analysis.
"""
module Visualization

using ..WilsonCowanModel
using Plots
using Printf

export plot_timeseries, plot_phase_plane, plot_bifurcation_diagram,
       plot_parameter_space, plot_nullclines

"""
    plot_timeseries(sol; title="", labels=["E" "I"])

Plot time series of E and I populations.
"""
function plot_timeseries(sol; title="Wilson-Cowan Dynamics", labels=["E" "I"])
    p = plot(sol, linewidth=2, label=labels,
             xlabel="Time", ylabel="Activity",
             title=title, legend=:topright,
             size=(800, 400))
    return p
end

"""
    plot_phase_plane(sol, params::WCParams; kwargs...)

Plot phase plane trajectory with nullclines and fixed points.
"""
function plot_phase_plane(sol, params::WCParams;
                          title="Phase Plane",
                          xlim=(0, 1), ylim=(0, 1),
                          show_nullclines=true,
                          show_fixed_points=true)
    
    # Extract trajectory
    E = [u[1] for u in sol.u]
    I = [u[2] for u in sol.u]
    
    # Create base plot
    p = plot(E, I, linewidth=2, label="Trajectory",
             xlabel="E (Excitatory)", ylabel="I (Inhibitory)",
             title=title, legend=:topright,
             xlim=xlim, ylim=ylim, size=(700, 700))
    
    # Add start and end points
    scatter!(p, [E[1]], [I[1]], marker=:circle, markersize=8,
             color=:green, label="Start")
    scatter!(p, [E[end]], [I[end]], marker=:star, markersize=10,
             color=:red, label="End")
    
    # Add nullclines
    if show_nullclines
        E_range = range(xlim[1], xlim[2], length=200)
        I_range = range(ylim[1], ylim[2], length=200)
        nullclines = compute_nullclines(params, E_range, I_range)
        
        if !isempty(nullclines.E_nullcline[1])
            plot!(p, nullclines.E_nullcline[1], nullclines.E_nullcline[2],
                  linewidth=2, linestyle=:dash, color=:blue,
                  label="E-nullcline (dE/dt=0)")
        end
        
        if !isempty(nullclines.I_nullcline[1])
            plot!(p, nullclines.I_nullcline[1], nullclines.I_nullcline[2],
                  linewidth=2, linestyle=:dash, color=:orange,
                  label="I-nullcline (dI/dt=0)")
        end
    end
    
    # Add fixed points
    if show_fixed_points
        fps = find_fixed_points(params)
        for fp in fps
            analysis = analyze_stability(fp, params)
            marker_shape = analysis.stable ? :circle : :xcross
            marker_color = analysis.stable ? :green : :red
            marker_label = analysis.stable ? "Stable FP" : "Unstable FP"
            
            scatter!(p, [fp[1]], [fp[2]], marker=marker_shape,
                     markersize=10, color=marker_color,
                     label=marker_label, markerstrokewidth=2)
        end
    end
    
    return p
end

"""
    plot_bifurcation_diagram(bifurcation_data, param_name::String)

Plot bifurcation diagram showing stable and unstable branches.
"""
function plot_bifurcation_diagram(bifurcation_data, param_name::String;
                                  component=:E)
    
    stable = bifurcation_data.stable_branches
    unstable = bifurcation_data.unstable_branches
    
    component_data_stable = component == :E ? stable.E : stable.I
    component_data_unstable = component == :E ? unstable.E : unstable.I
    component_label = component == :E ? "E (Excitatory)" : "I (Inhibitory)"
    
    p = scatter(stable.params, component_data_stable,
                marker=:circle, markersize=3, color=:blue,
                label="Stable", alpha=0.7,
                xlabel=param_name, ylabel=component_label,
                title="Bifurcation Diagram",
                legend=:topright, size=(900, 500))
    
    if !isempty(unstable.params)
        scatter!(p, unstable.params, component_data_unstable,
                 marker=:circle, markersize=3, color=:red,
                 label="Unstable", alpha=0.7)
    end
    
    # Mark Hopf bifurcations
    if !isempty(bifurcation_data.hopf_bifurcations)
        hopf_params = bifurcation_data.param_values[bifurcation_data.hopf_bifurcations]
        # Find corresponding E/I values
        hopf_vals = []
        for idx in bifurcation_data.hopf_bifurcations
            fps = bifurcation_data.continuation_result.fixed_points[idx]
            if !isempty(fps)
                val = component == :E ? fps[1][1] : fps[1][2]
                push!(hopf_vals, val)
            end
        end
        
        if !isempty(hopf_vals)
            scatter!(p, hopf_params, hopf_vals,
                     marker=:star, markersize=12, color=:gold,
                     label="Hopf Bifurcation", markerstrokewidth=2,
                     markerstrokecolor=:black)
        end
    end
    
    return p
end

"""
    plot_parameter_space(param1_range, param2_range, param1_name::Symbol,
                        param2_name::Symbol, base_params::WCParams)

Create 2D parameter space plot showing regions of stability/oscillations.
"""
function plot_parameter_space(param1_range, param2_range,
                              param1_name::Symbol, param2_name::Symbol,
                              base_params::WCParams)
    
    stability_matrix = zeros(length(param2_range), length(param1_range))
    
    for (i, p1) in enumerate(param1_range)
        for (j, p2) in enumerate(param2_range)
            params_dict = Dict(
                :w_EE => base_params.w_EE,
                :w_EI => base_params.w_EI,
                :w_IE => base_params.w_IE,
                :w_II => base_params.w_II,
                :P_E => base_params.P_E,
                :P_I => base_params.P_I,
                :α => base_params.α,
                :θ => base_params.θ,
                :τ_E => base_params.τ_E,
                :τ_I => base_params.τ_I
            )
            params_dict[param1_name] = p1
            params_dict[param2_name] = p2
            
            params = WCParams(;params_dict...)
            fps = find_fixed_points(params)
            
            if !isempty(fps)
                analysis = analyze_stability(fps[1], params)
                if analysis.stable
                    # Stable fixed point
                    stability_matrix[j, i] = 1
                elseif analysis.type == :unstable_spiral
                    # Oscillatory (unstable spiral → limit cycle)
                    stability_matrix[j, i] = 2
                else
                    # Unstable
                    stability_matrix[j, i] = 3
                end
            end
        end
    end
    
    p = heatmap(param1_range, param2_range, stability_matrix,
                xlabel=String(param1_name), ylabel=String(param2_name),
                title="Parameter Space Analysis",
                color=:viridis, colorbar_title="Regime",
                size=(800, 600))
    
    return p
end

"""
    plot_nullclines(params::WCParams; xlim=(0, 1), ylim=(0, 1))

Plot only nullclines and fixed points (no trajectory).
"""
function plot_nullclines(params::WCParams; xlim=(0, 1), ylim=(0, 1),
                        title="Nullcline Analysis")
    
    E_range = range(xlim[1], xlim[2], length=300)
    I_range = range(ylim[1], ylim[2], length=300)
    nullclines = compute_nullclines(params, E_range, I_range)
    
    p = plot(xlabel="E (Excitatory)", ylabel="I (Inhibitory)",
             title=title, legend=:topright,
             xlim=xlim, ylim=ylim, size=(700, 700))
    
    if !isempty(nullclines.E_nullcline[1])
        plot!(p, nullclines.E_nullcline[1], nullclines.E_nullcline[2],
              linewidth=3, color=:blue,
              label="E-nullcline (dE/dt=0)")
    end
    
    if !isempty(nullclines.I_nullcline[1])
        plot!(p, nullclines.I_nullcline[1], nullclines.I_nullcline[2],
              linewidth=3, color=:orange,
              label="I-nullcline (dI/dt=0)")
    end
    
    # Add fixed points
    fps = find_fixed_points(params)
    for fp in fps
        analysis = analyze_stability(fp, params)
        marker_shape = analysis.stable ? :circle : :xcross
        marker_color = analysis.stable ? :green : :red
        
        classification = classify_fixed_point(fp, params)
        
        scatter!(p, [fp[1]], [fp[2]], marker=marker_shape,
                 markersize=12, color=marker_color,
                 label="$(classification)", markerstrokewidth=3)
    end
    
    return p
end

end # module
