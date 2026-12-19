import json
from pathlib import Path
from lambda_function import lambda_handler

EVENTS_DIR = Path(__file__).resolve().parent.parent / "events"


def load_event(name: str) -> dict:
    return json.loads((EVENTS_DIR / name).read_text(encoding="utf-8"))


def test_get_query_event():
    resp = lambda_handler(load_event("get_query.json"), None)
    assert resp["statusCode"] == 200
    body = json.loads(resp["body"])
    assert body["result"] == 20


def test_post_body_event():
    resp = lambda_handler(load_event("post_body.json"), None)
    assert resp["statusCode"] == 200
    body = json.loads(resp["body"])
    assert body["result"] == 5


def test_get_path_event():
    resp = lambda_handler(load_event("get_path.json"), None)
    assert resp["statusCode"] == 200
    body = json.loads(resp["body"])
    assert body["result"] == 42


def test_divide_by_zero_returns_400():
    event = {"httpMethod": "GET", "queryStringParameters": {"a": "10", "b": "0", "op": "div"}}
    resp = lambda_handler(event, None)
    assert resp["statusCode"] == 400
    assert "error" in json.loads(resp["body"])


def test_missing_parameters_returns_400():
    resp = lambda_handler({"httpMethod": "GET"}, None)
    assert resp["statusCode"] == 400
    assert "error" in json.loads(resp["body"])
