# using Pkg
# Pkg.add(["CSV", "DataFrames"])

using CSV
using DataFrames
include("SpecPart/SpectralRefinement.jl")
using Main.SpectralRefinement

"""
    parse_log(log_content::String, max_iters::Int)

Parses the log output of a single run to extract cut values.
"""
function parse_log(log_content::String, max_iters::Int)
    results = Dict{String, Any}()

    # Parse hMetis hint cut
    hmetis_match = match(r"\[HINT\] CUT RECORDED IS (\d+)", log_content)
    results["hmetis_cut"] = hmetis_match !== nothing ? parse(Int, hmetis_match.captures[1]) : missing

    # Parse spectral iteration cuts
    for i in 1:max_iters
        key = "iteration$(i)_cut"
        # Regex to find the specific iteration's cut
        iter_match = match(Regex("\\[SPECTRAL ITERATION $i\\] MIN CUT FOUND :: (\\d+)"), log_content)
        results[key] = iter_match !== nothing ? parse(Int, iter_match.captures[1]) : missing
    end

    # Parse post tool cut
    post_tool_match = match(r"\[POST TOOL CUT\] CUT RECORDED IS (\d+)", log_content)
    results["posttool_cut"] = post_tool_match !== nothing ? parse(Int, post_tool_match.captures[1]) : missing

    return results
end

"""
    run_all_cases(output_csv::String)

Runs all test cases, captures their logs, parses the results, and writes to a CSV file.
"""
function run_all_cases(output_csv::String)
    benchmark_dir = "benchmark/ISPD_benchmark/"
    solution_dir = "solutions_2way/ISPD_benchmark_solutions/hMetis/UBfactor_2/"
    
    # Parameters for the refinement function
    params = (
        Nparts = 2,
        cycles = 2,
        hyperedges_threshold = 300,
        ub = 2,
        nev = 2,
        refine_iters = 2,
        best_solns = 5,
        seed = 0
    )

    all_results = []

    benchmark_files = filter(f -> endswith(f, ".hgr"), readdir(benchmark_dir))

    original_stdout = stdout
    for hg_file in benchmark_files
        case_name = first(split(hg_file, "."))
        println("Processing case: $case_name")

        hg_path = joinpath(benchmark_dir, hg_file)
        pfile_path = joinpath(solution_dir, "$(hg_file).k.$(params.Nparts).UBfactor.$(params.ub).seed.$(params.seed)")

        if !isfile(pfile_path)
            @warn "Partition file not found for $hg_file, skipping."
            continue
        end

        # Capture stdout to parse it
        rd, wr = redirect_stdout()
        
        final_cut, hmetis_cut = try
            SpectralRefinement.SpectralHmetisRefinement(
                hg = hg_path,
                pfile = pfile_path,
                Nparts = params.Nparts,
                cycles = params.cycles,
                hyperedges_threshold = params.hyperedges_threshold,
                ub = params.ub,
                nev = params.nev,
                refine_iters = params.refine_iters,
                best_solns = params.best_solns,
                seed = params.seed
            )
        catch e
            println(stderr, "ERROR processing $case_name: $e")
            redirect_stdout(original_stdout) # Restore stdout
            close(wr)
            close(rd)
            continue # Skip to the next file
        finally
            redirect_stdout(original_stdout) # Restore stdout
            close(wr)
        end

        # read the captured output
        log_content = read(rd, String)
        close(rd)

        # Parse the log
        parsed_data = parse_log(log_content, params.cycles)
        parsed_data["case"] = case_name
        parsed_data["final_cut"] = final_cut
        parsed_data["initial_hmetis_cut"] = hmetis_cut
        
        push!(all_results, parsed_data)
    end

    if isempty(all_results)
        println("No results to write.")
        return
    end

    # Convert results to DataFrame and write to CSV
    df = DataFrame(all_results)
    
    # Reorder columns for clarity
    ordered_cols = ["case", "initial_hmetis_cut", "hmetis_cut"]
    for i in 1:params.cycles
        push!(ordered_cols, "iteration$(i)_cut")
    end
    push!(ordered_cols, "posttool_cut")
    push!(ordered_cols, "final_cut")
    
    # Filter out columns that don't exist in the dataframe to avoid errors
    existing_cols = filter(c -> c in names(df), ordered_cols)
    
    CSV.write(output_csv, df[!, existing_cols])
    println("Results successfully written to $output_csv")
end

# To run the script:
run_all_cases("refinement_results.csv")