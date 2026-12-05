test "a kept field the type no longer has is left out" {
    assert left_out({"text": "invoice 1001"}, "body?:STR") == "text";
}

test "a field kept as null, or a reserved key, is not" {
    assert left_out({"text": None, "__grant": 1, "body": "x"}, "body?:STR") == "";
}
