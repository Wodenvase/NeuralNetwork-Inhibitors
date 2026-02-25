"""
    WilsonCowanModel

Core implementation of the Wilson-Cowan neural mass model for 
excitation-inhibition balance in cortical circuits.

Mathematical formulation:
    dE/dt = -E + S(w_EE*E - w_EI*I + P_E)
    dI/dt = -I + S(w_IE*E - w_II*I + P_I)

where S(x) = 1/(1 + exp(-α(x - θ))) is the sigmoid activation.
"""
module WilsonCowanModel

using DifferentialEquations
using ForwardDiff
using LinearAlgebra
using NLsolve
using Statistics

export WCParams, sigmoid, wilson_cowan!, simulate_wc, 
       find_fixed_points, compute_jacobian, analyze_stability,
       compute_nullclines, classify_fixed_point

"""
    WCParams

Parameters for the Wilson-Cowan model.

# Fields
- `w_EE::Float64`: Excitatory→Excitatory weight (recurrent excitation)
- `w_EI::Float64`: Inhibitory→Excitatory weight (inhibition of excitation)
- `w_IE::Float64`: Excitatory→Inhibitory weight (excitation of inhibition)
- `w_II::Float64`: Inhibitory→Inhibitory weight (recurrent inhibition)
- `P_E::Float64`: External input to excitatory population
- `P_I::Float64`: External input to inhibitory population
- `α::Float64`: Sigmoid steepness
- `θ::Float64`: Sigmoid threshold
- `τ_E::Float64`: Excitatory time constant
- `τ_I::Float64`: Inhibitory time constant
"""
struct WCParams
    w_EE::Float64
    w_EI::Float64
    w_IE::Float64
    w_II::Float64
    P_E::Float64
    P_I::Float64
    α::Float64
    θ::Float64
    τ_E::Float64
    τ_I::Float64
end

"""
    WCParams(; kwargs...)

Constructor with default parameters representing a balanced cortical circuit.
"""
function WCParams(;
    w_EE=12.0,
    w_EI=4.0,
    w_IE=13.0,
    w_II=11.0,
    P_E=0.0,
    P_I=0.0,
    α=1.2,
    θ=2.8,
    τ_E=1.0,
    τ_I=1.0
)
    WCParams(w_EE, w_EI, w_IE, w_II, P_E, P_I, α, θ, τ_E, τ_I)
end

"""
    sigmoid(x, α, θ)

Sigmoid activation function: S(x) = 1/(1 + exp(-α(x - θ)))
"""
sigmoid(x, α, θ) = 1.0 / (1.0 + exp(-α * (x - θ)))

"""
    wilson_cowan!(du, u, params, t)

In-place Wilson-Cowan dynamics for DifferentialEquations.jl
"""
function wilson_cowan!(du, u, params::WCParams, t)
    E, I = u
    
    # Input to excitatory population
    input_E = params.w_EE * E - params.w_EI * I + params.P_E
    
    # Input to inhibitory population
    input_I = params.w_IE * E - params.w_II * I + params.P_I
    
    # Dynamics
    du[1] = (-E + sigmoid(input_E, params.α, params.θ)) / params.τ_E
    du[2] = (-I + sigmoid(input_I, params.α, params.θ)) / params.τ_I
end

"""
    simulate_wc(u0, tspan, params::WCParams; kwargs...)

Simulate the Wilson-Cowan model.

# Arguments
- `u0`: Initial conditions [E(0), I(0)]
- `tspan`: Time span (t_start, t_end)
- `params`: Model parameters

# Returns
- `sol`: ODE solution object
"""
function simulate_wc(u0, tspan, params::WCParams; kwargs...)
    prob = ODEProblem(wilson_cowan!, u0, tspan, params)
    solve(prob, Tsit5(); kwargs...)
end

"""
    find_fixed_points(params::WCParams; n_initial=20, tol=1e-8)

Find fixed points of the Wilson-Cowan system using multiple initial conditions.

# Returns
- Vector of unique fixed points [E*, I*]
"""
function find_fixed_points(params::WCParams; n_initial=20, tol=1e-8)
    function residual!(F, u)
        E, I = u
        input_E = params.w_EE * E - params.w_EI * I + params.P_E
        input_I = params.w_IE * E - params.w_II * I + params.P_I
        
        F[1] = -E + sigmoid(input_E, params.α, params.θ)
        F[2] = -I + sigmoid(input_I, params.α, params.θ)
    end
    
    fixed_points = []
    
    # Try multiple initial conditions
    for _ in 1:n_initial
        u0 = rand(2)
        result = nlsolve(residual!, u0, autodiff=:forward)
        
        if converged(result)
            fp = result.zero
            # Check if this is a new fixed point
            is_new = true
            for existing_fp in fixed_points
                if norm(fp - existing_fp) < tol
                    is_new = false
                    break
                end
            end
            if is_new && all(fp .>= 0) && all(fp .<= 1)
                push!(fixed_points, fp)
            end
        end
    end
    
    return fixed_points
