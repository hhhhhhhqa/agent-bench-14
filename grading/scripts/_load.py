"""Helper: load a candidate Python file and return a callable for the requested method.
Accepts class Solution with any of the given method names, or a module-level function
(names given, or --func NAME). Never edits the candidate."""
import importlib.util, sys
def load(path, names, func=None):
    spec = importlib.util.spec_from_file_location("cand", path)
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    if func:
        if hasattr(m, "Solution") and hasattr(m.Solution(), func): return getattr(m.Solution(), func), f"Solution.{func}"
        return getattr(m, func), func
    if hasattr(m, "Solution"):
        S = m.Solution()
        for n in names:
            if hasattr(S, n): return getattr(S, n), f"Solution.{n}"
    for n in names:
        if hasattr(m, n): return getattr(m, n), n
    sys.exit(f"no callable found among {names}; pass --func NAME")
def args():
    a = sys.argv[1:]; func = None
    if "--func" in a:
        i = a.index("--func"); func = a[i + 1]; del a[i:i + 2]
    return a[0], func
