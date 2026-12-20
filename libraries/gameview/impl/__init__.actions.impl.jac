impl ActionMap.key(e: any) -> str {
    code: str = e.code;
    if e.type == "keyup" {
        if code in self.active {
            del self.active[code];
        }
        return "";
    }
    if e.type != "keydown"
        or e.altKey
        or e.ctrlKey
        or e.metaKey
        or e.isComposing
        or code not in self.bindings
    {
        return "";
    }
    target: any = e.target;
    if target
        and hasattr(target, "tagName")
        and (
            target.isContentEditable
            or target.tagName in ["TEXTAREA", "SELECT", "INPUT"]
            or (target.tagName == "BUTTON" and code in ["Enter", "Space"])
        )
    {
        return "";
    }
    e.preventDefault();
    if e.repeat or code in self.active {
        return "";
    }
    self.active[code] = self.bindings[code];
    return self.bindings[code];
}

impl ActionMap.axis(negative: str, positive: str) -> int {
    return int(positive in self.active.values())
        - int(negative in self.active.values());
}

impl ActionMap.clear {
    self.active.clear();
}
