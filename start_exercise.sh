#!/usr/bin/env bash
set -e

echo "============================================================"
echo "🚀 Welcome to CCD Week 9: AWS Lambda & API Gateway (FaaS)!"
echo "   Cloud Computing Development (CRN 17561) · Level 6"
echo "============================================================"

CURRENT_BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")
if [ "$CURRENT_BRANCH" = "main" ]; then
  git checkout -b feature/step1-lambda-logic
  echo "✅ Created and switched to branch: feature/step1-lambda-logic"
else
  echo "ℹ️  Currently on branch: $CURRENT_BRANCH"
fi

echo "👉 Install pytest (pip install -r requirements.txt), open README.md, and start Step 1!"
