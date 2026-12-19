import pytest
from lambda_function import calculate


def test_addition():
    assert calculate(10, 5, "add") == 15


def test_subtraction():
    assert calculate(10, 5, "sub") == 5
    assert calculate(10, 5, "subtract") == 5


def test_multiplication():
    assert calculate(4, 3, "mul") == 12
    assert calculate(4, 3, "multiply") == 12


def test_division():
    assert calculate(20, 4, "div") == 5
    assert calculate(20, 4, "divide") == 5


def test_divide_by_zero_raises_value_error():
    with pytest.raises(ValueError):
        calculate(10, 0, "div")


def test_unknown_operation_raises_value_error():
    with pytest.raises(ValueError):
        calculate(10, 2, "mod")
