"""
    BifurcationAnalysis

Tools for bifurcation analysis of the Wilson-Cowan model.
Includes parameter continuation and detection of critical transitions.
"""
module BifurcationAnalysis

using ..WilsonCowanModel
using LinearAlgebra
using Printf

export bifurcation_diagram, detect_hopf_bifurcation, parameter_continuation

"""
    parameter_continuation(param_name::Symbol, param_range, base_params::WCParams)

Perform parameter continuation to track fixed points and their stability.

# Arguments
- `param_name`: Name of parameter to vary (:w_EI, :P_E, etc.)
- `param_range`: Range of parameter values
- `base_params`: Base parameter set

# Returns
Named tuple with parameter values, fixed points, stability, and eigenvalues
"""
function parameter_continuation(param_name::Symbol, param_range, base_params::WCParams)
    param_values = Float64[]
    fixed_points_list = Vector{Vector{Float64}}[]
    stable_list = Vector{Bool}[]
    eigenvalues_list = Vector{Vector{ComplexF64}}[]
    
    for param_val in param_range
        # Create new parameter set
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
        params_dict[param_name] = param_val
        
        params = WCParams(;params_dict...)
        
        # Find fixed points
        fps = find_fixed_points(params)
        
        if !isempty(fps)
            push!(param_values, param_val)
            push!(fixed_points_list, fps)
            
            # Analyze stability for each fixed point
            stabilities = Bool[]
            eigenvals = Vector{ComplexF64}[]
            
            for fp in fps
                analysis = analyze_stability(fp, params)
                push!(stabilities, analysis.stable)
                push!(eigenvals, analysis.eigenvalues)
            end
            
            push!(stable_list, stabilities)
            push!(eigenvalues_list, eigenvals)
        end
    end
    
    return (
        param_values=param_values,
        fixed_points=fixed_points_list,
        stable=stable_list,
        eigenvalues=eigenvalues_list
    )
end

"""
    detect_hopf_bifurcation(continuation_result)

Detect Hopf bifurcations in parameter continuation results.

A Hopf bifurcation occurs when:
1. A pair of complex conjugate eigenvalues crosses the imaginary axis
2. Re(λ) = 0 and Im(λ) ≠ 0

# Returns
Vector of indices where Hopf bifurcations occur
"""
function detect_hopf_bifurcation(continuation_result)
    hopf_indices = Int[]
    
    for i in 2:length(continuation_result.param_values)
        for (fp_idx, (eigenvals_prev, eigenvals_curr)) in enumerate(
            zip(continuation_result.eigenvalues[i-1], continuation_result.eigenvalues[i])
        )
            # Check for sign change in real part
            for (λ_prev, λ_curr) in zip(eigenvals_prev, eigenvals_curr)
                if real(λ_prev) < 0 && real(λ_curr) > 0 && abs(imag(λ_curr)) > 1e-6
                    push!(hopf_indices, i)
                    break
                end
            end
        end
    end
    
    return unique(hopf_indices)
end

"""
    bifurcation_diagram(param_name::Symbol, param_range, base_params::WCParams)

Generate complete bifurcation diagram data including critical transitions.
"""
function bifurcation_diagram(param_name::Symbol, param_range, base_params::WCParams)
    result = parameter_continuation(param_name, param_range, base_params)
    hopf_points = detect_hopf_bifurcation(result)
    
    # Organize data for plotting
    stable_E = Float64[]
    stable_I = Float64[]
    stable_params = Float64[]
    
    unstable_E = Float64[]
    unstable_I = Float64[]
    unstable_params = Float64[]
    
    for (i, (p_val, fps, stabilities)) in enumerate(
        zip(result.param_values, result.fixed_points, result.stable)
    )
        for (fp, stable) in zip(fps, stabilities)
            if stable
                push!(stable_E, fp[1])
                push!(stable_I, fp[2])
                push!(stable_params, p_val)
            else
                push!(unstable_E, fp[1])
                push!(unstable_I, fp[2])
                push!(unstable_params, p_val)
            end
        end
    end
    
    return (
        stable_branches=(params=stable_params, E=stable_E, I=stable_I),
        unstable_branches=(params=unstable_params, E=unstable_E, I=unstable_I),
        hopf_bifurcations=hopf_points,
        param_values=result.param_values,
        continuation_result=result
    )
end

end # module
