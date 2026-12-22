import json;
import os;
import threading;
import time;
import from queue { SimpleQueue }
import from common.contract { Host, Secret }
import from llm.contract {
    Approval,
    ByEnd,
    ByError,
    ByEvent,
    ByEventKind,
    Handle,
    ModelTool,
    NotSignedIn,
    Part,
    PartKind,
    Task,
    calls,
}

glob FAKE = "import json, os, select, sys, urllib.request\n"
    "served = {}\n"
    "def program(sid, body, key=None):\n"
    "    at = served[sid][0]\n"
    "    key = key or at['headers'][0]['value']\n"
    "    r = urllib.request.Request(at['url'], json.dumps({'jsonrpc': '2.0', 'id': 1, "
    "**body}).encode(), {'Authorization': key})\n"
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
    "'agentCapabilities': {'loadSession': True, 'promptQueueing': 'FAKE_NO_QUEUE' not "
    "in os.environ, 'promptCapabilities': {'image': True, 'embeddedContext': "
    "'FAKE_NO_HTTP' not in os.environ}, 'mcpCapabilities': {'http': 'FAKE_NO_HTTP' not "
    "in os.environ}}, 'authMethods': [{'id': 'api-key', 'name': 'Use a key'}, {'id': "
    "'browser', 'name': 'Sign in'}]}})\n"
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
    "'options': [{'optionId': 'yes', 'kind': 'allow_once'}, {'optionId': 'no', 'kind': "
    "'reject_once'}]}})\n"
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
    "            more = [json.loads(sys.stdin.readline()) for _ in range(2)]\n"
    "            send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'usage': "
    "{'inputTokens': 1}}})\n"
    "            for x in more:\n"
    "                note(sid, {'sessionUpdate': 'agent_message_chunk', 'content': "
    "{'type': 'text', 'text': 'also ' + x['params']['prompt'][0]['text'] + '. '}})\n"
    "                send({'jsonrpc': '2.0', 'id': x['id'], 'result': {'usage': "
    "{'inputTokens': 2}}})\n"
    "            continue\n"
    "        if 'TOOLS' in said:\n"
    "            for u in [{'sessionUpdate': 'tool_call', 'title': 'Terminal', 'name': "
    "'Bash', 'kind': 'execute', 'status': 'pending', 'rawInput': {}}, {'title': 'rm "
    "a', 'rawInput': {'command': 'rm a'}}, {'rawInput': {'command': 'rm a', "
    "'description': 'Remove a'}}, {'status': 'failed', 'rawOutput': 'no such file'}]:\n"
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
    "        a = {}\n"
    "        while 'result' not in a:\n"
    "            a = json.loads(sys.stdin.readline())\n"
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

test "allow is asked on the thread that made the call" {
    a = fake_agent();
    asked: list[int] = [];
    rule = lambda (p: Approval) -> bool {
        asked.append(threading.get_ident());
        return p.args == {"file_path": "x.txt"};
    };
    got = list(a.work(task("x", approve=rule)));
    assert got[2].result == "yes" and asked == [threading.get_ident()];
}

test "a task being stopped is allowed nothing more" {
    a = fake_agent();
    said = "";
    for e in a.work(task("x", approve=allow_all)) {
        Handle("x").stop();
        said = e.text;
    }
    assert said.endswith("{\"picked\": \"\"}"), said;
}

test "an agent that takes nothing more during a task is told nothing" {
    a = fake_agent({"FAKE_NO_QUEUE": "1"});
    for _ in a.work(task("x", "SLOW")) {
        assert not Handle("x").tell("add milk");
        Handle("x").stop();
    }
}

test "a stream left early cancels its task, and the session goes on" {
    a = fake_agent();
    for _ in a.work(task("x", "SLOW")) {
        break;
    }
    assert len(calls) == 0;
    began = time.time();
    assert answer_of(a, task("x")).startswith("s1 turn 2,");
    assert time.time() - began < 3, "the first task was not cancelled";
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

def halt(key: str, said: SimpleQueue[bool]) {
    h = Handle(key);
    h.stop();
    h.stop();
    said.put(h.tell("late"));
}

test "stop from another thread cancels the running task, which ends as stopped" {
    a = fake_agent();
    h = Handle("x");
    h.stop();
    said = SimpleQueue[bool]();
    t = threading.Thread(target=halt, args=("x", said));
    got: list[ByEvent] = [];
    for e in a.work(task("x", "SLOW")) {
        if len(got) == 0 {
            t.start();
        }
        got.append(e);
    }
    t.join();
    assert got[-1].kind == ByEventKind.DONE, str([e.kind for e in got]);
    assert got[-1].ended == ByEnd.STOPPED;
    assert not said.get(), "a stopping task took more";
    assert len(calls) == 0;
    assert answer_of(a, task("x")).startswith("s1 turn 2,");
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
    os.kill(a.line.pid, 9);
    assert a.line.gone.wait(5);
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
        "usage": {"inputTokens": 7, "outputTokens": 3, "cachedReadTokens": 2},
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

def add_milk(key: str, said: SimpleQueue[bool]) {
    h = Handle(key);
    for _ in range(500) {
        if h.tell("add milk") {
            said.put(h.tell("and eggs"));
            return;
        }
        time.sleep(0.01);
    }
    said.put(False);
}

test "what is told during a task joins it, and its usage counts all of it" {
    a = fake_agent();
    h = Handle("x");
    assert not h.tell("early");
    said = SimpleQueue[bool]();
    threading.Thread(target=add_milk, args=("x", said), daemon=True).start();
    got = list(a.work(task("x", "QUEUE")));
    assert said.get() and got[-1].text == "also add milk. also and eggs. ", str([
        e.text
        for e in got
    ]);
    used = [e for e in got if e.kind == ByEventKind.USAGE][0].usage;
    assert used.input_tokens == 5;
    assert not h.tell("late");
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
    first = a.line;
    a.close();
    assert first.gone.wait(5);
    a.forget("y");
    assert answer_of(a, task("x")).startswith("s1 turn 1,");
    answer_of(a, task("y"));
    assert a.session_of("y") == "s1", "a forgotten session came back";
    assert a.line is not first;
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
        == "[[\"add\"], \"yes\", [[\"sum 4\", false], [\"no such tool\", true]], 401]", (got[-1].text);
    assert len(ran) == 2 and ran[0][2] == threading.get_ident();
    late = json.loads(tool_reply(a.sessions["x"].shelf, "add", {}, lambda {}));
    assert late["result"]["isError"] and len(ran) == 2;
    t.tools = [];
    try {
        list(a.work(t));
        assert False, "a session took other tools";
    } except ByError as e {
        assert "reset()" in str(e), str(e);
    }
    many = len(tool_lists);
    a.forget("x");
    assert len(tool_lists) == many - 1;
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
    assert is_own(["add"], {"name": "mcp__program__add"}, False);
    assert is_own(["add"], {"rawInput": {"server": "program", "tool": "add"}}, False);
    assert is_own(["add"], {"title": "program_add"}, True);
    assert not is_own(["add"], {"title": "program_add"}, False);
    assert not is_own(["add"], {"name": "Bash", "title": "mcp__program__add"}, True);
    assert not is_own(
        ["add"], {"title": "program_add", "rawInput": {"command": "rm a"}}, True
    );
    assert not is_own([], {"name": "mcp__program__add"}, False);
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
