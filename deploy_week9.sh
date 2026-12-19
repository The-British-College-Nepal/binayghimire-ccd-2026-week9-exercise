#!/usr/bin/env bash
# Week 9 deployment script — DO NOT RUN without explicit approval.
# Creates ONLY: 1 IAM execution role (least-privilege managed policy),
# 1 Lambda function, 1 HTTP API with 3 routes, and 1 Lambda resource
# permission for API Gateway. No VPC, S3, EC2, RDS, WAF, or custom domain.
#
# Run (after approval) from the repo root, e.g.:
#   CONFIRM_DEPLOY=ccd-calculator-lambda ./deploy_week9.sh
# Optional overrides: AWS_REGION (default ap-southeast-2), AWS_PROFILE.
set -euo pipefail

REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-ap-southeast-2}}"
FUNCTION_NAME="ccd-calculator-lambda"
ROLE_NAME="ccd-calculator-lambda-exec-role"
API_NAME="ccd-calculator-api"
PACKAGE="lambda-package.zip"

if [ "${CONFIRM_DEPLOY:-}" != "ccd-calculator-lambda" ]; then
  echo "Refusing to run: set CONFIRM_DEPLOY=ccd-calculator-lambda to confirm this deployment." >&2
  exit 1
fi

AWS_CLI=(aws --region "$REGION")
if [ -n "${AWS_PROFILE:-}" ]; then
  AWS_CLI+=(--profile "$AWS_PROFILE")
fi

# --- Preflight (read-only): identity, existing resources, package contents ---
echo "AWS CLI identity:"
"${AWS_CLI[@]}" sts get-caller-identity
ACCOUNT_ID=$("${AWS_CLI[@]}" sts get-caller-identity --query Account --output text)

if "${AWS_CLI[@]}" lambda get-function --function-name "$FUNCTION_NAME" >/dev/null 2>&1; then
  echo "ERROR: Lambda function $FUNCTION_NAME already exists. Aborting; inspect it manually." >&2
  exit 1
fi
if "${AWS_CLI[@]}" iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
  echo "ERROR: IAM role $ROLE_NAME already exists. Aborting; inspect it manually." >&2
  exit 1
fi
EXISTING_API=$("${AWS_CLI[@]}" apigatewayv2 get-apis \
  --query "Items[?Name=='$API_NAME'].ApiId | [0]" --output text)
if [ "$EXISTING_API" != "None" ] && [ -n "$EXISTING_API" ]; then
  echo "ERROR: HTTP API $API_NAME already exists ($EXISTING_API). Aborting." >&2
  exit 1
fi
unzip -l "$PACKAGE"

# --- 1. IAM execution role: lambda.amazonaws.com trust + AWSLambdaBasicExecutionRole only ---
TRUST_FILE="$(mktemp)"
trap 'rm -f "$TRUST_FILE"' EXIT
cat >"$TRUST_FILE" <<'JSON'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {"Service": "lambda.amazonaws.com"},
      "Action": "sts:AssumeRole"
    }
  ]
}
JSON

ROLE_ARN=$("${AWS_CLI[@]}" iam create-role \
  --role-name "$ROLE_NAME" \
  --assume-role-policy-document "file://$TRUST_FILE" \
  --description "Week 9 CCD: execution role for $FUNCTION_NAME (CloudWatch Logs only)" \
  --query Role.Arn --output text)
echo "Created IAM role: $ROLE_ARN"

"${AWS_CLI[@]}" iam attach-role-policy \
  --role-name "$ROLE_NAME" \
  --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole

# IAM roles can take up to a minute to become assumable by Lambda ("The role
# defined for the function cannot be assumed by Lambda" until propagation
# finishes), and get-role succeeding does not mean the trust has propagated.
# Retry create-function until the role is usable.
FUNCTION_ARN=""
for attempt in $(seq 1 12); do
  if FUNCTION_ARN=$("${AWS_CLI[@]}" lambda create-function \
    --function-name "$FUNCTION_NAME" \
    --runtime python3.12 \
    --role "$ROLE_ARN" \
    --handler lambda_function.lambda_handler \
    --zip-file "fileb://$PACKAGE" \
    --memory-size 128 \
    --timeout 10 \
    --architectures x86_64 \
    --description "CCD Week 9 serverless calculator" \
    --query FunctionArn --output text 2>/dev/null); then
    break
  fi
  echo "Attempt $attempt: role not yet assumable by Lambda; waiting 10s..."
  FUNCTION_ARN=""
  sleep 10
done
if [ -z "$FUNCTION_ARN" ]; then
  echo "ERROR: Lambda function creation failed after retries (role propagation?)." >&2
  exit 1
fi
echo "Created Lambda function: $FUNCTION_ARN"
"${AWS_CLI[@]}" lambda wait function-active-v2 --function-name "$FUNCTION_NAME"

# --- 3. HTTP API (not REST) + one AWS_PROXY Lambda integration + three routes ---
API_ID=$("${AWS_CLI[@]}" apigatewayv2 create-api \
  --name "$API_NAME" \
  --protocol-type HTTP \
  --description "CCD Week 9 serverless calculator API" \
  --query ApiId --output text)
echo "Created HTTP API: $API_ID"

INTEGRATION_ID=$("${AWS_CLI[@]}" apigatewayv2 create-integration \
  --api-id "$API_ID" \
  --integration-type AWS_PROXY \
  --integration-method POST \
  --payload-format-version 2.0 \
  --integration-uri "$FUNCTION_ARN" \
  --query IntegrationId --output text)

for ROUTE in "GET /calc" "POST /calc" "GET /{op}/{a}/{b}"; do
  "${AWS_CLI[@]}" apigatewayv2 create-route \
    --api-id "$API_ID" \
    --route-key "$ROUTE" \
    --target "integrations/$INTEGRATION_ID" >/dev/null
  echo "Created route: $ROUTE"
done

# An HTTP API created via the CLI has no stage until one is created; without
# the $default stage every route returns 404. Auto-deploy publishes the routes.
"${AWS_CLI[@]}" apigatewayv2 create-stage \
  --api-id "$API_ID" \
  --stage-name '$default' \
  --auto-deploy >/dev/null
echo "Created stage: \$default (auto-deploy)"

# --- 4. Resource permission: API Gateway (this API only) may invoke this Lambda ---
"${AWS_CLI[@]}" lambda add-permission \
  --function-name "$FUNCTION_NAME" \
  --statement-id apigw-invoke-ccd-calculator \
  --action lambda:InvokeFunction \
  --principal apigateway.amazonaws.com \
  --source-arn "arn:aws:execute-api:$REGION:$ACCOUNT_ID:$API_ID/*/*/*"

INVOKE_URL=$("${AWS_CLI[@]}" apigatewayv2 get-api --api-id "$API_ID" --query ApiEndpoint --output text)
echo
echo "Invoke URL: $INVOKE_URL"
echo "Smoke tests:"
curl -fsS "$INVOKE_URL/calc?a=12&b=8&op=add"; echo
curl -fsS -X POST "$INVOKE_URL/calc" -H "Content-Type: application/json" \
  -d '{"a": 15, "b": 3, "op": "div"}'; echo
curl -fsS "$INVOKE_URL/mul/6/7"; echo
echo
echo "Deployment complete. Record INVOKE_URL in AWS_DEPLOYMENT.md, then clean up with cleanup_week9.sh."
