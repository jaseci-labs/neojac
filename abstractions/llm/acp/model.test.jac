import os;
import threading;
import time;
import from common.contract { Host, Secret }
import from llm.contract { Approval, ByEnd, ByEvent, ByEventKind, Task }

glob FAKE = "import json, os, select, sys\n"
    "turns = {}\n"
    "spent = {}\n"
    "made = 0\n"
    "def send(m):\n"
    "    sys.stdout.write(json.dumps(m) + '\\n'); sys.stdout.flush()\n"
    "def note(sid, u):\n"
    "    send({'jsonrpc': '2.0', 'method': 'session/update', 'params': {'sessionId': "
    "sid, 'update': u}})\n"
    "def opened(m, sid):\n"
    "    send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'sessionId': sid, 'modes': "
    "{'availableModes': [{'id': 'default'}]}}})\n"
    "for line in sys.stdin:\n"
    "    m = json.loads(line)\n"
    "    how = m.get('method')\n"
    "    if how == 'initialize':\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'protocolVersion': 1, "
    "'agentCapabilities': {'loadSession': True}}})\n"
    "    elif how == 'session/new':\n"
    "        made += 1\n"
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

def fake_agent -> Acp {
    path = os.path.join(os.environ["NEOJAC_TEST_DIR"], "fake_agent.py");
    with open(path, "w") as f {
        f.write(FAKE);
    }
    a = Acp(
        command=["python3", path],
        dir=os.environ["NEOJAC_TEST_DIR"],
        env={"FAKE_GREETING": "hi from env"},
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
) -> Task {
    return Task(
        name="t",
        system=system,
        prompt=prompt,
        owner=owner,
        resume=resume,
        approve=approve,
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
