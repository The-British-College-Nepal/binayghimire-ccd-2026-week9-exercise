# Ensures the repository root is on sys.path when tests are run with the
# bare `pytest` command (as in GitHub Actions), so that
# `from lambda_function import ...` in tests/ resolves to ./lambda_function.py.
# Running `python -m pytest` locally masks this because it adds the current
# working directory to sys.path automatically.
