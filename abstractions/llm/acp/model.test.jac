import os;
import threading;
import time;
import from common.contract { Host, Secret }
import from llm.contract {
    Approval,
    ByEnd,
    ByError,
    ByEvent,
    ByEventKind,
    ModelTool,
    NotSignedIn,
    Part,
    PartKind,
    Task,
}

glob FAKE = "import json, os, select, sys, urllib.request\n"
    "served = {}\n"
    "def program(sid, body, key=None):\n"
    "    at = served[sid][0]\n"
    "    key = key or at['headers'][0]['value']\n"
    "    r = urllib.request.Request(at['url'], json.dumps({'jsonrpc': '2.0', 'id': "
    "1, **body}).encode(), {'Authorization': key})\n"
    "    try:\n"
    "        got = urllib.request.urlopen(r).read().decode()\n"
    "        return json.loads(got.split('data: ')[-1])['result']\n"
    "    except urllib.error.HTTPError as e:\n"
    "        return e.code\n"
    "turns = {}\n"
    "spent = {}\n"
    "made = 0\n"
    "def send(m):\n"
    "    sys.stdout.write(json.dumps(m) + '\\n'); sys.stdout.flush()\n"
    "def note(sid, u):\n"
    "    send({'jsonrpc': '2.0', 'method': 'session/update', 'params': {'sessionId': "
    "sid, 'update': u}})\n"
    "model = 'fast'\n"
    "signed = 'FAKE_SIGNED_OUT' not in os.environ\n"
    "def config():\n"
    "    return [{'id': 'model', 'category': 'model', 'currentValue': model, "
    "'options': [{'value': 'fast', 'name': 'Fast'}, {'name': 'more', 'options': "
    "[{'value': 'deep', 'name': 'Deep'}]}]}]\n"
    "def opened(m, sid):\n"
    "    send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'sessionId': sid, 'modes': "
    "{'availableModes': [{'id': 'default'}]}, 'configOptions': config()}})\n"
    "def refused(m, code, why):\n"
    "    send({'jsonrpc': '2.0', 'id': m['id'], 'error': {'code': code, 'message': "
    "why}})\n"
    "for line in sys.stdin:\n"
    "    m = json.loads(line)\n"
    "    how = m.get('method')\n"
    "    if how == 'initialize':\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'protocolVersion': 1, "
    "'agentCapabilities': {'loadSession': True, 'promptQueueing': True, "
    "'promptCapabilities': {'image': True, 'embeddedContext': 'FAKE_NO_HTTP' not in "
    "os.environ}, "
    "'mcpCapabilities': {'http': 'FAKE_NO_HTTP' not in os.environ}}, "
    "'authMethods': [{'id': 'api-key', 'name': 'Use a key'}, {'id': 'browser', "
    "'name': 'Sign in'}]}})\n"
    "    elif how == 'authenticate':\n"
    "        signed = True\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {}})\n"
    "    elif how == 'session/new' and not signed:\n"
    "        refused(m, -32000, 'Authentication required')\n"
    "    elif how == 'session/set_config_option':\n"
    "        if m['params']['value'] not in ['fast', 'deep']:\n"
    "            refused(m, -32602, 'no such model')\n"
    "            continue\n"
    "        model = m['params']['value']\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'configOptions': "
    "config()}})\n"
    "    elif how == 'session/new':\n"
    "        made += 1\n"
    "        served['s%d' % made] = m['params']['mcpServers']\n"
    "        opened(m, 's%d' % made)\n"
    "    elif how == 'session/load':\n"
    "        opened(m, m['params']['sessionId'])\n"
    "    elif how == 'session/set_mode':\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {}})\n"
    "    elif how == 'session/prompt':\n"
    "        sid = m['params']['sessionId']\n"
    "        said = m['params']['prompt'][0]['text']\n"
    "        turns[sid] = turns.get(sid, 0) + 1\n"
    "        if 'SLOW' in said:\n"
    "            note(sid, {'sessionUpdate': 'agent_message_chunk', 'content': "
    "{'type': 'text', 'text': 'working'}})\n"
    "            why = 'end_turn'\n"
    "            while select.select([sys.stdin], [], [], 5)[0]:\n"
    "                if json.loads(sys.stdin.readline()).get('method') == "
    "'session/cancel':\n"
    "                    why = 'cancelled'\n"
    "                    break\n"
    "            send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'stopReason': "
    "why}})\n"
    "            continue\n"
    "        if 'PROGRAM' in said:\n"
    "            names = [t['name'] for t in program(sid, {'method': 'tools/list'})"
    "['tools']]\n"
    "            note(sid, {'sessionUpdate': 'tool_call', 'toolCallId': 'p1', 'title': "
    "'program: add', 'name': 'mcp__program__add', 'status': 'pending', 'rawInput': "
    "{'n': 2}})\n"
    "            send({'jsonrpc': '2.0', 'id': 950, 'method': "
    "'session/request_permission', 'params': {'sessionId': sid, 'toolCall': "
    "{'toolCallId': 'p1', 'name': 'mcp__program__add', 'rawInput': {'n': 2}}, "
    "'options': [{'optionId': 'yes', 'kind': 'allow_once'}, {'optionId': 'no', "
    "'kind': 'reject_once'}]}})\n"
    "            may = json.loads(sys.stdin.readline())['result']['outcome']"
    "['optionId']\n"
    "            got = [program(sid, {'method': 'tools/call', 'params': {'name': n, "
    "'arguments': {'n': 2}}}) for n in ['add', 'gone']]\n"
    "            said = [names, may, [[g['content'][0]['text'], g['isError']] for g in "
    "got], program(sid, {'method': 'tools/list'}, 'Bearer wrong')]\n"
    "            note(sid, {'sessionUpdate': 'agent_message_chunk', 'content': "
    "{'type': 'text', 'text': json.dumps(said)}})\n"
    "            send({'jsonrpc': '2.0', 'id': m['id'], 'result': {}})\n"
    "            continue\n"
    "        if 'QUEUE' in said:\n"
    "            more = json.loads(sys.stdin.readline())\n"
    "            for (n, r) in [(m['id'], {'usage': {'inputTokens': 1}}), "
    "(more['id'], {'usage': {'inputTokens': 2}})]:\n"
    "                if n == more['id']:\n"
    "                    note(sid, {'sessionUpdate': 'agent_message_chunk', 'content': "
    "{'type': 'text', 'text': 'also ' + more['params']['prompt'][0]['text']}})\n"
    "                send({'jsonrpc': '2.0', 'id': n, 'result': r})\n"
    "            continue\n"
    "        if 'TOOLS' in said:\n"
    "            for u in [{'sessionUpdate': 'tool_call', 'title': 'Terminal', 'name': "
    "'Bash', 'kind': 'execute', 'status': 'pending', 'rawInput': {}}, {'title': "
    "'rm a', 'rawInput': {'command': 'rm a'}}, {'rawInput': {'command': 'rm a', "
    "'description': 'Remove a'}}, {'status': 'failed', 'rawOutput': 'no such "
    "file'}]:\n"
    "                note(sid, {'sessionUpdate': 'tool_call_update', 'toolCallId': "
    "'t9', **u})\n"
    "            send({'jsonrpc': '2.0', 'id': m['id'], 'result': {}})\n"
    "            continue\n"
    "        if 'FILES' in said:\n"
    "            note(sid, {'sessionUpdate': 'agent_message_chunk', 'content': "
    "{'type': 'text', 'text': json.dumps(m['params']['prompt'][1:])}})\n"
    "            send({'jsonrpc': '2.0', 'id': m['id'], 'result': {}})\n"
    "            continue\n"
    "        if 'ENV' in said:\n"
    "            note(sid, {'sessionUpdate': 'agent_message_chunk', 'content': "
    "{'type': 'text', 'text': os.environ.get('FAKE_GREETING', '')}})\n"
    "            send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'stopReason': "
    "'end_turn'}})\n"
    "            continue\n"
    "        note(sid, {'sessionUpdate': 'agent_thought_chunk', 'content': {'type': "
    "'text', 'text': 'thinking'}})\n"
    "        note(sid, {'sessionUpdate': 'tool_call', 'toolCallId': 't1', 'title': "
    "'Write x.txt', 'kind': 'edit', 'rawInput': {'file_path': 'x.txt'}})\n"
    "        send({'jsonrpc': '2.0', 'id': 900 + turns[sid], 'method': "
    "'session/request_permission', 'params': {'sessionId': sid,\n"
    "            'toolCall': {'toolCallId': 't1', 'title': 'Write x.txt', 'kind': "
    "'edit', 'rawInput': {'file_path': 'x.txt'}},\n"
    "            'options': [{'optionId': 'yes', 'kind': 'allow_once', 'name': "
    "'Allow'}, {'optionId': 'no', 'kind': 'reject_once', 'name': 'Reject'}]}})\n"
    "        a = json.loads(sys.stdin.readline())\n"
    "        picked = a.get('result', {}).get('outcome', {}).get('optionId', '')\n"
    "        note(sid, {'sessionUpdate': 'tool_call_update', 'toolCallId': 't1', "
    "'status': 'completed', 'content': [{'type': 'content', 'content': {'type': "
    "'text', 'text': picked}}]})\n"
    "        spent[sid] = spent.get(sid, 0.0) + 0.25\n"
    "        note(sid, {'sessionUpdate': 'usage_update', 'used': 10, 'size': 100, "
    "'cost': {'amount': spent[sid], 'currency': 'USD'}, '_meta': {'_claude/model': "
    "'fake-1'}})\n"
    "        note(sid, {'sessionUpdate': 'agent_message_chunk', 'content': {'type': "
    "'text', 'text': '%s turn %d, %d chars, ' % (sid, turns[sid], len(said))}})\n"
    "        note(sid, {'sessionUpdate': 'agent_message_chunk', 'content': {'type': "
    "'text', 'text': json.dumps({'picked': picked})}})\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'stopReason': "
    "'end_turn', 'usage': {'inputTokens': 7, 'outputTokens': 3, 'cachedReadTokens': 2, "
    "'cachedWriteTokens': 1}}})\n";

