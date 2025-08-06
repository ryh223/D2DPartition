function calculate_clique_graph_cut(HG::Hypergraph, hyperedges_pair_list::Array{Int}, pvec::Vector{Int})
    clique_graph_cut = 0.0

    for (i, hyperedge_pair) in enumerate(eachrow(hyperedges_pair_list))
        start_idx = hyperedge_pair[1]
        end_idx   = hyperedge_pair[2]
        nodesId   = HG.hedges[start_idx:end_idx]
        nodesNum  = end_idx - start_idx + 1

        num_nodes_in_part0 = count(nodeId -> pvec[nodeId] == 0, nodesId)
        num_nodes_in_part1 = nodesNum - num_nodes_in_part0

        if nodesNum > 1
            edge_weight = HG.hwts[i] / (nodesNum - 1)
            clique_graph_cut += edge_weight * num_nodes_in_part0 * num_nodes_in_part1
        end
    end

    return clique_graph_cut
end

