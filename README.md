# ⚡ CCD Week 9 Interactive Lab: Serverless Calculator with AWS Lambda & API Gateway
**Cloud Computing Development (CRN 17561) · Level 6**  
**The British College Nepal (Leeds Beckett University) · Sudan Pudasaini**

```
Progress: [██████░░░░░░░░░░░░] Step 1 of 3 (In Progress)
```

---

> [!IMPORTANT]
> ### 🏷️ Repository Creation & Naming Convention
> 1. Click **"Use this template"** ➡️ **"Create a new repository"**.
> 2. **Owner:** **`The-British-College-Nepal`** (or your own GitHub account).
> 3. **Repository Name:**
>    ```text
>    <your-name>-ccd-2026-week9-exercise
>    ```
> 4. **Visibility:** **Public** → click **"Create repository"**, then clone:
>    ```bash
>    git clone https://github.com/The-British-College-Nepal/<your-name>-ccd-2026-week9-exercise.git
>    cd <your-name>-ccd-2026-week9-exercise
>    ```

---

## 🎯 Lab Overview
In this **FaaS (Function-as-a-Service)** lab, you will build a pure-Python **AWS Lambda** calculator function, handle **Amazon API Gateway** `GET` (query & path params) and `POST` (JSON body) events, and deploy it live on AWS with zero servers to manage.

---

## 📝 Step 1: Implement Core Serverless Calculator Logic

1. Run `./start_exercise.sh` (or create branch `feature/step1-lambda-logic`).
2. Open [`lambda_function.py`](lambda_function.py) and implement `calculate(a: float, b: float, op: str) -> float`:
   * `"add"` → `a + b`
   * `"sub"` or `"subtract"` → `a - b`
   * `"mul"` or `"multiply"` → `a * b`
   * `"div"` or `"divide"` → `a / b` (raise `ValueError("Cannot divide by zero")` when `b == 0`)
   * Any other `op` → raise `ValueError(f"Unsupported operation: {op}")`
3. **Test locally with `pytest`:**
   ```bash
   pytest tests/test_step1_operations.py
   ```
4. **Commit, Merge to `main` & Push:**
   ```bash
   git add lambda_function.py
   git commit -m "feat(step1): implement Lambda calculate() arithmetic operations"
   git checkout main
   git merge feature/step1-lambda-logic
   git push origin main
   ```
5. Pull `main` after Actions passes to unlock **Step 2**!
