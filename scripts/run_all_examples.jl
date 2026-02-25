"""
Run all examples sequentially and generate all visualizations.

This script runs all five example scripts in order, generating
all figures in the results/ directory.
"""

println(repeat("=", 70))
println(" Wilson-Cowan E-I Balance Model: Running All Examples")
println(repeat("=", 70))
println("\nThis will generate all visualizations in results/ directory")
println("Estimated time: 2-3 minutes\n")

examples = [
    ("01_normal_regime.jl", "Normal Balanced Regime"),
    ("02_oscillatory_regime.jl", "Oscillatory Regime (Limit Cycle)"),
    ("03_epileptic_regime.jl", "Epileptic Regime (Runaway Excitation)"),
    ("04_bifurcation_analysis.jl", "Bifurcation Analysis"),
    ("05_neuromodulation.jl", "Neuromodulation and External Drive")
]

for (i, (script, name)) in enumerate(examples)
    println("\n" * repeat("=", 70))
    println("[$i/$(length(examples))] Running: $name")
    println(repeat("=", 70))
    
    try
        include(script)
        println("\n✅ Completed: $name")
    catch e
        println("\n❌ Error in $name:")
        println(e)
    end
end

println("\n" * repeat("=", 70))
println(" All Examples Completed!")
println(repeat("=", 70))
println("\nGenerated figures are in: results/")
println("\nTo view results, check:")
println("  - README.md for detailed interpretation")
println("  - results/*.png for all visualizations")
println("\n🎉 Wilson-Cowan analysis complete!")
