import json


def calculate(a: float, b: float, op: str) -> float:
    """
    Implement arithmetic operations:
    - "add" -> a + b
    - "sub" or "subtract" -> a - b
    - "mul" or "multiply" -> a * b
    - "div" or "divide" -> a / b (raise ValueError("Cannot divide by zero") if b == 0)
    Raise ValueError(f"Unsupported operation: {op}") for unknown operations.
    """
    op_normalised = str(op).strip().lower()

    if op_normalised == "add":
        return a + b
    if op_normalised in ("sub", "subtract"):
        return a - b
    if op_normalised in ("mul", "multiply"):
        return a * b
    if op_normalised in ("div", "divide"):
        if b == 0:
            raise ValueError("Cannot divide by zero")
        return a / b

    raise ValueError(f"Unsupported operation: {op}")


def _response(status_code: int, payload: dict) -> dict:
    return {
        "statusCode": status_code,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(payload),
    }


def _extract_params(event: dict) -> dict:
    """Return the raw {a, b, op} mapping from whichever API Gateway source is present."""
    # POST (or any request) with a JSON body takes precedence when present.
    body = event.get("body")
    if body:
        parsed = json.loads(body) if isinstance(body, str) else body
        if isinstance(parsed, dict) and parsed:
            return parsed

    # GET /{op}/{a}/{b} -> path parameters.
    path_params = event.get("pathParameters")
    if path_params:
        return path_params

    # GET /calc?a=..&b=..&op=..
    query_params = event.get("queryStringParameters")
    if query_params:
        return query_params

    return {}


def lambda_handler(event, context):
    """
    Parse AWS API Gateway proxy events and return:
    {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps({"a": a, "b": b, "op": op, "result": result}),
    }
    Supports GET query string, POST JSON body, and GET path parameters.
    Returns statusCode 400 with {"error": "..."} on missing/invalid inputs or ValueError.
    """
    try:
        params = _extract_params(event or {})

        missing = [key for key in ("a", "b", "op") if params.get(key) is None or params.get(key) == ""]
        if missing:
            raise ValueError(f"Missing required parameter(s): {', '.join(missing)}")

        a = float(params["a"])
        b = float(params["b"])
        op = str(params["op"])

        result = calculate(a, b, op)
    except (ValueError, TypeError, json.JSONDecodeError) as exc:
        return _response(400, {"error": str(exc)})

    return _response(200, {"a": a, "b": b, "op": op, "result": result})