obj TestHost(Host) {
    def data_dir -> str {
        return os.environ["NEOJAC_TEST_DIR"];
    }

    def upgraded(what: str) {}

    def secret(s: Secret) -> str {
        return "";
    }
}

def fake_agent(env: dict[str, str] = {}) -> Acp {
    path = os.path.join(os.environ["NEOJAC_TEST_DIR"], "fake_agent.py");
    with open(path, "w") as f {
        f.write(FAKE);
    }
    a = Acp(
        command=["python3", path],
        dir=os.environ["NEOJAC_TEST_DIR"],
        env={"FAKE_GREETING": "hi from env"} | env,
    );
    a.open(TestHost());
    return a;
}

def allow_all(a: Approval) -> bool {
    return True;
}

def task(
    owner: str,
    prompt: str = "{}",
    resume: str = "",
    approve: any = None,
    system: str = "Be brief.",
    model: str = "",
) -> Task {
    return Task(
        name="t",
        system=system,
        prompt=prompt,
        owner=owner,
        resume=resume,
        approve=approve,
        model=model,
    );
}

def answer_of(a: Acp, t: Task) -> str {
    return list(a.work(t))[-1].text;
}

test "a task's updates arrive as events, in order, and its answer ends it" {
    a = fake_agent();
    assert a.does_tasks();
    got = list(a.work(task("x", approve=allow_all)));
    assert [e.kind for e in got] == [
        ByEventKind.THINKING,
        ByEventKind.TOOL_CALL,
        ByEventKind.TOOL_RESULT,
        ByEventKind.TEXT,
        ByEventKind.TEXT,
        ByEventKind.USAGE,
        ByEventKind.DONE,
    ], str([e.kind for e in got]);
    assert got[1].tool == "Write x.txt" and got[1].args == {"file_path": "x.txt"};
    assert got[2].result == "yes";
    assert got[-1].text.endswith("{\"picked\": \"yes\"}"), got[-1].text;
}

