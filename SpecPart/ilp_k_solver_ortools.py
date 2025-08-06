import argparse
from ortools.linear_solver import pywraplp

# Argument parsing
argparser = argparse.ArgumentParser()
argparser.add_argument("hgr")
argparser.add_argument("num_parts", type=int)
argparser.add_argument("ub_factor", type=float)
args = argparser.parse_args()

path_hgr = args.hgr
num_parts = args.num_parts
ub_factor = args.ub_factor / 100

# Read hypergraph
with open(path_hgr, "r") as f:
    for idx_line, line in enumerate(f):
        words = list(map(int, line.strip().split()))
        if idx_line == 0:
            nE, nV = words[:2]
            mode = 0 if len(words) == 2 else words[2]
            q, r = divmod(mode, 10)
            is_e_weighted = (r == 1)
            is_v_weighted = (q == 1)
            wvs = [1.0] * nV
            wes = [1.0] * nE
            es = []
            continue
        if idx_line < (nE + 1):
            eIdx = idx_line - 1
            if is_e_weighted:
                wes[eIdx] = words[0]
                e = words[1:]
            else:
                e = words
            e = [v - 1 for v in e]  # 1-based to 0-based
            es.append(e)
            continue
        vIdx = idx_line - (nE + 1)
        wvs[vIdx] = words[0]

# Create solver
solver = pywraplp.Solver.CreateSolver('SCIP')
if solver is None:
    raise RuntimeError("SCIP solver not available")

# Create variables
X = [[solver.BoolVar(f"X_{v}_{i}") for i in range(num_parts)] for v in range(nV)]
Y = [[solver.BoolVar(f"Y_{e}_{i}") for i in range(num_parts)] for e in range(nE)]

W = sum(wvs)
Wmin = W * (1 / num_parts - ub_factor)
Wmax = W * (1 / num_parts + ub_factor)

# Balance constraints
for i in range(num_parts):
    sumwx = solver.Sum(wvs[v] * X[v][i] for v in range(nV))
    solver.Add(sumwx >= Wmin)
    solver.Add(sumwx <= Wmax)

# Each vertex assigned to one partition
for v in range(nV):
    solver.Add(solver.Sum(X[v][i] for i in range(num_parts)) == 1)

# Edge existence constraints
for i in range(num_parts):
    for eIdx, e in enumerate(es):
        for v in e:
            solver.Add(Y[eIdx][i] <= X[v][i])

# Objective: minimize sum of edge weights where edge appears in any partition
objective = solver.Sum(-wes[eIdx] * Y[eIdx][i]
                       for i in range(num_parts)
                       for eIdx in range(nE))
solver.Minimize(objective)

# Solve
status = solver.Solve()
if status != pywraplp.Solver.OPTIMAL:
    raise RuntimeError("No optimal solution found.")

# Extract solution
phi = [-1] * nV
for v in range(nV):
    for i in range(num_parts):
        if X[v][i].solution_value() > 0.5:
            phi[v] = i
            break

# Write solution
path_sol = f"{path_hgr}.part.{num_parts}"
with open(path_sol, "w") as f:
    for v in phi:
        f.write(f"{v}\n")
