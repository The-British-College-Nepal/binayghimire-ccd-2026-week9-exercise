# ⚡ CCD Week 9 Interactive Lab: Serverless Calculator with AWS Lambda & API Gateway
**Cloud Computing Development (CRN 17561) · Level 6**  
**The British College Nepal (Leeds Beckett University) · Sudan Pudasaini**

```
Progress: [████████████░░░░░░] Step 2 of 3 (In Progress)
```

---

## 🎉 Step 1 Complete! Now Implement the API Gateway `lambda_handler`

---

## 📝 Step 2: Parse API Gateway Events (`GET` Query, `POST` JSON, `GET` Path)

1. Pull `main` and create your Step 2 branch:
   ```bash
   git pull origin main
   git checkout -b feature/step2-api-gateway
   ```
2. Inspect the 3 sample payloads in [`events/`](events/): `get_query.json`, `post_body.json`, and `get_path.json`.
3. Update `lambda_handler(event, context)` in [`lambda_function.py`](lambda_function.py) so it:
   * Extracts `a`, `b`, and `op` from `event.get("queryStringParameters")`, OR `json.loads(event["body"])` (when `body` is present), OR `event.get("pathParameters")`.
   * Converts `a` and `b` to `float` and calls `calculate(a, b, op)`.
   * Returns `{"statusCode": 200, "headers": {"Content-Type": "application/json"}, "body": json.dumps({"a": a, "b": b, "op": op, "result": result})}`.
   * Returns `statusCode: 400` with `{"error": "..."}` JSON on missing parameters, non-numeric values, or `ValueError`.
4. **Run the full test suite:**
   ```bash
   pytest
   ```
5. **Commit, Merge to `main` & Push:**
   ```bash
   git add lambda_function.py
   git commit -m "feat(step2): implement API Gateway proxy handler in Lambda"
   git checkout main
   git merge feature/step2-api-gateway
   git push origin main
   ```
6. Pull `main` after Actions passes to unlock **Step 3 (AWS Lambda + API Gateway)**!