test "with no rule to approve it, what the agent asks to do is refused" {
    a = fake_agent();
    got = list(a.work(task("x")));
    assert got[2].result == "no";
}

test "a second task from the same owner continues its session, without instructions" {
    a = fake_agent();
    first = answer_of(a, task("x"));
    second = answer_of(a, task("x"));
    assert first.startswith("s1 turn 1,"), first;
    assert second.startswith("s1 turn 2, 2 chars,"), second;
}

test "each owner gets a session of its own" {
    a = fake_agent();
    one = answer_of(a, task("x"));
    two = answer_of(a, task("y"));
    again = answer_of(a, task("x"));
    assert one.startswith("s1 turn 1,") and two.startswith("s2 turn 1,"), (
        one + " | " + two
    );
    assert again.startswith("s1 turn 2,"), again;
    assert a.session_of("x") == "s1" and a.session_of("y") == "s2";
    assert a.session_of("z") == "";
}

test "what the agent reports spending becomes the task's usage" {
    a = fake_agent();
    first = [e for e in a.work(task("x")) if e.kind == ByEventKind.USAGE][0].usage;
    second = [e for e in a.work(task("x")) if e.kind == ByEventKind.USAGE][0].usage;
    assert first.input_tokens == 7 and first.output_tokens == 3;
    assert first.cache_read_tokens == 2 and first.cache_write_tokens == 1;
    assert first.model == "fake-1" and first.cost == 0.25, str(first.cost);
    assert second.cost == 0.25, str(second.cost);
}

