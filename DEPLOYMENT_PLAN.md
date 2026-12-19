# Week 9 deployment plan — Lambda calculator (awaiting approval)

This document describes exactly what will be created in AWS when the Week 9 serverless calculator is deployed, what it should cost, and how it will be cleaned up. **Nothing in this plan has been run yet.** The code is complete and tested locally; deployment is paused for approval.

> **At a glance**
>
> **Status:** Approved and completed on 19 Dec 2026 — deployed in `ap-southeast-2`, tested live through API Gateway, evidence recorded in `AWS_DEPLOYMENT.md`, and all created resources deleted and verified gone. See [Outcome](#outcome-19-dec-2026).

## Outcome (19 Dec 2026)

- Deployed exactly the resources listed below. Two issues were found and fixed in the scripts during deployment: IAM role propagation delayed the first `create-function` call (the script now retries), and the HTTP API needed an explicit `$default` stage plus the correct `ApiId`/`Items`/`Name` query fields (all now fixed in `deploy_week9.sh` and `cleanup_week9.sh` and syntax-checked).
- Live results: `GET /calc?a=12&b=8&op=add` → `20.0`; `POST /calc {"a":15,"b":3,"op":"div"}` → `5.0`; `GET /mul/6/7` → `42.0` (all HTTP 200); divide-by-zero → HTTP 400.
- The Access Analyzer `validate-policy` check cannot validate a role trust policy (it reports `MISSING_RESOURCE`, because trust policies omit `Resource`); the standard Lambda service trust approved in this plan was manually reviewed instead. The attached permissions policy is the AWS-managed `AWSLambdaBasicExecutionRole`, not a generated policy.
- Cleanup verified: `lambda get-function` → `ResourceNotFoundException`, API list empty, `iam get-role` → `NoSuchEntity`, log group gone, former invoke URL no longer resolves.

## What is already done locally

| Item | Detail |
|---|---|
| Repository | `binayghimire-ccd-2026-week9-exercise`, cloned locally on 19 Dec 2026 |
| Step 1 — `calculate(a, b, op)` | Implemented: `add`, `sub`/`subtract`, `mul`/`multiply`, `div`/`divide`; divide-by-zero and unknown operations raise `ValueError` |
| Step 2 — `lambda_handler(event, context)` | Implemented: reads `a`, `b`, `op` from GET query parameters, a POST JSON body, or GET path parameters; returns HTTP 200 with the result, or HTTP 400 with an `error` field for missing, non-numeric, or invalid inputs |
| Local tests | 11 passed (`pytest`: 6 Step 1 tests + 5 Step 2 tests) |
| Local commits (not pushed) | `feat(step1): implement Lambda calculate() arithmetic operations`, then `feat(step2): implement API Gateway proxy handler in Lambda`, merged to local `main` |
| Deployment package | `lambda-package.zip` (1.2 KB) containing only `lambda_function.py` at the archive root. It is covered by `.gitignore` (`*.zip`), so it stays on this machine and must be rebuilt after a fresh clone with `zip -j lambda-package.zip lambda_function.py` |
| Prepared scripts | `deploy_week9.sh` and `cleanup_week9.sh` — syntax-checked, guarded by confirmation variables, **not run** |

## How the deployed service will work

In plain terms, there is no server to keep running. API Gateway receives each HTTP request, passes it to a small Python function (AWS Lambda), and returns the function's answer as JSON. Lambda runs only while a request is being handled, so an idle calculator costs nothing.

```mermaid
flowchart LR
    A["curl / browser"] -->|"GET /calc?a=12&b=8&op=add<br/>POST /calc (JSON body)<br/>GET /mul/6/7"| B["API Gateway<br/>HTTP API: ccd-calculator-api"]
    B -->|"AWS_PROXY integration<br/>(payload format 2.0)"| C["Lambda: ccd-calculator-lambda<br/>Python 3.12"]
    C -->|"execution logs"| D["CloudWatch Logs<br/>/aws/lambda/ccd-calculator-lambda"]
```

## Proposed AWS setup

The defaults below match this machine's AWS configuration (default region `ap-southeast-2`, the same region used for the Week 6 and SnapCloud deployments) and the lab instructions in `.github/steps/step-3.md`. Both can be changed before approval — for example to `us-east-1` if deploying in an AWS Academy Learner Lab account under the `lab` profile.

### Exact resources to be created

| # | Resource | Exact configuration | Why |
|---|---|---|---|
| 1 | IAM role `ccd-calculator-lambda-exec-role` | Trust policy allows only the `lambda.amazonaws.com` service principal to assume it (`sts:AssumeRole`). One managed policy attached: `AWSLambdaBasicExecutionRole` | Lets Lambda write its own CloudWatch logs and nothing else |
| 2 | Lambda function `ccd-calculator-lambda` | Runtime **Python 3.12**, handler `lambda_function.lambda_handler`, code from `lambda-package.zip`, memory **128 MB**, timeout **10 s**, architecture `x86_64`, default ephemeral storage, no VPC, no environment variables, no reserved concurrency | Runs the calculator; 128 MB is the minimum and is ample for pure-Python arithmetic |
| 3 | HTTP API `ccd-calculator-api` | Protocol type **HTTP** (not REST), one `AWS_PROXY` Lambda integration (payload format version 2.0), routes `GET /calc`, `POST /calc`, and `GET /{op}/{a}/{b}`, default stage `$default` with auto-deploy | HTTP APIs are the cheaper API Gateway option (see [Expected costs](#expected-costs)); the `$default` stage means the invoke URL has no `/prod` suffix |
| 4 | Lambda resource permission | Statement ID `apigw-invoke-ccd-calculator`: principal `apigateway.amazonaws.com`, action `lambda:InvokeFunction`, scoped to `arn:aws:execute-api:<region>:<account>:<api-id>/*/*/*` | Allows this API — and no other caller — to invoke the function |
| 5 | CloudWatch log group `/aws/lambda/ccd-calculator-lambda` | Created automatically by Lambda on first invocation | Stores execution logs; deleted during cleanup |

### What will **not** be created or changed

- No EC2 instance, Elastic Beanstalk environment, RDS database, S3 bucket, VPC, security group, or container service.
- No new AWS user, access key, password, or credential change. The scripts use the existing local AWS CLI profile only.
- No custom domain, TLS certificate, WAF, API key, or usage plan. The endpoint is public, as the lab intends; anyone with the invoke URL can call it, which is also why cleanup matters.
- No changes to billing alerts, budgets, quotas, or any existing resource. The deploy script aborts if the function, role, or API already exists, rather than overwriting anything.

> **Note — AWS Academy Learner Labs**
>
> In an Academy Learner Lab, IAM role creation is often restricted and a pre-existing lab role must be used instead. The preflight checks in `deploy_week9.sh` will surface this immediately; if role creation is denied, deployment pauses again and the lab role is substituted with your approval — a new role is never forced.

### Security summary

- The Lambda execution role can only write logs. It has no access to S3, databases, or any other service, and the function needs none.
- The function code contains no secrets, reads no environment variables, and makes no outbound calls.
- API Gateway can invoke Lambda only through the scoped resource permission above.
- The main residual risk is cost abuse: the public invoke URL, if shared or crawled, could be called repeatedly. Section [Expected costs](#expected-costs) bounds this, and cleanup removes the endpoint entirely.

## Expected costs

Lambda and HTTP APIs charge per request (plus Lambda execution duration) and nothing while idle, so this lab's cost depends only on how many test calls are made. Prices below are the published list prices from the official [AWS Lambda pricing](https://aws.amazon.com/lambda/pricing/) and [Amazon API Gateway pricing](https://aws.amazon.com/api-gateway/pricing/) pages, checked 19 Dec 2026: Lambda `$0.20` per million requests plus `$0.0000166667` per GB-second (x86); HTTP API `$1.00` per million requests (a REST API would be `$3.50` per million, which is why HTTP is proposed). Regional prices can vary slightly, but at lab scale the difference is a fraction of a cent.

| Scenario (estimate) | Lambda | HTTP API | Total |
|---|---:|---:|---:|
| 12 test calls (the three lab `curl` checks, repeated a few times) | < $0.00001 | $0.000012 | **under $0.0001** |
| 100 test calls at ~200 ms each | $0.000062 | $0.0001 | **under $0.001** |
| 1,000,000 calls at ~200 ms each (bound for a forgotten endpoint) | $0.62 | $1.00 | **about $1.62 per million calls** |
| Idle, no calls (function and API simply existing) | $0 | $0 | **$0** |

CloudWatch Logs adds a small per-GB charge for ingested and stored logs; a handful of test invocations produce a few KB, so this is a fraction of a cent. The published free tiers (1 million Lambda requests and 400,000 GB-seconds, and 1 million HTTP API calls per month) may cover lab use entirely, but eligibility depends on the account type and is not assumed in the estimates above.

> **Warning**
>
> There is no hourly charge to leave this deployed, but there is also no spending cap on a public endpoint. Delete the API and function (`cleanup_week9.sh`) as soon as the Step 3 evidence is captured.

## How deployment and cleanup will run

1. **Preflight (read-only).** `deploy_week9.sh` confirms the caller's account and region with `sts get-caller-identity` and stops if any of the three named resources already exists.
2. **Create** the IAM role, attach `AWSLambdaBasicExecutionRole`, create the Lambda function from `lambda-package.zip`, create the HTTP API with its three routes, and add the scoped Lambda permission.
3. **Smoke-test** with the three lab calls — `GET /calc?a=12&b=8&op=add`, `POST /calc` with `{"a": 15, "b": 3, "op": "div"}`, and `GET /mul/6/7` — and print each JSON response.
4. **Record evidence.** Fill in `AWS_DEPLOYMENT.md` (student name and ID, region, function name, invoke URL, sample `curl` and response, the five reflection answers) replacing every `TODO`.
5. **Clean up.** `cleanup_week9.sh` deletes the HTTP API, the Lambda function, its log group, and the dedicated IAM role, then verifies by listing each service in the console.

## What remains after approval

- [ ] Run `./deploy_week9.sh` with `CONFIRM_DEPLOY=ccd-calculator-lambda` and capture the test outputs.
- [ ] Complete `AWS_DEPLOYMENT.md` with the real invoke URL and reflection answers; replace all `TODO` placeholders.
- [ ] Push `main` to GitHub so the lab's automated checker can advance Step 3, then confirm cleanup in the console.
- [ ] Run `./cleanup_week9.sh` with `CONFIRM_CLEANUP=DELETE` and verify all five resources are gone.

## Approval needed

Please confirm one of the following before any AWS resource is created:

1. **Deploy as planned** in `ap-southeast-2` under the default AWS profile, using the exact resources and costs above.
2. **Deploy differently** — for example in `us-east-1` under the `lab` profile, or with a REST API and `/prod` stage instead of an HTTP API. State the change and the plan will be updated first.
3. **Do not deploy yet** — the exercise stays complete locally (Steps 1–2), with the package and scripts ready whenever approval is given.
