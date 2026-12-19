#!/usr/bin/env bash
# Week 9 cleanup script — DO NOT RUN without explicit approval.
# Deletes ONLY the resources deploy_week9.sh creates:
# the HTTP API, the Lambda function, its CloudWatch log group, and the
# dedicated IAM execution role. Nothing else is touched.
#
# Run (during Step 3 cleanup) from the repo root with:
#   CONFIRM_CLEANUP=DELETE ./cleanup_week9.sh
set -euo pipefail

REGION="${AWS_REGION:-${AWS_DEFAULT_REGION:-ap-southeast-2}}"
FUNCTION_NAME="ccd-calculator-lambda"
ROLE_NAME="ccd-calculator-lambda-exec-role"
API_NAME="ccd-calculator-api"

if [ "${CONFIRM_CLEANUP:-}" != "DELETE" ]; then
  echo "Refusing to run: set CONFIRM_CLEANUP=DELETE to confirm deletion." >&2
  exit 1
fi

AWS_CLI=(aws --region "$REGION")
if [ -n "${AWS_PROFILE:-}" ]; then
  AWS_CLI+=(--profile "$AWS_PROFILE")
fi

# 1. API Gateway HTTP API (deleting it also removes routes, integration, $default stage).
API_ID=$("${AWS_CLI[@]}" apigatewayv2 get-apis \
  --query "Items[?Name=='$API_NAME'].ApiId | [0]" --output text)
if [ "$API_ID" != "None" ] && [ -n "$API_ID" ]; then
  "${AWS_CLI[@]}" apigatewayv2 delete-api --api-id "$API_ID"
  echo "Deleted HTTP API $API_NAME ($API_ID)"
else
  echo "HTTP API $API_NAME not found; skipping."
fi

# 2. Lambda function (its resource permission dies with the function).
if "${AWS_CLI[@]}" lambda get-function --function-name "$FUNCTION_NAME" >/dev/null 2>&1; then
  "${AWS_CLI[@]}" lambda delete-function --function-name "$FUNCTION_NAME"
  echo "Deleted Lambda function $FUNCTION_NAME"
else
  echo "Lambda function $FUNCTION_NAME not found; skipping."
fi

# 3. CloudWatch log group (Lambda does not delete it automatically).
"${AWS_CLI[@]}" logs delete-log-group \
  --log-group-name "/aws/lambda/$FUNCTION_NAME" 2>/dev/null \
  && echo "Deleted log group /aws/lambda/$FUNCTION_NAME" \
  || echo "Log group /aws/lambda/$FUNCTION_NAME not found; skipping."

# 4. Dedicated IAM role created by deploy_week9.sh (detach policy first).
if "${AWS_CLI[@]}" iam get-role --role-name "$ROLE_NAME" >/dev/null 2>&1; then
  "${AWS_CLI[@]}" iam detach-role-policy \
    --role-name "$ROLE_NAME" \
    --policy-arn arn:aws:iam::aws:policy/service-role/AWSLambdaBasicExecutionRole
  "${AWS_CLI[@]}" iam delete-role --role-name "$ROLE_NAME"
  echo "Deleted IAM role $ROLE_NAME"
else
  echo "IAM role $ROLE_NAME not found; skipping."
fi

echo "Cleanup done. Verify in the console: API Gateway, Lambda, IAM roles, CloudWatch log groups."