test "stop cancels the running task, which ends as stopped" {
    a = fake_agent();
    got: list[ByEvent] = [];
    runner = threading.Thread(
        target=lambda { got.extend(list(a.work(task("x", "SLOW")))); }, daemon=True
    );
    runner.start();
    waited = 0;
    while a.session_of("x") == "" and waited < 100 {
        time.sleep(0.05);
        waited += 1;
    }
    time.sleep(0.3);
    a.stop("x");
    runner.join(10);
    assert len(got) > 0 and got[-1].kind == ByEventKind.DONE, (
        str([e.kind for e in got])
    );
    assert got[-1].ended == ByEnd.STOPPED;
}

test "a session is resumed by its id, and forgetting it starts a new one" {
    a = fake_agent();
    answer_of(a, task("x"));
    back = answer_of(a, task("later", resume="s1"));
    assert back.startswith("s1 turn 2,"), back;
    assert not back.startswith("s1 turn 2, 2 chars,"), back;
    assert a.session_of("later") == "s1";
    a.forget("x");
    fresh = answer_of(a, task("x"));
    assert fresh.startswith("s2 turn 1,"), fresh;
}

test "after the agent dies, each owner's session is loaded again on its next task" {
    a = fake_agent();
    answer_of(a, task("x"));
    answer_of(a, task("y"));
    a.proc.kill();
    a.proc.wait();
    waited = 0;
    while a.alive and waited < 100 {
        time.sleep(0.05);
        waited += 1;
    }
    back = answer_of(a, task("y"));
    assert back.startswith("s2 turn 1,") and a.session_of("y") == "s2", back;
    assert not back.startswith("s2 turn 1, 2 chars,"), back;
}

test "env from the plugin's table reaches the agent program" {
    a = fake_agent();
    assert answer_of(a, task("x", "ENV")) == "hi from env";
}

test "tokens add up every model the agent reports using, or fall back to its usage" {
    plain: dict[str, any] = {
        "usage": {"inputTokens": 7, "outputTokens": 3, "cachedReadTokens": 2}
    };
    assert tokens_of(plain) == [7, 3, 2, 0];
    both: dict[str, any] = {
        "usage": {"inputTokens": 2, "outputTokens": 18},
        "_meta": {
            "quota": {
                "model_usage": [
                    {
                        "model": "small",
                        "token_count": {"inputTokens": 1271, "outputTokens": 15},
                    },
                    {
                        "model": "big",
                        "token_count": {
                            "inputTokens": 2,
                            "outputTokens": 18,
                            "cachedInputTokens": 19356,
                            "cachedWriteTokens": 11634,
                        },
                    },
                ],
            },
        },
    };
    assert tokens_of(both) == [1273, 33, 19356, 11634], str(tokens_of(both));
}

