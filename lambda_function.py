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


def lambda_handler(event, context):
    """
    TODO (Step 2): Parse AWS API Gateway proxy events and return:
    {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps({"a": a, "b": b, "op": op, "result": result}),
    }
    Support:
    1) GET query string parameters: event.get("queryStringParameters") -> {a, b, op}
    2) POST JSON body: event.get("body") -> JSON string with {a, b, op}
    3) GET path parameters: event.get("pathParameters") -> {op, a, b}
    Return statusCode 400 with {"error": "..."} JSON on missing/invalid inputs or ValueError.
    """
    return {
        "statusCode": 501,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps({"error": "TODO: implement lambda_handler"}),
    }