end

"""
    compute_jacobian(u, params::WCParams)

Compute the Jacobian matrix at point u = [E, I].
"""
function compute_jacobian(u, params::WCParams)
    function dynamics(u)
        E, I = u
        input_E = params.w_EE * E - params.w_EI * I + params.P_E
        input_I = params.w_IE * E - params.w_II * I + params.P_I
        
        dE = (-E + sigmoid(input_E, params.α, params.θ)) / params.τ_E
        dI = (-I + sigmoid(input_I, params.α, params.θ)) / params.τ_I
        
        return [dE, dI]
    end
    
    ForwardDiff.jacobian(dynamics, u)
end

"""
    analyze_stability(fixed_point, params::WCParams)

Analyze stability of a fixed point.

# Returns
Named tuple with:
- `eigenvalues`: Complex eigenvalues
- `stable`: Whether fixed point is stable
- `type`: Classification (stable_node, stable_spiral, unstable_spiral, saddle, etc.)
"""
function analyze_stability(fixed_point, params::WCParams)
    J = compute_jacobian(fixed_point, params)
    eigenvals = eigvals(J)
    
    # Stability: all real parts negative
    stable = all(real.(eigenvals) .< 0)
    
    # Classification
    if all(imag.(eigenvals) .== 0)
        if stable
            type = :stable_node
        else
            type = :unstable_node
        end
    else
        if stable
            type = :stable_spiral
        elseif all(real.(eigenvals) .> 0)
            type = :unstable_spiral
        else
            type = :saddle
        end
    end
    
    return (eigenvalues=eigenvals, stable=stable, type=type, jacobian=J)
end

"""
    classify_fixed_point(fixed_point, params::WCParams)

Detailed classification of fixed point behavior.
"""
function classify_fixed_point(fixed_point, params::WCParams)
    analysis = analyze_stability(fixed_point, params)
    
    λ1, λ2 = analysis.eigenvalues
    Re1, Re2 = real(λ1), real(λ2)
    Im1, Im2 = imag(λ1), imag(λ2)
    
    if abs(Im1) > 1e-10 && abs(Im2) > 1e-10
        # Complex eigenvalues
        if Re1 < -1e-10
            return "Stable Spiral (Damped Oscillations)"
        elseif Re1 > 1e-10
            return "Unstable Spiral (Growing Oscillations)"
        else
            return "Center (Neutral Oscillations)"
        end
    else
        # Real eigenvalues
        if Re1 < -1e-10 && Re2 < -1e-10
            return "Stable Node (Exponential Decay)"
        elseif Re1 > 1e-10 && Re2 > 1e-10
            return "Unstable Node (Exponential Growth)"
        else
            return "Saddle Point (Mixed Stability)"
        end
    end
end

"""
    compute_nullclines(params::WCParams, E_range, I_range)

Compute E-nullcline and I-nullcline for phase plane analysis.

# Returns
- `E_nullcline`: (E_values, I_values) where dE/dt = 0
- `I_nullcline`: (E_values, I_values) where dI/dt = 0
"""
function compute_nullclines(params::WCParams, E_range, I_range)
    # E-nullcline: E = S(w_EE*E - w_EI*I + P_E)
    E_nc_E = Float64[]
    E_nc_I = Float64[]
    
    for E in E_range
        # Solve for I: E = S(w_EE*E - w_EI*I + P_E)
        # => w_EE*E - w_EI*I + P_E = S^{-1}(E)
        # => I = (w_EE*E + P_E - S^{-1}(E)) / w_EI
        
        if E > 0 && E < 1
            # Inverse sigmoid
            inv_sig = -log(1/E - 1) / params.α + params.θ
            I = (params.w_EE * E + params.P_E - inv_sig) / params.w_EI
            
            if I >= I_range[1] && I <= I_range[end]
                push!(E_nc_E, E)
                push!(E_nc_I, I)
            end
        end
    end
    
    # I-nullcline: I = S(w_IE*E - w_II*I + P_I)
    I_nc_E = Float64[]
    I_nc_I = Float64[]
    
    for I in I_range
        # Solve for E: I = S(w_IE*E - w_II*I + P_I)
        # => E = (S^{-1}(I) + w_II*I - P_I) / w_IE
        
        if I > 0 && I < 1
            inv_sig = -log(1/I - 1) / params.α + params.θ
            E = (inv_sig + params.w_II * I - params.P_I) / params.w_IE
            
            if E >= E_range[1] && E <= E_range[end]
                push!(I_nc_E, E)
                push!(I_nc_I, I)
            end
        end
    end
    
    return (E_nullcline=(E_nc_E, E_nc_I), I_nullcline=(I_nc_E, I_nc_I))
end

end # module
