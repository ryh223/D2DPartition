include("SpecPart/SpectralRefinement.jl")
using Main.SpectralRefinement
# SpectralRefinement.SpectralHmetisRefinement(hg = "benchmark/ISPD_benchmark/ibm02.hgr", pfile = "solutions_2way/ISPD_benchmark_solutions/hMetis/UBfactor_2/ibm02.hgr.k.2.UBfactor.2.seed.0", Nparts = 2, cycles = 2, hyperedges_threshold = 1200, ub = 2, nev = 2, refine_iters = 2, best_solns = 5)
# SpectralRefinement.SpectralHmetisRefinement(hg = "benchmark/ICCAD2022_benchmark/case1.hgr", pfile = "", Nparts = 2, cycles = 2, hyperedges_threshold = 200, ub = 2, nev = 2, refine_iters = 2, best_solns = 5)
SpectralRefinement.SpectralHmetisRefinement(hg = "benchmark/ICCAD2022_benchmark/demo.hgr", pfile = "", Nparts = 2, cycles = 2, hyperedges_threshold = 200, ub = 2, nev = 2, refine_iters = 2, best_solns = 5)