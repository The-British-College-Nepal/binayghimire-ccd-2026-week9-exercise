# ⚡ CCD Week 9 Interactive Lab: Serverless Calculator with AWS Lambda & API Gateway
**Cloud Computing Development (CRN 17561) · Level 6**  
**The British College Nepal (Leeds Beckett University) · Sudan Pudasaini**

```
Progress: [██████████████████] Step 3 of 3 (Final Step)
```

---

## 🚀 Step 3: Deploy to AWS Lambda & Expose via Amazon API Gateway

### 1. Create the Lambda Function
1. **AWS Console → Lambda → Create function** → **Author from scratch**.
2. **Function name:** `ccd-calculator-lambda` · **Runtime:** `Python 3.12`.
3. Paste `lambda_function.py` into the Code tab and click **Deploy**.
4. Test in the Lambda Console using the JSON from `events/get_query.json` and `events/post_body.json`.

### 2. Create Amazon API Gateway Routes
1. Open **AWS Console → API Gateway → Create API → HTTP API** (or REST API).
2. Add integration → **Lambda** → select `ccd-calculator-lambda`.
3. Configure routes:
   * `GET /calc`
   * `POST /calc`
   * `GET /{op}/{a}/{b}`
4. Deploy and copy your **Invoke URL**, then test live with `curl` or Postman:
   ```bash
   curl "https://<API_ID>.execute-api.<REGION>.amazonaws.com/calc?a=12&b=8&op=add"
   curl -X POST "https://<API_ID>.execute-api.<REGION>.amazonaws.com/calc" \
     -H "Content-Type: application/json" -d '{"a": 15, "b": 3, "op": "div"}'
   curl "https://<API_ID>.execute-api.<REGION>.amazonaws.com/mul/6/7"
   ```
5. **Clean up:** Delete the API Gateway API and the Lambda function when done.

### 3. Record Evidence & Push
1. Fill out every `TODO` in [`AWS_DEPLOYMENT.md`](AWS_DEPLOYMENT.md).
2. Commit and push to `main`:
   ```bash
   git add AWS_DEPLOYMENT.md
   git commit -m "docs(step3): add Week 9 AWS Lambda & API Gateway evidence"
   git push origin main
   ```
3. Pull `main` when Actions completes!
