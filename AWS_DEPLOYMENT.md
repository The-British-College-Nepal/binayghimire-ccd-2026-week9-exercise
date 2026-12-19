# Week 9 AWS Lambda & API Gateway Deployment Evidence

Evidence for deploying `lambda_function.py` to **AWS Lambda (Python 3.12)**, exposing it through **Amazon API Gateway (HTTP API)**, testing it live, and deleting both services afterwards.

- **Student Name:** Binay Ghimire
- **Student ID:** c7576087
- **AWS Region:** ap-southeast-2
- **Lambda Function Name:** ccd-calculator-lambda
- **API Gateway Invoke URL:** https://0717yfoii2.execute-api.ap-southeast-2.amazonaws.com
- **Cleanup Confirmed (API Gateway & Lambda Deleted):** Yes

Note on the invoke URL: an HTTP API with the `$default` stage serves requests at the API endpoint root, so this URL has no stage suffix such as `/prod`.

## Reflection & Observations

### 1. Sample live requests and responses

```bash
curl "https://0717yfoii2.execute-api.ap-southeast-2.amazonaws.com/calc?a=12&b=8&op=add"
# {"a": 12.0, "b": 8.0, "op": "add", "result": 20.0}   (HTTP 200)

curl -X POST "https://0717yfoii2.execute-api.ap-southeast-2.amazonaws.com/calc" \
  -H "Content-Type: application/json" -d '{"a": 15, "b": 3, "op": "div"}'
# {"a": 15.0, "b": 3.0, "op": "div", "result": 5.0}    (HTTP 200)

curl "https://0717yfoii2.execute-api.ap-southeast-2.amazonaws.com/mul/6/7"
# {"a": 6.0, "b": 7.0, "op": "mul", "result": 42.0}    (HTTP 200)

curl "https://0717yfoii2.execute-api.ap-southeast-2.amazonaws.com/calc?a=10&b=0&op=div"
# {"error": "Cannot divide by zero"}                  (HTTP 400)
```

The first request after deployment could return a transient 404 for a minute or so while the new role, function, stage deployment, and routes finished propagating; repeating the same calls then returned the responses above consistently.

### 2. How Lambda billing differs from EC2 or Elastic Beanstalk

Lambda charges per request (published list price $0.20 per million requests) plus execution duration measured in GB-seconds in 1 ms increments (memory allocated × time taken; $0.0000166667 per GB-second on x86). There is no charge while the function is idle, and no server to pay for around the clock. EC2 and Elastic Beanstalk instead charge for instance time for as long as the instance or environment exists, whether or not it handles any requests, so an idle calculator still costs money every hour. For this lab the practical difference is that a dozen test calls cost a fraction of a cent, while the equivalent always-on environment would have cost its hourly rate for the whole session.

### 3. IAM execution role and the API Gateway permission

Two separate permissions are involved. First, the function runs with the IAM execution role `ccd-calculator-lambda-exec-role`, whose trust policy allows only the `lambda.amazonaws.com` service principal to assume it, with the AWS managed policy `AWSLambdaBasicExecutionRole` attached so the function can write to CloudWatch Logs and does nothing else. Second, the function's resource-based policy contains a statement (`apigw-invoke-ccd-calculator`) allowing the `apigateway.amazonaws.com` service principal to perform `lambda:InvokeFunction`, conditioned on the SourceArn of this specific API (`arn:aws:execute-api:ap-southeast-2:<account>:0717yfoii2/*/*/*`). API Gateway can therefore invoke this function, and no other API or caller can use that statement.

### 4. What a cold start is and when it matters

A cold start is the one-off delay when Lambda must create a new execution environment and initialise the runtime and function code before handling a request, rather than reusing a warm environment from a previous invocation. It matters when latency is user-visible on the first request after idle time or a traffic spike (for example a rarely used endpoint answered interactively), because that request can take hundreds of milliseconds longer than warm ones. It matters much less for background or batch work, and for this calculator the effect is negligible because the code is a single dependency-free file. Mitigations such as smaller packages, SnapStart, or Provisioned Concurrency exist, but none were needed here.

### 5. How deletion of both services was verified

After capturing the evidence above, `cleanup_week9.sh` deleted the HTTP API, the Lambda function, its CloudWatch log group, and the dedicated IAM role. Deletion was then verified directly rather than assumed: `lambda get-function` returned `ResourceNotFoundException`, `apigatewayv2 get-apis` returned an empty list, `iam get-role` returned `NoSuchEntity`, no `/aws/lambda/ccd-calculator-lambda` log group remained, and the former invoke URL no longer resolved in DNS (`curl` HTTP 000). The API, function, role, and log group therefore no longer exist and cannot incur further charges.
