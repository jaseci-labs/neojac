impl console_environment(query: JavaScriptRequest) -> JsStubs {
    result = JsStubs(key="console-v1");
    for request in query.requests {
        result.mods[request] = JsSummary(names={"console": "v"})
            if request == "globals"
            else JsSummary(missing=True);
    }
    return result;
}
