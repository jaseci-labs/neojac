import os;
import from common.contract { Host, Secret }
import from llm.contract { Approval, ByEvent, ByEventKind, Task }

glob FAKE = "import json, sys\n"
    "turn = 0\n"
    "def send(m):\n"
    "    sys.stdout.write(json.dumps(m) + '\\n'); sys.stdout.flush()\n"
    "def note(u):\n"
    "    send({'jsonrpc': '2.0', 'method': 'session/update', 'params': {'sessionId': 's1', "
    "'update': u}})\n"
    "for line in sys.stdin:\n"
    "    m = json.loads(line)\n"
    "    if m.get('method') == 'initialize':\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'protocolVersion': 1}})\n"
    "    elif m.get('method') == 'session/new':\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'sessionId': 's1', 'modes': "
    "{'availableModes': [{'id': 'default'}]}}})\n"
    "    elif m.get('method') == 'session/set_mode':\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {}})\n"
    "    elif m.get('method') == 'session/prompt':\n"
    "        turn += 1\n"
    "        note({'sessionUpdate': 'agent_thought_chunk', 'content': {'type': 'text', 'text': "
    "'thinking'}})\n"
    "        note({'sessionUpdate': 'tool_call', 'toolCallId': 't1', 'title': 'Write x.txt', "
    "'kind': 'edit', 'rawInput': {'file_path': 'x.txt'}})\n"
    "        send({'jsonrpc': '2.0', 'id': 900 + turn, 'method': 'session/request_permission', "
    "'params': {'sessionId': 's1',\n"
    "            'toolCall': {'toolCallId': 't1', 'title': 'Write x.txt', 'kind': 'edit', "
    "'rawInput': {'file_path': 'x.txt'}},\n"
    "            'options': [{'optionId': 'yes', 'kind': 'allow_once', 'name': 'Allow'}, "
    "{'optionId': 'no', 'kind': 'reject_once', 'name': 'Reject'}]}})\n"
    "        a = json.loads(sys.stdin.readline())\n"
    "        picked = a.get('result', {}).get('outcome', {}).get('optionId', '')\n"
    "        note({'sessionUpdate': 'tool_call_update', 'toolCallId': 't1', 'status': 'completed', "
    "'content': [{'type': 'content', 'content': {'type': 'text', 'text': picked}}]})\n"
    "        said = m['params']['prompt'][0]['text']\n"
    "        note({'sessionUpdate': 'agent_message_chunk', 'content': {'type': 'text', 'text': "
    "'turn %d, %d chars, ' % (turn, len(said))}})\n"
    "        note({'sessionUpdate': 'agent_message_chunk', 'content': {'type': 'text', 'text': "
    "json.dumps({'picked': picked})}})\n"
    "        send({'jsonrpc': '2.0', 'id': m['id'], 'result': {'stopReason': 'end_turn'}})\n";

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
    a = Acp(command=["python3", path], dir=os.environ["NEOJAC_TEST_DIR"]);
    a.open(TestHost());
    return a;
}

def allow_all(a: Approval) -> bool {
    return True;
}

test "a task's updates arrive as events, in order, and its answer ends it" {
    a = fake_agent();
    assert a.does_tasks();
    got = list(a.work(Task(name="t", system="Be brief.", prompt="{}", approve=allow_all)));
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
    got = list(a.work(Task(name="t", system="Be brief.", prompt="{}")));
    assert got[2].result == "no";
}

test "a second task goes to the same session, without the instructions again" {
    a = fake_agent();
    first = list(a.work(Task(name="t", system="Be brief.", prompt="{}")))[-1].text;
    second = list(a.work(Task(name="t", system="Be brief.", prompt="{}")))[-1].text;
    assert first.startswith("turn 1,") and second.startswith("turn 2,"), first + " | " + second;
    assert second.startswith("turn 2, 2 chars,"), second;
}