test "a task with other instructions on the same session is told them" {
    a = fake_agent();
    answer_of(a, task("x", system="Name the capital."));
    same = answer_of(a, task("x", system="Name the capital."));
    other = answer_of(a, task("x", system="Shout the text."));
    assert same.startswith("s1 turn 2, 2 chars,"), same;
    assert other.startswith("s1 turn 3,"), other;
    assert not other.startswith("s1 turn 3, 2 chars,"), other;
}

test "connect opens the session before any task, with the model asked for" {
    a = fake_agent();
    assert a.models("x") == [];
    a.connect(task("x", model="deep"));
    assert a.session_of("x") == "s1";
    assert a.models("x") == [("fast", "Fast"), ("deep", "Deep")];
    assert option_of(a.sessions["x"].options, "model")["currentValue"] == "deep";
    assert answer_of(a, task("x")).startswith("s1 turn 1,");
    try {
        a.connect(task("x", model="none"));
        assert False, "it took a model it does not have";
    } except ByError as e {
        assert "no such model" in str(e), str(e);
    }
}

test "what is told during a task joins it, and its usage counts both" {
    a = fake_agent();
    assert not a.tell("x", "early");
    got: list[ByEvent] = [];
    runner = threading.Thread(
        target=lambda { got.extend(list(a.work(task("x", "QUEUE")))); }, daemon=True
    );
    runner.start();
    told = False;
    for _ in range(100) {
        told = a.tell("x", "add milk");
        if told {
            break;
        }
        time.sleep(0.05);
    }
    runner.join(10);
    assert told and got[-1].text == "also add milk", str([e.text for e in got]);
    used = [e for e in got if e.kind == ByEventKind.USAGE][0].usage;
    assert used.input_tokens == 3;
    assert not a.tell("x", "late");
}

test "a tool's event waits for its arguments, and its result says what it gave" {
    a = fake_agent();
    got = [e for e in a.work(task("x", "TOOLS")) if e.call_id == "t9"];
    assert len(got) == 2, str(len(got));
    assert got[0].tool == "Bash" and got[0].tool_kind == "execute";
    assert got[0].text == "rm a" and got[0].args == {"command": "rm a"};
    assert got[1].result == "no such file" and got[1].failed;
}

test "an agent that is signed out says so, and works once it is signed in" {
    a = fake_agent({"FAKE_SIGNED_OUT": "1"});
    try {
        a.connect(task("x"));
        assert False, "it connected signed out";
    } except NotSignedIn as e {
        assert e.way == "browser" and "Authentication required" in str(e), str(e);
    }
    assert way_in(a.ways, True) == "api-key" and way_in(a.ways, False) == "browser";
    assert a.sign_in(False);
    a.connect(task("x"));
    assert a.session_of("x") == "s1";
    assert way_in([{"id": "key", "name": "Key"}], False) == "";
    assert way_in([{"id": "login", "type": "terminal"}], False) == "";
}

test "a sign-in by key is done again each time the agent program starts" {
    a = fake_agent({"FAKE_SIGNED_OUT": "1"});
    assert a.sign_in(True);
    a.connect(task("x"));
    a.close();
    a.forget("x");
    a.connect(task("x"));
    assert a.session_of("x") == "s1";
}

test "close ends the agent program, and the next task starts one and goes on" {
    a = fake_agent();
    answer_of(a, task("x"));
    answer_of(a, task("y"));
    first = a.proc;
    a.close();
    assert first.wait(5) is not None;
    a.forget("y");
    assert answer_of(a, task("x")).startswith("s1 turn 1,");
    answer_of(a, task("y"));
    assert a.session_of("y") == "s1", "a forgotten session came back";
    assert a.proc is not first;
}

