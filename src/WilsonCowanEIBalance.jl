# Main module that includes all submodules
module WilsonCowanEIBalance

include("WilsonCowanModel.jl")
include("BifurcationAnalysis.jl")
include("Visualization.jl")

using .WilsonCowanModel
using .BifurcationAnalysis
using .Visualization

# Re-export main functions
export WCParams, sigmoid, wilson_cowan!, simulate_wc
export find_fixed_points, compute_jacobian, analyze_stability
export classify_fixed_point, compute_nullclines
export bifurcation_diagram, detect_hopf_bifurcation, parameter_continuation
export plot_timeseries, plot_phase_plane, plot_bifurcation_diagram
export plot_parameter_space, plot_nullclines

end # module