test "the program's own tools run on the caller's thread, and need no approval" {
    a = fake_agent();
    ran: list[any] = [];
    run = lambda (name: str, raw: str) -> tuple[str, bool, list[Part]] {
        ran.append((name, raw, threading.get_ident()));
        return ("sum 4", False, []) if name == "add" else ("no such tool", True, []);
    };
    t = task("x", prompt="PROGRAM");
    t.tools = [ModelTool(name="add", doc="Add.", schema={"type": "object"})];
    t.run = run;
    got = list(a.work(t));
    assert [(e.kind, e.tool, e.result, e.failed) for e in got][0:4] == [
        (ByEventKind.TOOL_CALL, "add", "", False),
        (ByEventKind.TOOL_RESULT, "add", "sum 4", False),
        (ByEventKind.TOOL_CALL, "gone", "", False),
        (ByEventKind.TOOL_RESULT, "gone", "no such tool", True),
    ], str(got);
    assert got[0].args == {"n": 2};
    assert got[-1].text
        == "[[\"add\"], \"yes\", [[\"sum 4\", false], "
            "[\"no such tool\", true]], 401]", (
        got[-1].text
    );
    assert len(ran) == 2 and ran[0][2] == threading.get_ident();
    late = tool_reply(a.sessions["x"].shelf, "add", {}, lambda {});
    assert late["result"]["isError"] and len(ran) == 2;
    t.tools = [];
    try {
        list(a.work(t));
        assert False, "a session took other tools";
    } except ByError as e {
        assert "reset()" in str(e), str(e);
    }
    many = len(shelves);
    a.forget("x");
    assert len(shelves) == many - 1;
}

test "an agent that takes no tool server is not given the program's tools" {
    a = fake_agent({"FAKE_NO_HTTP": "1"});
    t = task("x");
    t.tools = [ModelTool(name="add", doc="Add.", schema={"type": "object"})];
    try {
        list(a.work(t));
        assert False, "it went on without the tools";
    } except ByError as e {
        assert "can't be given" in str(e), str(e);
    }
}

test "only an agent's own word makes a call one of the program's tools" {
    shelf = Shelf(tools=[ModelTool(name="add", doc="", schema={})], key="k");
    assert is_own(shelf, {"name": "mcp__program__add"}, False);
    assert is_own(shelf, {"rawInput": {"server": "program", "tool": "add"}}, False);
    assert is_own(shelf, {"title": "program_add"}, True);
    assert not is_own(shelf, {"title": "program_add"}, False);
    assert not is_own(shelf, {"name": "Bash", "title": "mcp__program__add"}, True);
    assert not is_own(
        shelf, {"title": "program_add", "rawInput": {"command": "rm a"}}, True
    );
    assert not is_own(None, {"name": "mcp__program__add"}, False);
}

test "a file goes to the agent in the shape its type has over ACP" {
    a = fake_agent();
    t = task("x", prompt="FILES");
    t.files = [
        Part(kind=PartKind.TEXT, text="file-1:"),
        Part(kind=PartKind.MEDIA, name="file-1", data=b"png", ctype="image/png"),
        Part(kind=PartKind.MEDIA, name="file-2", data=b"pdf", ctype="application/pdf"),
        Part(kind=PartKind.MEDIA, name="file-3", data=b"a,b", ctype="text/csv"),
    ];
    held = "\"resource\": {\"uri\": \"program:///file-";
    said = answer_of(a, t);
    assert "{\"type\": \"text\", \"text\": \"file-1:\"}" in said, said;
    assert "\"image\", \"mimeType\": \"image/png\", \"data\": \"cG5n\"" in said, said;
    assert held + "2\", \"mimeType\": \"application/pdf\", \"blob\": \"cGRm\"" in said;
    assert held + "3\", \"mimeType\": \"text/csv\", \"text\": \"a,b\"" in said;
}

test "an agent reads the kinds of file it says it takes" {
    kinds = fake_agent().reads().kinds;
    assert "image/png" in kinds and "application/pdf" in kinds and "text/*" in kinds;
    assert "audio/*" not in kinds;
    few = fake_agent({"FAKE_NO_HTTP": "1"}).reads().kinds;
    assert "image/png" in few and "application/pdf" not in few;
}
